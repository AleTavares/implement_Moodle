# Template: Design de Arquitetura

---

## Visão Geral

Esta solução implanta o Moodle 4.x na AWS por meio de infraestrutura gerenciada inteiramente com Terraform na região `us-east-1`. O objetivo é oferecer um ambiente de aprendizagem LMS disponível publicamente via HTTP, com banco de dados gerenciado em rede privada, respeitando as restrições do AWS Learn Lab (sem criação de IAM roles, sem Route 53, ACM ou CloudFront).

Os serviços AWS provisionados são: uma VPC (`10.0.0.0/16`) com subnets pública e privadas, um Internet Gateway com Route Table pública, uma instância EC2 `t3.medium` com Amazon Linux 2023 na subnet pública, e uma instância RDS PostgreSQL 15 `db.t3.micro` nas subnets privadas. A segurança de rede é aplicada por dois Security Groups distintos — um para a EC2 e outro para o RDS.

O Moodle é executado na EC2 como contêiner Docker usando a imagem `bitnami/moodle:4`, mapeando a porta `80` do host para a porta `8080` do contêiner. O script `user_data.sh` instala o Docker Engine 24+ e o Docker Compose v2 no primeiro boot da instância, cria o arquivo `docker-compose.yml` com as variáveis de conexão ao banco de dados e executa `docker compose up -d`, tornando o Moodle acessível sem qualquer intervenção manual via SSH.

A instância EC2 conecta-se ao RDS via TCP na porta 5432 através da rede privada da VPC. O RDS nunca é exposto à internet (`publicly_accessible = false`), e o Security Group do RDS permite conexões na porta 5432 exclusivamente a partir do Security Group da EC2. As credenciais do banco de dados são injetadas no `docker-compose.yml` pela função `templatefile()` do Terraform, sem nenhum valor literal no código-fonte.

## Diagrama de Arquitetura

```mermaid
graph TD
    INTERNET["🌐 Internet"]

    subgraph VPC["VPC — 10.0.0.0/16  (us-east-1)"]
        IGW["Internet Gateway"]
        RT["Route Table Pública\n0.0.0.0/0 → IGW"]

        subgraph PublicSubnet["Subnet Pública — 10.0.1.0/24  (us-east-1a)"]
            SG_EC2["Security Group EC2\nIngresso: TCP 80 (0.0.0.0/0)\nIngresso: TCP 22 (ssh_allowed_cidr)\nEgresso: tudo liberado"]
            EC2["EC2 t3.medium\nAmazon Linux 2023\nDocker + bitnami/moodle:4\nPorta 80→8080"]
        end

        subgraph PrivateSubnetA["Subnet Privada A — 10.0.2.0/24  (us-east-1a)"]
            SG_RDS["Security Group RDS\nIngresso: TCP 5432\n← origem: SG EC2"]
            RDS["RDS PostgreSQL 15\ndb.t3.micro · 20 GB gp2\npublicly_accessible = false"]
        end

        subgraph PrivateSubnetB["Subnet Privada B — 10.0.3.0/24  (us-east-1b)"]
            RDS_SG2["DB Subnet Group\n(AZ-B obrigatória\npelo aws_db_subnet_group)"]
        end
    end

    LABROLE["LabRole\n(IAM Instance Profile\nvia data source)"]

    INTERNET -->|"HTTP :80"| IGW
    IGW --> RT
    RT --> EC2
    EC2 -->|"PostgreSQL :5432"| RDS
    RDS -.->|"subnet group"| RDS_SG2
    EC2 -.->|"assume profile"| LABROLE
```

> **Nota:** o RDS não possui IP público nem está em subnet pública. A subnet privada B (`us-east-1b`) é exigida pelo `aws_db_subnet_group`, que requer ao menos 2 AZs distintas — não há instância RDS ativa nela.

## Decisões de Design

| Componente | Escolha | Justificativa |
|---|---|---|
| Tipo de instância EC2 | `t3.medium` | A instância `t3.medium` oferece 2 vCPUs e 4 GB de RAM, recursos suficientes para executar o Moodle em carga educacional; o tipo `t3` está disponível no AWS Learn Lab e tem custo compatível com os créditos fornecidos. |
| Engine do banco de dados | RDS PostgreSQL 15 | O PostgreSQL 15 garante compatibilidade com o ambiente Docker local (imagem `postgres:15` usada no `docker-compose.yml`), além de ser suportado pelo AWS Learn Lab e recomendado pelo Moodle como banco de dados de produção. |
| Classe da instância RDS | `db.t3.micro` | A `db.t3.micro` é a menor classe disponível para RDS PostgreSQL no AWS Learn Lab, minimizando o consumo de créditos; para carga de estudo, sua capacidade (1 vCPU, 1 GB RAM) é suficiente. |
| AMI da EC2 | Amazon Linux 2023 | A Amazon Linux 2023 é a AMI oficial mais atual mantida pela AWS, com suporte a Docker Engine 24+ via `dnf install docker`, alinhada com o `user_data.sh` do template e com melhor suporte a longo prazo que a AL2. |
| Topologia de rede | 1 subnet pública + 2 privadas | A EC2 é colocada na subnet pública para permitir acesso HTTP e SSH da internet; o RDS fica em subnets privadas por segurança (sem IP público); duas AZs distintas são obrigatórias para o `aws_db_subnet_group` criar o subnet group do RDS. |
| Acesso IAM na EC2 | LabRole via data source | O AWS Learn Lab proíbe a criação de IAM roles, policies e instance profiles; o perfil `LabRole` pré-existente é referenciado com `data "aws_iam_instance_profile"`, evitando qualquer bloco `resource` de IAM no código Terraform. |

