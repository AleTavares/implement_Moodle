# Design de Arquitetura — Moodle na AWS (Learner Lab)

---

## Visão Geral

Esta solução provisiona o Moodle em uma instância EC2 na AWS, dentro de uma VPC dedicada na região `us-east-1`. O Moodle é executado em um contêiner Docker sobre Apache, construído a partir do mesmo `Dockerfile` validado localmente, e se conecta a uma instância RDS PostgreSQL 15 em subnets privadas. O gerenciamento da infraestrutura é feito inteiramente via Terraform, com backend local para evitar problemas de expiração de credenciais temporárias do Learner Lab.

A infraestrutura é organizada em três módulos Terraform (`networking`, `database`, `compute`), cada um com responsabilidades bem definidas. O módulo `compute` recebe o endereço do RDS como entrada e, por isso, depende do `database`, garantindo que o RDS esteja disponível antes da EC2 ser criada e tentar se conectar. O `user_data.sh` instala Docker na EC2, constrói a imagem, inicia o contêiner e instala o Moodle via CLI no primeiro boot.

A automação de CI é feita via GitHub Actions: `terraform-validate` e `docker-lint` rodam automaticamente em pushes que alteram `terraform/` e `docker/`, respectivamente; `terraform-plan` roda em todo Pull Request que altera a infraestrutura (publicando o plano como comentário na PR) e também via `workflow_dispatch`; `health-check` roda via `workflow_dispatch`, acionado pelo script `lab-session.sh` durante a sessão do Learner Lab. O script centraliza todas as operações que dependem de credenciais temporárias (validação, gravação de secrets, apply, status e destroy).

As decisões de design priorizaram o custo mínimo compatível com o Learner Lab (sem NAT Gateway, sem Multi-AZ, sem ACM/Route 53) e a paridade entre o ambiente local e a EC2, usando a mesma imagem Docker e o mesmo engine PostgreSQL 15 nos dois ambientes.

## Diagrama de Arquitetura

```
                                        Internet
             │  HTTP 80 de 0.0.0.0/0 · SSH 22 só de ssh_allowed_cidr (/32)
┌─ VPC 10.0.0.0/16 (us-east-1) ────────────────────────────────────────────────────────┐
│                                   Internet Gateway                                   │
│                                          │                                           │
│                        Route Table pública (0.0.0.0/0 → IGW)                         │
│                                          │                                           │
│ ┌─ Subnet pública 10.0.1.0/24 ───────┐   ┌─ Subnet pública 10.0.4.0/24 ───────┐      │
│ │ us-east-1a                         │   │ us-east-1b                         │      │
│ │ ┌─ sg-app (ec2-sg) ──────────┐     │   │ (sem instância: reserva            │      │
│ │ │ EC2 t3.micro · AL2023      │     │   │ para ALB / 2ª instância)           │      │
│ │ │ Docker + Moodle (:80)      │     │   └────────────────────────────────────┘      │
│ │ │ LabInstanceProfile         │     │                                               │
│ │ │ (role LabRole)             │     │                                               │
│ │ └────────────────────────────┘     │                                               │
│ └────────────────────────────────────┘                                               │
│           │ 5432/tcp (somente a partir do sg-app)                                    │
│ ┌─ DB subnet group (2 AZs, sem rota p/ internet) ────────────────────────────────┐   │
│ │ ┌─ Subnet privada 10.0.2.0/24 ─────┐   ┌─ Subnet privada 10.0.3.0/24 ─────┐    │   │
│ │ │ us-east-1a                       │   │ us-east-1b                       │    │   │
│ │ │ ┌─ sg-db (rds-sg) ───────────┐   │   │ (sem instância: exigida          │    │   │
│ │ │ │ RDS PostgreSQL 15          │   │   │ pelo DB subnet group)            │    │   │
│ │ │ │ db.t3.micro                │   │   └──────────────────────────────────┘    │   │
│ │ │ │ publicly_accessible=false  │   │                                           │   │
│ │ │ └────────────────────────────┘   │                                           │   │
│ │ └──────────────────────────────────┘                                           │   │
│ └────────────────────────────────────────────────────────────────────────────────┘   │
└──────────────────────────────────────────────────────────────────────────────────────┘
```

