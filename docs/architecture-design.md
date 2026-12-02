# Design de Arquitetura — Moodle na AWS (Learn Lab)

---

## Visão Geral

Esta solução provisiona uma plataforma Moodle 4.1 acessível via HTTP em uma instância EC2 na AWS, com banco de dados gerenciado pelo RDS. O Terraform provisiona uma VPC com subnets pública e privadas, Internet Gateway, tabela de rotas, security groups, instância EC2, instância RDS PostgreSQL 15 e um grupo de subnets para o banco de dados. O bootstrap obtém as senhas no AWS Systems Manager Parameter Store como `SecureString`.

O Moodle 4.1 com PHP 8.1-apache é executado em um contêiner Docker sobre uma instância EC2 `t3.medium` com Amazon Linux 2023. O `user_data.sh` instala Docker e Compose v2, obtém o DNS público via IMDSv2, gera o `docker-compose.yml` para o serviço Moodle e executa `docker compose up -d --build`. O entrypoint do contêiner instala a aplicação. A política de reinício e os volumes Docker no EBS permitem retomar o serviço após o reboot e preservam os dados locais.

O banco de dados RDS PostgreSQL 15 (`db.t3.micro`) usa subnets privadas com rota local na VPC. A regra de ingresso TCP 5432 referencia o security group da EC2. Durante a inicialização, a EC2 obtém as senhas do banco e do administrador do Moodle com `aws ssm get-parameter --with-decryption`, usando a role associada ao `LabInstanceProfile`. O `user_data` contém os nomes dos parâmetros. A senha mestre do RDS também é fornecida ao Terraform na criação do banco e pode ser armazenada no state e em planos locais, que exigem proteção e ficam fora do Git.

O ambiente AWS Learn Lab impõe restrições que modelaram as decisões de arquitetura: não é possível usar Route 53, ACM, CloudFront, NAT Gateway nem criar IAM roles ou usuários adicionais. O backend do Terraform é local (sem S3), o acesso é apenas HTTP (sem TLS), e as credenciais AWS são temporárias (STS, válidas por ~4 horas). O Terraform utilizado é `>=1.5` com o provider `hashicorp/aws ~>5.0`, região `us-east-1`.

## Diagrama de Arquitetura

![Topologia do Moodle na AWS com VPC, subnets, EC2, RDS, security groups e Parameter Store](img/arquitetura-moodle-aws.png)

