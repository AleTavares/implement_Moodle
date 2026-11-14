# Design de Arquitetura — Moodle Docker AWS Challenge

---

## Visão Geral

Esta solução implanta o Moodle 4.x em uma instância EC2 (`t3.medium`) rodando Amazon Linux 2023, com o contêiner Moodle gerenciado pelo Docker Compose. O banco de dados é um RDS PostgreSQL 15 (`db.t3.micro`) em subnet privada, acessível apenas pela EC2 via Security Group. Toda a infraestrutura é provisionada com Terraform na região `us-east-1`, respeitando as restrições do AWS Learner Lab — sem criação de IAM roles, Route 53, ACM ou CloudFront.

O acesso externo ao Moodle ocorre pela porta 80 do DNS público da EC2 (`ec2-X-X-X-X.compute-1.amazonaws.com`). O instance profile `LabInstanceProfile` é referenciado via data source, nunca criado pelo Terraform. As credenciais de banco de dados são passadas ao contêiner pelo `user_data.sh` via `templatefile()` do Terraform e declaradas como variáveis `sensitive = true`.

A infraestrutura é dividida em três módulos Terraform independentes — `networking`, `database` e `compute` — orquestrados por um root module que encadeia os outputs de um módulo como inputs do próximo. O ambiente Docker local (`docker compose up -d`) usa a mesma imagem e o mesmo banco PostgreSQL 15, garantindo paridade entre desenvolvimento e produção.

---

## Diagrama de Arquitetura

```mermaid
graph TD
    INTERNET["🌐 Internet"]

    subgraph VPC["VPC — 10.0.0.0/16  (us-east-1)"]
        IGW["Internet Gateway\n(moodle-challenge-igw)"]
        RT["Route Table Pública\n0.0.0.0/0 → IGW"]

        subgraph PublicSubnet["Subnet Pública — 10.0.1.0/24  (us-east-1a)"]
            SG_EC2["SG EC2\nIngresso TCP 80: 0.0.0.0/0\nIngresso TCP 22: ssh_allowed_cidr\nEgresso: irrestrito"]
            EC2["EC2 t3.medium\nAmazon Linux 2023\nDocker + Moodle 4.x\nPorta 80"]
        end

        subgraph PrivateSubnetA["Subnet Privada AZ-A — 10.0.2.0/24  (us-east-1a)"]
            SG_RDS["SG RDS\nIngresso TCP 5432\n← somente SG EC2\nEgresso: irrestrito"]
            RDS["RDS PostgreSQL 15\ndb.t3.micro · 20 GB gp2\npublicly_accessible = false"]
        end

        subgraph PrivateSubnetB["Subnet Privada AZ-B — 10.0.3.0/24  (us-east-1b)"]
            RDS_SG2["Subnet Group AZ-B\n(exigida pelo aws_db_subnet_group;\nnenhuma instância RDS aqui)"]
        end
    end

    LABROLE["LabInstanceProfile\n(IAM via data source)"]

    INTERNET -->|"HTTP :80"| IGW
    IGW --> RT
    RT --> SG_EC2
    SG_EC2 --> EC2
    EC2 -->|"TCP :5432"| SG_RDS
    SG_RDS --> RDS
    RDS -.->|"subnet group"| RDS_SG2
    EC2 -.->|"iam_instance_profile"| LABROLE
```

---

## Decisões de Design

| Componente | Escolha | Justificativa |
|---|---|---|
| Tipo de instância EC2 | `t3.medium` (2 vCPU, 4 GB RAM) | Moodle 4.x requer ao menos 512 MB de RAM só para o PHP; 4 GB garante folga para o daemon Docker, o contêiner Moodle e operações concorrentes em carga educacional. O tipo `t3` é burstable e está disponível no Learner Lab. |
| Engine do banco de dados | RDS PostgreSQL 15 | Mantém paridade exata com o ambiente Docker local (`postgres:15`), eliminando diferenças de comportamento entre dev e produção. PostgreSQL é o banco recomendado para Moodle 4.x em produção. |
| Classe da instância RDS | `db.t3.micro` | Menor classe disponível no Learner Lab com suporte a PostgreSQL. Suficiente para a carga educacional do desafio e minimiza o consumo de crédito AWS. |
| AMI da EC2 | Amazon Linux 2023 (data source) | AMI oficial mantida pela AWS, com suporte nativo a Docker via `dnf` sem repositórios externos. Usar data source (`most_recent = true`) garante sempre a AMI mais recente sem IDs hardcoded que variam por região. |
| Topologia de rede | 1 subnet pública + 2 privadas em AZs distintas | EC2 na subnet pública para receber tráfego HTTP/SSH direto da internet via IGW. RDS nas subnets privadas por segurança — sem rota de acesso público. Duas AZs distintas são obrigatórias para o `aws_db_subnet_group`. |
| Acesso IAM na EC2 | `LabInstanceProfile` via `data "aws_iam_instance_profile"` | O Learner Lab bloqueia criação de `aws_iam_role` e `aws_iam_instance_profile`. O perfil pré-existente é referenciado por data source, satisfazendo o requisito de acesso a serviços AWS sem violar as políticas do ambiente. |
| Sem HTTPS | HTTP na porta 80 | ACM e CloudFront são indisponíveis no Learner Lab. HTTP é suficiente para demonstrar a instalação funcional do Moodle no contexto educacional. Em produção, o correto seria ACM + ALB com HTTPS. |
| Backend Terraform | Local (padrão) | Ambiente individual de desafio — backend remoto (S3 + DynamoDB) é opcional e documentado no `terraform.tfvars.example`. |