Fluxo de dados: usuário → Internet → IGW → Route Table pública → EC2 (sg-app, porta 80) → RDS (sg-db, porta 5432).
Versão em imagem: [img/architecture.png](img/architecture.png).

O fluxo de acesso externo parte da Internet, atravessa o Internet Gateway e chega à Route Table pública, que encaminha o tráfego para a EC2 na subnet pública `10.0.1.0/24` (us-east-1a). Uma segunda subnet pública, `10.0.4.0/24` (us-east-1b), usa a mesma Route Table e fica reservada para um ALB ou uma segunda instância, que exigem duas AZs. A EC2 executa o Moodle na porta 80 e se comunica com o RDS PostgreSQL na porta 5432, dentro das subnets privadas `10.0.2.0/24` e `10.0.3.0/24`. O RDS não tem rota para a internet: apenas o Security Group da EC2 tem permissão de acesso à porta 5432 do RDS. A subnet privada `10.0.3.0/24` (us-east-1b) não hospeda instância: ela existe porque o DB subnet group exige subnets em duas AZs. O IAM da EC2 vem da role `LabRole`, associada via instance profile `LabInstanceProfile`.

## Decisões de Design

| Componente | Escolha | Justificativa |
|---|---|---|
| Tipo de instância EC2 | `t3.micro` | Tipo exigido pelo enunciado e de menor custo (2 vCPU com burst, 1 GB de RAM). Atende a um ambiente de estudo com poucos usuários; o limite é a memória (Apache + PHP), por isso a variável `ec2_instance_type` permite subir para `t3.small`/`t3.medium` sem alterar o módulo. |
| Engine do banco de dados | RDS PostgreSQL 15 | Mesma versão usada no ambiente Docker local (`docker-compose.yml`), garantindo paridade de comportamento entre desenvolvimento e produção. |
| Classe da instância RDS | `db.t3.micro` | Custo mínimo para carga de estudo; o Learner Lab não requer alta disponibilidade nem desempenho elevado de banco de dados. |
| AMI da EC2 | Amazon Linux 2023 | AMI atual com suporte nativo a Docker via `dnf` e mantida pela AWS com atualizações de segurança regulares. |
| Topologia de rede | 2 subnets públicas + 2 privadas, em 2 AZs | A EC2 precisa de IP público para receber tráfego HTTP e SSH; o RDS fica nas subnets privadas por segurança. O RDS subnet group exige no mínimo 2 AZs, o que motivou as duas subnets privadas (`us-east-1a` e `us-east-1b`). A segunda subnet pública (us-east-1b) deixa a rede pronta para um ALB, que também exige 2 AZs. |
| Acesso IAM na EC2 | LabRole via data source | O Learner Lab proíbe a criação de IAM roles e users adicionais. O data source `aws_iam_instance_profile` referencia o `LabInstanceProfile` já existente, que contém a role `LabRole` com as permissões necessárias. |
| Instalação do Moodle | CLI no boot via `user_data.sh` | A instalação via `admin/cli/install.php` é idempotente (verifica a existência de `config.php` antes de rodar) e não requer acesso HTTP à instância durante o boot, tornando o processo reprodutível entre sessões do Lab. |
| `wwwroot` dinâmico | `$_SERVER['HTTP_HOST']` em `config.php` | O Learner Lab interrompe a EC2 ao fim de cada sessão e o DNS público muda a cada reinício. Usar o host da requisição como `wwwroot` evita a necessidade de atualizar o `config.php` manualmente a cada nova sessão. |
| Sem NAT Gateway | Subnets privadas sem rota de saída | O RDS não precisa de acesso à internet. Eliminar o NAT Gateway economiza aproximadamente 32 USD/mês e reduz a superfície de ataque da rede privada. |

## Componentes

### VPC

VPC com CIDR `10.0.0.0/16` na região `us-east-1`, com DNS hostnames e DNS support habilitados. Esses atributos são necessários para que o RDS exponha um endpoint DNS resolvível dentro da VPC e para que a EC2 receba um hostname público.

### Subnets

