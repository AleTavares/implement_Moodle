# Design de Arquitetura — Moodle na AWS

## Visão Geral

A solução provisiona o Moodle 4.x em uma instância EC2 `t3.micro` na região `us-east-1`, executando a imagem `bitnami/moodle:4` via Docker Compose. O banco de dados é um RDS PostgreSQL 15 (`db.t3.micro`) em subnet privada, inacessível diretamente pela Internet.

Toda a infraestrutura é declarada em Terraform (`provider aws ~> 5.0`), dividida em três módulos independentes: `networking`, `compute` e `database`. Nenhum recurso IAM é criado — o perfil `LabInstanceProfile` pré-existente do AWS Learn Lab é referenciado via data source.

O acesso externo ao Moodle ocorre pela porta 80 do DNS público da EC2. HTTPS não é viável no Learn Lab (ACM e CloudFront são bloqueados), o que é uma limitação aceita para o ambiente educacional.

## Diagrama de Arquitetura

```
                        Internet
                           │
                     HTTP :80 / SSH :22
                           │
                   ┌───────▼────────┐
                   │ Internet       │
                   │ Gateway        │
                   └───────┬────────┘
                           │
              VPC — 10.0.0.0/16 (us-east-1)
        ┌──────────────────┴──────────────────────┐
        │                                         │
        │  Route Table Pública                    │
        │  0.0.0.0/0 → IGW                        │
        │                                         │
        │  ┌──────────────────────────────────┐   │
        │  │ Subnet Pública                   │   │
        │  │ 10.0.1.0/24  us-east-1a          │   │
        │  │                                  │   │
        │  │  ┌──────────────────────────┐    │   │
        │  │  │ sg-app                   │    │   │
        │  │  │ ingress 80/tcp 0.0.0.0/0 │    │   │
        │  │  │ ingress 22/tcp <meu-IP>  │    │   │
        │  │  │                          │    │   │
        │  │  │  EC2 t3.micro            │    │   │
        │  │  │  Amazon Linux 2023       │    │   │
        │  │  │  Docker + Moodle 4.x     │    │   │
        │  │  └───────────┬──────────────┘    │   │
        │  └──────────────│──────────────────-┘   │
        │                 │ PostgreSQL :5432       │
        │  ┌──────────────▼──────────────────┐    │
        │  │ Subnet Privada 1                 │    │
        │  │ 10.0.3.0/24  us-east-1a          │    │
        │  │                                  │    │
        │  │  ┌──────────────────────────┐    │    │
        │  │  │ sg-db                    │    │    │
        │  │  │ ingress 5432 ← sg-app    │    │    │
        │  │  │                          │    │    │
        │  │  │  RDS PostgreSQL 15        │    │    │
        │  │  │  db.t3.micro  20 GB       │    │    │
        │  │  │  publicly_accessible=false│    │    │
        │  │  └──────────────────────────┘    │    │
        │  └──────────────────────────────────┘    │
        │                                          │
        │  ┌──────────────────────────────────┐    │
        │  │ Subnet Privada 2                  │    │
        │  │ 10.0.4.0/24  us-east-1b           │    │
        │  │ (DB Subnet Group — 2ª AZ)         │    │
        │  └──────────────────────────────────┘    │
        └──────────────────────────────────────────┘
```

> A Subnet Privada 2 (`us-east-1b`) não hospeda nenhuma instância RDS ativa; é exigida pelo `aws_db_subnet_group`, que requer no mínimo duas AZs distintas.

## Decisões de Design

| Componente | Escolha | Justificativa |
|---|---|---|
| Tipo de instância EC2 | `t3.micro` | 2 vCPUs e 1 GB RAM suficientes para carga educacional; menor custo no crédito do Learn Lab |
| Engine do banco de dados | RDS PostgreSQL 15 | Compatível com a imagem `postgres:15` do ambiente Docker local; suportado no Learn Lab |
| Classe da instância RDS | `db.t3.micro` | Instância de menor custo disponível; suficiente para sessões de estudo |
| AMI da EC2 | Amazon Linux 2023 | AMI mantida pela AWS; Docker instalável via `dnf` sem repositório externo |
| Topologia de rede | 1 subnet pública + 2 privadas | EC2 precisa de IP público para HTTP/SSH; RDS deve ficar isolado em subnet privada; 2 AZs são obrigatórias para o `aws_db_subnet_group` |
| Acesso IAM na EC2 | `LabInstanceProfile` via data source | O Learn Lab proíbe criação de recursos IAM; o perfil pré-existente é referenciado sem `resource "aws_iam_*"` |
| Sem HTTPS | Porta 80 no DNS público da EC2 | ACM e CloudFront são bloqueados no Learn Lab; a limitação é documentada e aceita para o escopo educacional |
| Backend Terraform | Local (`terraform.tfstate`) | Suficiente para uso individual no Lab; `backend.tf.example` documenta a migração para S3 + DynamoDB se necessário |

## Componentes

### VPC

CIDR `10.0.0.0/16`, região `us-east-1`, `enable_dns_support = true`, `enable_dns_hostnames = true`. DNS habilitado para que o RDS gere um hostname resolvível dentro da VPC.

### Subnets

| Nome | Tipo | CIDR | AZ | Recurso hospedado |
|---|---|---|---|---|
| `moodle-challenge-public-1` | Pública | `10.0.1.0/24` | us-east-1a | EC2 |
| `moodle-challenge-public-2` | Pública | `10.0.2.0/24` | us-east-1b | — |
| `moodle-challenge-private-1` | Privada | `10.0.3.0/24` | us-east-1a | RDS (instância ativa) |
| `moodle-challenge-private-2` | Privada | `10.0.4.0/24` | us-east-1b | RDS (subnet group) |