---

## Componentes

### VPC

A VPC principal (`moodle-challenge-vpc`) usa o bloco CIDR `10.0.0.0/16`, com `enable_dns_hostnames = true` e `enable_dns_support = true`. O DNS habilitado é obrigatório para que o endpoint do RDS resolva corretamente dentro da VPC e para que a EC2 receba um hostname público no formato `ec2-X-X-X-X.compute-1.amazonaws.com`. Provisionada pelo módulo `networking` como `aws_vpc.main`.

### Subnets

| Nome | Tipo | CIDR | AZ | Recurso hospedado |
|---|---|---|---|---|
| `moodle-challenge-subnet-public` | Pública | `10.0.1.0/24` | `us-east-1a` | Instância EC2 (`map_public_ip_on_launch = true`) |
| `moodle-challenge-subnet-private-a` | Privada | `10.0.2.0/24` | `us-east-1a` | RDS PostgreSQL (AZ principal) |
| `moodle-challenge-subnet-private-b` | Privada | `10.0.3.0/24` | `us-east-1b` | Apenas para compor o `aws_db_subnet_group` (exige 2 AZs) |

As subnets privadas não têm rota para o Internet Gateway e não recebem IP público, isolando o banco de dados de qualquer acesso externo.

### Internet Gateway e Route Table

O Internet Gateway (`moodle-challenge-igw`) é o ponto de entrada e saída de tráfego entre a VPC e a internet. A Route Table pública (`moodle-challenge-rt-public`) tem uma única rota: `0.0.0.0/0 → IGW`, associada exclusivamente à subnet pública. As subnets privadas usam a Route Table padrão da VPC, que não tem rota para o IGW.

### Security Group — EC2

| Direção | Protocolo | Porta | Origem/Destino | Propósito |
|---|---|---|---|---|
| Ingresso | TCP | 80 | `0.0.0.0/0` | Acesso HTTP ao Moodle por qualquer usuário |
| Ingresso | TCP | 22 | `var.ssh_allowed_cidr` | SSH restrito ao CIDR configurado (IP do operador) |
| Egresso | Todos | Todos | `0.0.0.0/0` | Download de imagens Docker, pacotes dnf e resposta HTTP |

O CIDR de SSH é configurável via `var.ssh_allowed_cidr` — deve ser restrito ao IP do operador em qualquer ambiente que não seja puramente educacional.

### Security Group — RDS

| Direção | Protocolo | Porta | Origem | Propósito |
|---|---|---|---|---|
| Ingresso | TCP | 5432 | `aws_security_group.ec2.id` | PostgreSQL acessível apenas pela EC2 (referência por SG, nunca por CIDR) |
| Egresso | Todos | Todos | `0.0.0.0/0` | Resposta às queries da EC2 |

A regra de ingresso usa `security_groups = [aws_security_group.ec2.id]`, nunca `cidr_blocks`. Isso garante que somente instâncias com o SG da EC2 associado possam conectar na porta 5432, independentemente do IP.

### Instância EC2

| Atributo | Valor |
|---|---|
| Tipo | `t3.medium` |
| AMI | Amazon Linux 2023 (data source `al2023-ami-*-x86_64`, mais recente) |
| Subnet | Pública (`10.0.1.0/24`, `us-east-1a`) |
| IP público | Atribuído automaticamente (`associate_public_ip_address = true`) |
| IAM Instance Profile | `LabInstanceProfile` (via `data "aws_iam_instance_profile"`) |
| Key pair | `moodle-challenge-key` (a partir de `var.public_key`) |
| Volume raiz | 20 GB gp3, encrypted |
| User data | `user_data.sh` renderizado via `templatefile()` com endpoint, porta, nome, usuário e senha do RDS |

O `user_data.sh` executa no primeiro boot: instala Docker Engine via `dnf`, instala o plugin Docker Compose v2 em `/usr/local/lib/docker/cli-plugins/`, habilita o serviço Docker via `systemctl`, cria `/opt/moodle/.env` com as variáveis do RDS e `/opt/moodle/docker-compose.yml` com o serviço Moodle (`bitnami/moodle:4`) apontando para o RDS externo, e executa `docker compose up -d`. O log completo fica em `/var/log/user-data.log`.

### RDS PostgreSQL

| Atributo | Valor |
|---|---|
| Engine | PostgreSQL 15 |
| Classe | `db.t3.micro` |
| Armazenamento | 20 GB gp2 |
| Subnet group | `moodle-challenge-db-subnet-group` (subnets privadas AZ-A e AZ-B) |
| Security Group | `moodle-challenge-sg-rds` (porta 5432 restrita ao SG EC2) |
| Acesso público | `publicly_accessible = false` |
| Snapshot final | `skip_final_snapshot = true` (ambiente educacional) |
| Multi-AZ | Não (single-AZ; two subnets apenas para o subnet group) |