| Nome | Tipo | CIDR | AZ | Recurso |
|---|---|---|---|---|
| `moodle-challenge-public-1a` | Pública | `10.0.1.0/24` | us-east-1a | EC2 (Moodle) |
| `moodle-challenge-public-1b` | Pública | `10.0.4.0/24` | us-east-1b | Reserva (ALB / 2ª instância) |
| `moodle-challenge-private-1a` | Privada | `10.0.2.0/24` | us-east-1a | RDS subnet group |
| `moodle-challenge-private-1b` | Privada | `10.0.3.0/24` | us-east-1b | RDS subnet group |

As subnets públicas têm `map_public_ip_on_launch = true`. As subnets privadas não têm rota de saída para a internet.

### Internet Gateway e Route Table

Um Internet Gateway (`moodle-challenge-igw`) está associado à VPC. Uma Route Table pública contém a rota `0.0.0.0/0 → IGW` e está associada às duas subnets públicas (`10.0.1.0/24` e `10.0.4.0/24`). As subnets privadas usam a Route Table padrão da VPC, que não contém rota para o IGW.

### Security Group — EC2

Security Group `moodle-challenge-ec2-sg` (o `sg-app` do enunciado) com as seguintes regras:

| Direção | Porta | Protocolo | Origem |
|---|---|---|---|
| Ingresso | 80 | TCP | `0.0.0.0/0` (HTTP público) |
| Ingresso | 22 | TCP | `ssh_allowed_cidr` (variável obrigatória, sem default; uma `validation` rejeita `0.0.0.0/0`, então o SSH fica restrito ao IP `/32` do operador) |
| Egresso | Todas | Todos | `0.0.0.0/0` |

### Security Group — RDS

Security Group `moodle-challenge-rds-sg` (o `sg-db` do enunciado) com uma única regra de ingresso:

| Direção | Porta | Protocolo | Origem |
|---|---|---|---|
| Ingresso | 5432 | TCP | Security Group da EC2 (`moodle-challenge-ec2-sg`) |

O SG não declara regras de egresso (o Terraform remove a regra padrão de saída livre), então o RDS só responde às conexões iniciadas pela EC2. A instância RDS usa `publicly_accessible = false`, reforçando o isolamento.

### Instância EC2

Instância `t3.micro` usando a AMI mais recente do Amazon Linux 2023 (selecionada via `data "aws_ami"` com filtro pelo nome `al2023-ami-2023.*-x86_64`). Disco raiz de 20 GB gp3 e key pair criado a partir da variável `ec2_public_key`. A AMI é resolvida apenas na criação (`lifecycle { ignore_changes = [ami] }`): a publicação de uma AMI mais nova não recria a instância em execução. Reside na subnet pública `10.0.1.0/24`. O `user_data.sh` é renderizado com `templatefile()` (o `Dockerfile` do repositório entra embutido via `filebase64`) e enviado compactado com `base64gzip`, para respeitar o limite de 16 KB. Ele executa no primeiro boot e realiza: instalação do Docker via `dnf` e do plugin Compose v2.29.7 (binário oficial do GitHub); build da imagem Moodle a partir do `Dockerfile`; inicialização do contêiner na porta 80 com volumes persistentes; obtenção do DNS público via IMDSv2; espera pelo RDS; instalação do Moodle via `admin/cli/install.php` (idempotente); e configuração do `wwwroot` dinâmico. O log completo fica em `/var/log/user-data.log`. A instance profile `LabInstanceProfile` (variável `lab_instance_profile_name`) é associada via data source, conferindo à EC2 as permissões da role `LabRole`.

### RDS PostgreSQL

Instância RDS com engine PostgreSQL 15, classe `db.t3.micro`, 20 GB gp2, `multi_az = false`, `publicly_accessible = false` e `skip_final_snapshot = true`. Reside no DB subnet group formado pelas duas subnets privadas (`us-east-1a` e `us-east-1b`), conforme exigência mínima do RDS. O Security Group associado restringe o acesso à porta 5432 exclusivamente ao Security Group da EC2.

## Segurança

O RDS fica em subnets privadas sem rota para a internet e com `publicly_accessible = false`, tornando-o inacessível por fora da VPC. O acesso à porta 5432 é restrito ao Security Group da EC2 via referência direta entre Security Groups, sem abertura por CIDR.

As credenciais de banco de dados (`db_username`, `db_password`), a senha do admin do Moodle (`moodle_admin_password`) e a chave pública SSH (`ec2_public_key`) são declaradas como variáveis Terraform com `sensitive = true` e sem valores default. Os valores ficam no arquivo `terraform.tfvars`, que não é versionado (listado no `.gitignore`). Em CI, são armazenados como GitHub Secrets e injetados como variáveis de ambiente no workflow.