## Componentes

### VPC

A VPC `moodle-vpc` é criada com o recurso `aws_vpc` usando o bloco CIDR `10.0.0.0/16`, região `us-east-1`. O parâmetro `enable_dns_hostnames = true` está ativado para que as instâncias recebam nomes DNS públicos, permitindo que o DNS público da EC2 seja resolvido externamente. O parâmetro `enable_dns_support = true` também está habilitado. A VPC isola toda a infraestrutura do projeto em uma rede privada virtual gerenciada.

### Subnets

| Nome | Tipo | CIDR | AZ | Recurso hospedado |
|---|---|---|---|---|
| `moodle-subnet-public` | Pública | `10.0.1.0/24` | `us-east-1a` | Instância EC2 |
| `moodle-subnet-private-a` | Privada | `10.0.2.0/24` | `us-east-1a` | DB Subnet Group (RDS ativo) |
| `moodle-subnet-private-b` | Privada | `10.0.3.0/24` | `us-east-1b` | DB Subnet Group (AZ secundária) |

A subnet pública tem `map_public_ip_on_launch = true`, garantindo que a EC2 receba IP público automaticamente. As subnets privadas não têm rota para o Internet Gateway, impedindo acesso direto à internet.

### Internet Gateway e Route Table

O Internet Gateway `moodle-igw` (`aws_internet_gateway`) é criado e associado à VPC. A Route Table pública `moodle-rt-public` (`aws_route_table`) contém a rota `0.0.0.0/0 → IGW`, e é associada à subnet pública via `aws_route_table_association`. Uma Route Table privada `moodle-rt-private` separada, **sem rota para o IGW**, é associada às duas subnets privadas, garantindo o isolamento do RDS da internet.

### Security Group — EC2

O Security Group `moodle-sg-ec2` (`aws_security_group`) controla o tráfego da instância EC2 com as seguintes regras:

- **Ingresso TCP 80** (`0.0.0.0/0`): permite acesso HTTP ao Moodle de qualquer origem na internet.
- **Ingresso TCP 22** (`var.ssh_allowed_cidr`): permite acesso SSH restrito a um CIDR específico configurado pelo operador — nunca `0.0.0.0/0`.
- **Egresso irrestrito** (`0.0.0.0/0`, todos os protocolos): permite que a EC2 acesse registros Docker, atualizações de pacotes e o RDS na rede privada.

### Security Group — RDS

O Security Group `moodle-sg-rds` (`aws_security_group`) controla o tráfego da instância RDS com as seguintes regras:

- **Ingresso TCP 5432** (origem: `aws_security_group.ec2.id`): permite conexões PostgreSQL exclusivamente a partir do Security Group da EC2 — nenhuma outra origem é autorizada.
- **Egresso irrestrito**: permite respostas de saída.

Essa configuração aplica o princípio do menor privilégio: o banco de dados é acessível apenas pela camada de aplicação (EC2), nunca diretamente da internet.

### Instância EC2

A instância `moodle-ec2` (`aws_instance`) é provisionada com:

- **Tipo:** `t3.medium` (2 vCPUs, 4 GB RAM)
- **AMI:** Amazon Linux 2023 (identificada dinamicamente via `data "aws_ami" "al2023"` com filtro `al2023-ami-*-x86_64`)
- **Subnet:** pública (`10.0.1.0/24`, `us-east-1a`), com IP público atribuído automaticamente
- **Security Group:** `moodle-sg-ec2`
- **Key pair:** `moodle-key` (criado com a chave pública fornecida via variável)
- **IAM Instance Profile:** `LabRole` referenciado via `data "aws_iam_instance_profile"`
- **User data:** o script `user_data.sh` é renderizado via `templatefile()` e instala o Docker Engine 24+, inicia o serviço Docker, cria `/opt/moodle/docker-compose.yml` com as variáveis de conexão ao RDS e executa `docker compose up -d`, tornando o Moodle disponível na porta 80 sem intervenção manual.

### RDS PostgreSQL

A instância `moodle-db` (`aws_db_instance`) é configurada com:

- **Engine:** PostgreSQL, versão `15`
- **Classe:** `db.t3.micro` (1 vCPU, 1 GB RAM)
- **Armazenamento:** 20 GB, tipo `gp2`
- **Multi-AZ:** `false` (desabilitado para reduzir custo no Lab)
- **Acesso público:** `publicly_accessible = false`
- **Subnet group:** `moodle-db-subnet-group`, cobrindo as subnets privadas em `us-east-1a` e `us-east-1b`
- **Security Group:** `moodle-sg-rds`
- **Skip final snapshot:** `true` (facilita destruição do ambiente de estudo)

## Segurança

**Isolamento de rede:** o RDS é colocado exclusivamente em subnets privadas (`10.0.2.0/24` e `10.0.3.0/24`) sem rota para o Internet Gateway. O parâmetro `publicly_accessible = false` impede a atribuição de IP público ao banco de dados, tornando-o inacessível diretamente da internet.

**Princípio do menor privilégio nos Security Groups:** o Security Group do RDS permite a porta 5432 apenas com origem no Security Group da EC2 (referência por ID de SG, não por CIDR). O Security Group da EC2 permite a porta 22 apenas para o CIDR específico configurado pelo operador (`var.ssh_allowed_cidr`), nunca para `0.0.0.0/0`.

**Gerenciamento de credenciais:** todas as senhas e usuários do banco de dados são declarados como variáveis Terraform com `sensitive = true`, impedindo que seus valores apareçam no output de `terraform plan` ou `terraform apply`. As credenciais são injetadas no `docker-compose.yml` via `templatefile()` em tempo de provisionamento — não existem valores literais de senha no código-fonte.

**Restrição de acesso SSH:** a porta 22 da EC2 aceita conexões somente do CIDR informado em `var.ssh_allowed_cidr`. Esse valor não tem default no módulo `networking`, forçando o operador a fornecer explicitamente um intervalo restrito.

**LabRole via data source:** o perfil IAM da EC2 é referenciado com `data "aws_iam_instance_profile" { name = "LabRole" }`. Nenhum bloco `resource "aws_iam_role"`, `resource "aws_iam_user"` ou `resource "aws_iam_instance_profile"` existe em qualquer módulo Terraform, respeitando as restrições do AWS Learn Lab.

## Escalabilidade

**Limitações atuais do AWS Learn Lab:** o ambiente Learn Lab restringe o uso de serviços como Auto Scaling Groups, Application Load Balancers, IAM customizado, Route 53, ACM e CloudFront. A arquitetura atual é de instância única (`t3.medium`) sem alta disponibilidade — uma falha na EC2 causa indisponibilidade do Moodle. O RDS opera com `multi_az = false` e classe `db.t3.micro`, sem réplica de leitura ou failover automático.

**Opções de escalabilidade em produção:** em um ambiente de produção real, a arquitetura seria estendida com:

- **Auto Scaling Group (ASG) + Application Load Balancer (ALB):** múltiplas instâncias EC2 em AZs distintas, com o ALB distribuindo o tráfego HTTP e o ASG ajustando a capacidade de acordo com a carga.
- **RDS Multi-AZ:** ativando `multi_az = true` no `aws_db_instance` para failover automático em caso de falha da AZ primária.
- **Instâncias maiores:** migrar para `t3.large` ou `m6i.large` na EC2 e `db.t3.small` ou superior no RDS para suportar maior número de usuários simultâneos.
- **Amazon S3 + EFS para arquivos do Moodle:** armazenar os arquivos de dados do Moodle (`moodledata`) em S3 (via plugin) ou EFS para permitir que múltiplas instâncias EC2 compartilhem o mesmo armazenamento.
- **Amazon ElastiCache (Redis):** adicionar cache de sessão e de dados para reduzir a carga sobre o RDS.

**Mudanças no Terraform para escalar:** seria necessário adicionar recursos `aws_lb`, `aws_lb_listener`, `aws_autoscaling_group`, `aws_launch_template`, habilitar `multi_az = true` no banco de dados, criar um `aws_efs_file_system` para dados compartilhados e ajustar os Security Groups para permitir tráfego do ALB para as instâncias EC2.

## Custo Estimado

| Serviço | Tipo/Configuração | Custo estimado (USD/mês) |
|---|---|---|
| EC2 | `t3.medium`, On-Demand, 730h | $30,37 |
| RDS PostgreSQL | `db.t3.micro`, 20 GB gp2, 730h | $25,55 |
| Armazenamento EBS (EC2) | 20 GB gp3 | $1,60 |
| Transferência de dados | 10 GB saída | $0,90 |
| **Total estimado** | | **$58,42** |

> Estimativa gerada na AWS Pricing Calculator: [https://calculator.aws/#/estimate?id=f4e88ebb38558c4381ca5aa6d4d6ae285b6c40fd](https://calculator.aws/#/estimate?id=f4e88ebb38558c4381ca5aa6d4d6ae285b6c40fd)