O endpoint do RDS é exportado como output `rds_endpoint` e injetado na EC2 via `templatefile()`. O banco nunca é acessível diretamente pela internet.

---

## Segurança

**Isolamento de rede:** o RDS reside em subnets privadas sem rota para o Internet Gateway. Mesmo que um atacante descubra o endpoint do RDS, não há caminho de rede externo para a porta 5432 — o único acesso possível é a partir de instâncias dentro da VPC com o Security Group da EC2 associado.

**Princípio do menor privilégio nos Security Groups:** o SG do RDS aceita tráfego na porta 5432 exclusivamente do SG da EC2, usando referência por Security Group ID (`security_groups`), não por CIDR. Isso significa que adicionar uma segunda EC2 sem o SG correto não abre o banco automaticamente. O SG da EC2 restringe SSH ao CIDR configurado em `var.ssh_allowed_cidr`.

**Gerenciamento de credenciais:** as variáveis `db_username`, `db_password`, `db_user` e `db_password` são declaradas com `sensitive = true` no Terraform, impedindo que seus valores apareçam em logs de `terraform plan` ou `terraform apply`. O arquivo `terraform.tfvars` (com valores reais) está coberto pelo `.gitignore` (`*.tfvars`). No CI/CD, os valores são injetados via `TF_VAR_*` a partir de secrets do GitHub Actions.

**IAM via data source:** nenhum `resource "aws_iam_role"` ou `resource "aws_iam_instance_profile"` existe no código Terraform. O perfil `LabInstanceProfile` é obtido via `data "aws_iam_instance_profile"`, evitando erros de permissão no Learner Lab e seguindo o princípio de não criar recursos IAM desnecessários.

**Sem credenciais no repositório:** o `.gitignore` cobre `.env`, `*.tfvars`, `*.pem`, `*.key`, `terraform.tfstate*` e `.terraform/`. O `terraform.tfvars.example` contém apenas valores de referência sem segredos reais e pode ser commitado com segurança.

**Volume raiz criptografado:** a instância EC2 usa `encrypted = true` no `root_block_device`, protegendo dados em repouso no volume EBS.

---

## Escalabilidade

**Limitações da arquitetura atual:**

A solução atual usa uma única instância EC2 sem Auto Scaling. Se a instância ficar indisponível (falha de hardware, atualização de SO), o Moodle fica fora do ar até a instância ser recriada manualmente ou via `terraform apply`. O RDS opera em single-AZ — uma falha na zona `us-east-1a` derruba o banco. O volume do contêiner Moodle é local à EC2, então dados de sessão e arquivos enviados por usuários são perdidos se a instância for substituída.

Essas limitações são aceitáveis no contexto educacional do Learner Lab, onde o objetivo é demonstrar o provisionamento IaC, não alta disponibilidade.

**Evoluções para produção:**

| Melhoria | Mudança no Terraform |
|---|---|
| Alta disponibilidade da EC2 | Substituir `aws_instance` por `aws_autoscaling_group` + `aws_launch_template` com mínimo de 2 instâncias em AZs distintas |
| Load Balancer | Adicionar `aws_lb` (ALB) na frente do Auto Scaling Group; mover a porta 80 do SG EC2 para o SG do ALB |
| HTTPS | Adicionar `aws_acm_certificate` + listener HTTPS no ALB (requer Route 53 ou DNS externo) |
| Multi-AZ no RDS | Definir `multi_az = true` no `aws_db_instance`; custo dobra, mas failover automático em ~60 s |
| Armazenamento compartilhado | Adicionar `aws_efs_file_system` montado em todas as EC2 para compartilhar `moodledata` entre instâncias |
| Backend Terraform remoto | Adicionar `backend "s3"` com bucket S3 + tabela DynamoDB para lock de estado em equipe |

---

## Custo Estimado

Estimativa para uso contínuo (730 horas/mês) na região `us-east-1`, instâncias On-Demand, sem comprometimento de uso reservado.

| Serviço | Tipo/Configuração | Custo estimado (USD/mês) |
|---|---|---|
| EC2 | `t3.medium`, On-Demand, 730 h/mês | ~$30,37 |
| RDS PostgreSQL | `db.t3.micro`, Single-AZ, 730 h/mês | ~$12,41 |
| Armazenamento EBS (EC2) | 20 GB gp3 | ~$1,60 |
| Armazenamento RDS | 20 GB gp2 | ~$2,30 |
| Transferência de dados | ~10 GB saída/mês (estimativa conservadora) | ~$0,90 |
| **Total estimado** | | **~$47,58** |

> Referência de preços: [AWS Pricing Calculator — us-east-1, On-Demand, Janeiro 2025](https://calculator.aws/).
> No Learner Lab o crédito disponível cobre o ambiente educacional; execute `terraform destroy` ao encerrar cada sessão para evitar consumo desnecessário.