O acesso SSH à EC2 é limitado ao CIDR definido em `ssh_allowed_cidr`. Recomenda-se preencher essa variável com o IP do operador no formato `/32` no `terraform.tfvars`. O default `0.0.0.0/0` existe apenas para o `terraform plan` do CI e vem acompanhado de um aviso de segurança na `description` da variável e da regra do Security Group.

O acesso IAM na EC2 é feito via data source `aws_iam_instance_profile`, referenciando o `LabInstanceProfile` preexistente no Learner Lab. Nenhuma IAM role, user ou policy adicional é criada pelo Terraform, respeitando as restrições do ambiente. As senhas injetadas no `user_data.sh` ficam visíveis via `ec2:DescribeInstanceAttribute`; em produção, o recomendado seria usar o AWS Secrets Manager.

## Escalabilidade

A arquitetura atual tem limitações inerentes ao Learner Lab: EC2 única em uma única AZ sem balanceador de carga, RDS single-AZ com classe `db.t3.micro`, `moodledata` em volume Docker local (sem compartilhamento entre instâncias) e HTTP sem TLS (sem ACM nem Route 53 disponíveis no Lab).

Para um ambiente de produção, as evoluções recomendadas são:

- **Computação**: substituir a EC2 por um Auto Scaling Group com Launch Template (reaproveitando o `user_data.sh`) atrás de um Application Load Balancer, distribuindo instâncias em múltiplas AZs.
- **Armazenamento de arquivos**: mover o `moodledata` para Amazon EFS, montado em todas as instâncias do ASG, eliminando o estado local.
- **Banco de dados**: habilitar `multi_az = true`, aumentar a classe para `db.t3.small` ou superior e adicionar réplicas de leitura para carga de leitura intensa.
- **Cache e sessões**: adicionar ElastiCache (Redis) para armazenar sessões de usuário e cache de aplicação do Moodle.
- **TLS e DNS**: provisionar certificado via ACM e registro DNS via Route 53, com CloudFront na frente para servir conteúdo estático com baixa latência.
- **Rede**: mover a aplicação para subnets privadas com NAT Gateway, expondo apenas o ALB na subnet pública.
- **Estado remoto**: usar backend S3 com tabela DynamoDB para lock de state, viabilizando execuções concorrentes e recuperação após falha.

No Terraform, as principais adições seriam: `aws_launch_template`, `aws_autoscaling_group`, `aws_lb` e `aws_lb_target_group` (computação); `aws_efs_file_system` e `aws_efs_mount_target` (armazenamento); `multi_az = true` no RDS; uma segunda subnet pública em outra AZ para o ALB; `aws_elasticache_replication_group` (cache).

## Custo Estimado

Valores obtidos na AWS Pricing Calculator, região US East (N. Virginia), On-Demand, uso de 100% (730 h/mês), sem custo inicial.

| Serviço | Tipo/Configuração | Custo estimado (USD/mês) |
|---|---|---|
| EC2 | `t3.micro`, Linux, On-Demand, 730 h (0,0104 USD/h) | 7,59 |
| Armazenamento EBS (EC2) | 20 GB gp3 | 1,60 |
| Transferência de dados | 10 GB/mês de saída para a internet | 0,90 |
| RDS PostgreSQL | `db.t3.micro`, Single-AZ, On-Demand, 730 h + 20 GB gp2 | 15,44 |
| IPv4 público (VPC) | 1 endereço em uso | 3,65 |
| **Total estimado** | | **29,18** |

Custo total em 12 meses: 350,16 USD. A calculadora não desconta o nível gratuito de transferência de dados (100 GB/mês), por isso a transferência aparece com 0,90 USD.

Link da estimativa original (feita com `t3.medium`, 51,96 USD/mês; a linha da EC2 acima foi recalculada para `t3.micro` com o preço On-Demand de 0,0104 USD/h): [https://calculator.aws/#/estimate?id=1911f6481eb210f28633435e652bd48764ce6476](https://calculator.aws/#/estimate?id=1911f6481eb210f28633435e652bd48764ce6476)