Ícones de [AWS Architecture Icons](https://aws.amazon.com/architecture/icons/).

<details>
<summary>Fluxo em Mermaid</summary>

```mermaid
graph TD
    Internet["🌐 Internet"]
    IGW["Internet Gateway\nmoodle-challenge-igw"]
    RT["Route Table Pública\n0.0.0.0/0 → IGW"]
    VPC["VPC 10.0.0.0/16\nmoodle-challenge-vpc"]
    SubPub["Subnet Pública\n10.0.1.0/24 (us-east-1a)"]
    SubPrivA["Subnet Privada A\n10.0.2.0/24 (us-east-1a)"]
    SubPrivB["Subnet Privada B\n10.0.3.0/24 (us-east-1b)"]
    SGEC2["SG EC2\nTCP 80 ← 0.0.0.0/0\nTCP 22 ← /32"]
    SGRDS["SG RDS\nTCP 5432 ← SG EC2"]
    EC2["EC2 t3.medium\nAmazon Linux 2023\nMoodle 4.1 + PHP 8.1\nDocker Compose"]
    RDS["RDS db.t3.micro\nPostgreSQL 15\n20 GB gp2\npublicly_accessible=false"]

    Internet --> IGW
    IGW --> RT
    RT --> SubPub
    SubPub --> SGEC2
    SGEC2 --> EC2
    EC2 --> SGRDS
    SGRDS --> SubPrivB
    SubPrivB --> RDS
    SubPrivA -.->|DB Subnet Group| RDS
    VPC -.- SubPub
    VPC -.- SubPrivA
    VPC -.- SubPrivB
```

</details>

## Decisões de Design

| Componente | Escolha | Justificativa |
|---|---|---|
| Tipo de instância EC2 | `t3.medium` | 2 vCPUs / 4 GB RAM suportam o build Docker + Moodle + PHP sob carga educacional; instâncias menores (t3.small) causam OOM durante o `docker compose build` |
| Engine do banco de dados | RDS PostgreSQL 15 | Compatibilidade direta com o ambiente Docker local (`postgres:15`); driver `pgsql` nativo do Moodle 4.1 requer PostgreSQL; disponível no Learn Lab |
| Classe da instância RDS | `db.t3.micro` | Menor classe disponível para PostgreSQL 15 no Learn Lab; minimiza consumo de crédito; carga de um único usuário não exige mais recursos |
| AMI da EC2 | Amazon Linux 2023 | AMI oficial e mantida pela AWS; `dnf` suporta Docker 24+ sem repositórios externos; substituiu Amazon Linux 2 (EOL); data source busca a AMI mais recente automaticamente |
| Topologia de rede | 1 subnet pública + 2 privadas | EC2 precisa de IP público para HTTP e SSH; RDS não pode ser exposto à internet (`publicly_accessible = false`); `aws_db_subnet_group` exige ao menos 2 AZs distintas mesmo em Single-AZ |
| Acesso IAM na EC2 | `LabInstanceProfile` via `data "aws_iam_instance_profile"` | O Learn Lab bloqueia criação de `aws_iam_role` e `aws_iam_user`; `LabInstanceProfile` já existe na conta do Lab e concede acesso SSM necessário para buscar senhas em runtime |

## Componentes

### VPC

**Nome:** `moodle-challenge-vpc`
**CIDR:** `10.0.0.0/16`
**Região:** `us-east-1`
**Configuração:** `enable_dns_hostnames = true` (necessário para que a EC2 receba um hostname DNS público), `enable_dns_support = true`.

A VPC isola toda a infraestrutura do projeto em um espaço de endereçamento privado. A separação entre subnet pública e subnets privadas é a base do modelo de segurança: a EC2 fica exposta à internet apenas nas portas necessárias, enquanto o RDS não tem nenhum caminho de rede para fora da VPC.

### Subnets

| Nome | Tipo | CIDR | AZ | Recurso hospedado |
|---|---|---|---|---|
| `moodle-challenge-subnet-public` | Pública | `10.0.1.0/24` | `us-east-1a` | Instância EC2 (`map_public_ip_on_launch = true`) |
| `moodle-challenge-subnet-private-a` | Privada | `10.0.2.0/24` | `us-east-1a` | Outra AZ do `aws_db_subnet_group` |
| `moodle-challenge-subnet-private-b` | Privada | `10.0.3.0/24` | `us-east-1b` | AZ escolhida pela AWS para o RDS Single-AZ neste deploy |

As subnets privadas não têm associação explícita de Route Table e herdam a Route Table principal da VPC, que contém apenas a rota local `10.0.0.0/16`. Não há rota para o IGW nas subnets privadas.

### Internet Gateway e Route Table

**Internet Gateway:** `moodle-challenge-igw` — vinculado à VPC; ponto de entrada e saída para tráfego entre a VPC e a internet.

**Route Table pública:** `moodle-challenge-rt-public` — contém uma única rota explícita: `0.0.0.0/0 → moodle-challenge-igw`. Essa Route Table é associada exclusivamente à subnet pública. Qualquer tráfego oriundo da EC2 (atualizações de pacotes, pull de imagens Docker, chamadas ao SSM) é roteado por aqui.

### Security Group — EC2

**Nome:** `moodle-challenge-sg-ec2`

| Direção | Protocolo | Porta | Origem/Destino | Propósito |
|---|---|---|---|---|
| Ingresso | TCP | 80 | `0.0.0.0/0` | Acesso HTTP ao Moodle |
| Ingresso | TCP | 22 | `var.ssh_allowed_cidr` (CIDR `/32` do aluno) | Acesso SSH restrito |
| Egresso | Todos | Todos | `0.0.0.0/0` | Pull de imagens Docker, chamadas ao SSM e atualizações de pacotes |

O valor de `ssh_allowed_cidr` é definido em `terraform.tfvars` (excluído do Git pelo `.gitignore`) com o endereço IP `/32` do aluno.

### Security Group — RDS

**Nome:** `moodle-challenge-sg-rds`

| Direção | Protocolo | Porta | Origem/Destino | Propósito |
|---|---|---|---|---|
| Ingresso | TCP | 5432 | `aws_security_group.ec2.id` (referência por ID do SG) | Acesso PostgreSQL exclusivamente pela EC2 |
| Egresso | Todos | Todos | `0.0.0.0/0` | Padrão permissivo (RDS não inicia conexões externas na prática) |

A regra de ingresso usa referência ao ID do Security Group da EC2, não a um CIDR IP. Isso garante que a regra permaneça válida mesmo que o endereço IP da EC2 mude (substituição de instância ou stop/start).

### Instância EC2

**Nome:** `moodle-challenge-ec2`

| Atributo | Valor |
|---|---|
| Tipo | `t3.medium` |
| AMI | Amazon Linux 2023 (`al2023-ami-*-x86_64`), resolvida por data source no momento do plan |
| Subnet | `moodle-challenge-subnet-public` |
| Security Group | `moodle-challenge-sg-ec2` |
| IAM Instance Profile | `LabInstanceProfile` (via `data "aws_iam_instance_profile"`) |
| Key Pair | `moodle-challenge-key` (chave ed25519 pública do aluno) |
| IMDSv2 | `http_tokens = "required"`, `http_put_response_hop_limit = 1` |
| Volume raiz | `gp3`, 20 GB, `encrypted = true`, `delete_on_termination = true` |

O `user_data.sh` é renderizado pelo `templatefile()` com variáveis não-secretas. No boot, o script: instala Docker 24+ e Compose v2 via `dnf`; habilita e inicia o serviço Docker; obtém o DNS público da instância via IMDSv2 (requisição em dois passos: `PUT /latest/api/token` → `GET /latest/meta-data/public-hostname`); busca as senhas no SSM via `aws ssm get-parameter --with-decryption`; cria o arquivo `.env` com `umask 077`; clona o repositório (`https://github.com/NxcolasDev/implement_Moodle.git`) para obter o `Dockerfile` e `entrypoint.sh`; e executa `docker compose up -d` com build inicial. O serviço é configurado para reiniciar automaticamente após reboot.

**Nota sobre DNS:** o DNS público muda a cada `stop/start` da instância (não a cada `reboot`). Após um `stop/start`, o `wwwroot` do Moodle precisa ser atualizado com o novo DNS via `docker exec` ou recriação do container.

### RDS PostgreSQL

**Nome:** `moodle-challenge-db`

| Atributo | Valor |
|---|---|
| Engine | `postgres`, versão `15` |
| Classe | `db.t3.micro` |
| Armazenamento | 20 GB, `storage_type = "gp2"`, `storage_encrypted = true` |
| Multi-AZ | `false` (Single-AZ) |
| `publicly_accessible` | `false` |
| `skip_final_snapshot` | `true` (simplifica o `terraform destroy` no Lab) |
| `deletion_protection` | `false` |
| Subnet Group | `moodle-challenge-db-subnet-group` (subnets `private-a` + `private-b`) |
| Security Group | `moodle-challenge-sg-rds` |

## Segurança

Os controles de segurança implementados na configuração Terraform são:

1. **RDS em subnet privada:** as subnets privadas não têm Route Table associada explicitamente e herdam a Route Table principal da VPC, que possui apenas a rota local `10.0.0.0/16` — sem rota para o IGW. O RDS não pode ser alcançado a partir da internet por nenhum caminho de rede.

2. **SG RDS com origem no SG EC2:** a regra de ingresso do Security Group do RDS referencia `aws_security_group.ec2.id` (ID do objeto SG), não um CIDR IP. A regra permanece válida mesmo que a instância EC2 seja substituída ou seu IP mude.

3. **IMDSv2 obrigatório:** `metadata_options { http_tokens = "required" }` impede que qualquer processo sem token válido leia os metadados da instância. O `user_data.sh` usa o fluxo de dois passos do IMDSv2 (`PUT /latest/api/token` → `GET /latest/meta-data/...`) para obter o DNS público do host.

4. **Credenciais via SSM SecureString:** a senha do banco de dados (`/moodle-challenge/db_password`) e a senha do administrador Moodle (`/moodle-challenge/moodle_admin_password`) são armazenadas como parâmetros SSM SecureString. O `user_data.sh` as obtém em runtime via `aws ssm get-parameter --with-decryption`, autorizado pelo `LabInstanceProfile` vinculado à EC2. As senhas nunca aparecem no `user_data`, em outputs do Terraform, em logs do cloud-init nem no histórico do Git.

5. **`ssh_allowed_cidr` restrito ao `/32`:** o valor é definido em `terraform.tfvars` (excluído do Git pelo `.gitignore`) com o endereço IP exato do aluno com máscara `/32`. A regra de ingresso TCP 22 do Security Group EC2 usa essa variável diretamente.

6. **`publicly_accessible = false`:** o atributo da instância RDS é explicitamente `false`, impedindo que a AWS atribua um endpoint público à instância.

7. **Volume raiz criptografado:** `root_block_device { encrypted = true }` aplica criptografia AES-256 ao volume EBS raiz da EC2 sem custo adicional na região `us-east-1`.

## Escalabilidade

### Limitações atuais (AWS Learn Lab)

- **EC2 single-instance:** sem escalabilidade horizontal; a instância EC2 é ponto único de falha para a camada web.
- **RDS Single-AZ:** sem failover automático; uma falha no banco de dados exige recuperação manual.
- **Backend local do Terraform:** o state file reside na máquina do aluno; não é compartilhável nem auditável por uma equipe.
- **HTTP apenas:** sem TLS possível, pois Route 53 e ACM são bloqueados no Learn Lab.
- **`moodledata` no EBS da EC2:** os arquivos de curso e uploads dos usuários não são compartilhados entre instâncias e seriam perdidos se a instância fosse substituída.
- **EC2 em subnet pública:** a EC2 precisa de IP público para acessar a internet (pull de imagens, SSM); em produção, ficaria em subnet privada atrás de um ALB.
- **Clone do repositório no boot:** se o GitHub estiver inacessível ou o repositório se tornar privado, o clone falha e o `user_data.sh` interrompe a inicialização. O log do cloud-init mostra a falha.

### O que mudaria em produção

- **Auto Scaling Group + Application Load Balancer:** substituiria a EC2 single-instance. O ALB gerenciaria TLS com certificado ACM e distribuiria requisições entre instâncias; o ASG ajustaria a capacidade com base em métricas de CPU/requisição.
- **Amazon EFS para `moodledata`:** os arquivos de curso e uploads seriam armazenados no EFS, montado em todas as instâncias do ASG, eliminando a dependência do EBS local.
- **RDS Multi-AZ:** habilitaria failover automático e minimizaria o RPO em caso de falha na AZ primária.
- **EC2 em subnet privada com NAT Gateway:** exporia apenas a porta 443 no ALB para a internet; o tráfego de saída das instâncias passaria pelo NAT Gateway.
- **Backend S3 com DynamoDB para o state do Terraform:** o state seria armazenado no S3 com locking via DynamoDB, compartilhável entre membros da equipe.
- **AWS Secrets Manager:** substituiria o SSM SecureString para suporte a rotação automática de credenciais.
- **Regra de egresso restrita no SG RDS:** removeria o bloco `egress 0.0.0.0/0` do Security Group do RDS, que não inicia conexões externas em produção.

## Custo Estimado

| Serviço | Tipo/Configuração | Custo estimado (USD/mês) |
|---|---|---|
| EC2 | `t3.medium`, Linux, On-Demand, 730h | USD 30.37 |
| RDS PostgreSQL | `db.t3.micro`, Single-AZ, 730h | USD 14.42 |
| Armazenamento EBS (EC2) | 20 GB gp3 | USD 1.60 |
| Armazenamento do RDS | 20 GB gp2 | USD 2.30 |
| Transferência de dados | ~10 GB saída | USD 0.90 |
| **Total estimado** | | **USD 49.59** |

> Gere a estimativa na [AWS Pricing Calculator](https://calculator.aws/) com os parâmetros da tabela em `us-east-1`. Inclua os 20 GB de gp3 da EC2, os 20 GB de gp2 dentro do item RDS e a transferência de saída estimada. Inclua um IPv4 público quando a opção estiver disponível. Em **Share**, copie o link público e atualize a tabela com os valores da estimativa.

<!-- TODO: substitua pelo link gerado em calculator.aws -->