### Internet Gateway e Route Table

Um Internet Gateway (`moodle-challenge-igw`) está associado à VPC. A route table pública (`moodle-challenge-public-rt`) contém a rota `0.0.0.0/0 → IGW` e está associada às duas subnets públicas via `aws_route_table_association`. As subnets privadas não têm rota para o IGW.

### Security Group — EC2 (`sg-app`)

| Direção | Porta | Protocolo | Origem |
|---|---|---|---|
| Ingress | 80 | TCP | `0.0.0.0/0` |
| Ingress | 22 | TCP | `var.ssh_allowed_cidr` |
| Egress | all | all | `0.0.0.0/0` |

### Security Group — RDS (`sg-db`)

| Direção | Porta | Protocolo | Origem |
|---|---|---|---|
| Ingress | 5432 | TCP | `sg-app` (referência de SG, não CIDR) |
| Egress | all | all | `0.0.0.0/0` |

### Instância EC2

`t3.micro`, AMI Amazon Linux 2023 (filtro `al2023-ami-*-x86_64`, `most_recent = true`), subnet pública `us-east-1a`, `iam_instance_profile = LabInstanceProfile`. O `user_data.sh` é renderizado via `templatefile` com as credenciais do RDS; no boot instala Docker via `dnf`, adiciona o plugin Docker Compose v2 e executa `docker compose up -d` com a imagem `bitnami/moodle:4`.

### RDS PostgreSQL

Engine `postgres` versão `15`, classe `db.t3.micro`, `allocated_storage = 20` GB, `publicly_accessible = false`, `skip_final_snapshot = true`. Vinculado ao `aws_db_subnet_group` que agrupa as duas subnets privadas.

## Segurança

**Isolamento de rede:** o RDS reside em subnets privadas sem rota para o IGW. O atributo `publicly_accessible = false` impede a atribuição de IP público à instância. O acesso ao banco ocorre apenas de dentro da VPC, pelo fluxo `EC2 → RDS`.

**Menor privilégio nos Security Groups:** o `sg-db` aceita a porta 5432 exclusivamente do `sg-app` via referência de Security Group (`security_groups = [aws_security_group.app.id]`), não via bloco CIDR. Qualquer recurso fora do `sg-app` é bloqueado mesmo dentro da VPC.

**SSH restrito:** a porta 22 é liberada apenas para `var.ssh_allowed_cidr`, que não tem valor default e deve ser fornecido com o IP do operador (`/32`) no `terraform.tfvars`. Não há fallback para `0.0.0.0/0`.

**Credenciais sem hardcode:** `db_password` e `db_username` são declaradas com `sensitive = true` e sem valor default; são injetadas via `terraform.tfvars` (ignorado pelo `.gitignore`). No `user_data.sh` os valores chegam via `templatefile` e nunca aparecem em texto literal nos arquivos `.tf`.

**IAM via data source:** nenhum `resource "aws_iam_*"` é criado. O `data "aws_iam_instance_profile" "lab"` referencia `LabInstanceProfile`, respeitando a restrição do Learn Lab e evitando permissões excessivas.

## Escalabilidade

O ambiente atual é Single-AZ para EC2 e Single-AZ para RDS — adequado para estudo, sem redundância. Para um ambiente de produção, as mudanças seriam:

| Limitação atual | Caminho de escala |
|---|---|
| EC2 única, sem auto scaling | Auto Scaling Group + Application Load Balancer na porta 80 |
| RDS Single-AZ | `multi_az = true` na `aws_db_instance` |
| Sem cache | ElastiCache Redis para sessões e cache de objetos do Moodle |
| HTTP sem TLS | ACM + ALB com listener HTTPS + redirecionamento 80→443 |
| Estado Terraform local | Backend S3 + lock DynamoDB (`backend.tf`) |
| Imagem Docker sem tag fixa | Travar `bitnami/moodle:4.x.x` para deploys reproduzíveis |

## Custo Estimado

Preços On-Demand em `us-east-1`, 730 horas/mês (uso contínuo). Fonte: [instances.usage.ai](https://instances.usage.ai) e [usage.ai/blogs/aws/ebs-pricing](https://www.usage.ai/blogs/aws/ebs-pricing/) — preços de lista, sem desconto de Reserved Instances ou Savings Plans.

| Serviço | Tipo / Configuração | Preço unitário | Custo/mês (USD) |
|---|---|---|---|
| EC2 | `t3.micro`, Linux, On-Demand, 730 h | $0.0104/h | $7.59 |
| RDS PostgreSQL | `db.t3.micro`, Single-AZ, 730 h | $0.018/h | $13.14 |
| EBS (EC2 root) | 8 GB gp3 | $0.08/GB-mês | $0.64 |
| RDS Storage | 20 GB gp2 | $0.115/GB-mês | $2.30 |
| Transferência de dados | ~1 GB saída/mês | $0.09/GB | $0.09 |
| **Total estimado** | | | **$23.76** |

> Crédito mensal típico do AWS Learn Lab: USD 100. A infraestrutura completa consome ~24% desse crédito por mês com uso contínuo. Execute `terraform destroy` ao final de cada sessão para evitar cobranças desnecessárias.

> Referência para estimativa personalizada: [AWS Pricing Calculator](https://calculator.aws/)
