# Design — Moodle Docker AWS Challenge

Este documento descreve as decisões de implementação, a estrutura de arquivos a ser criada e os contratos entre componentes. É a referência técnica para quem implementa; os requisitos formais estão em `requirements.md`.

---

## 1. Visão geral da solução

A solução é dividida em duas camadas independentes que convergem no deploy final:

- **Camada local (Docker):** o `docker-compose.yml` e o `Dockerfile` já existem no template e estão funcionais. A tarefa é validar o ambiente, ajustar o `.env` e garantir que o health check passe.
- **Camada nuvem (Terraform):** toda a árvore `terraform/` é criada do zero com três módulos independentes (`networking`, `compute`, `database`) orquestrados por um root module em `terraform/main.tf`.

As duas camadas compartilham o mesmo banco de dados PostgreSQL 15 e o mesmo contêiner Moodle; a diferença é onde esses componentes rodam — localmente em Docker ou na AWS com EC2 + RDS.

---

## 2. Estrutura de arquivos a criar

```
terraform/
├── versions.tf                  # provider AWS ~> 5.0, terraform >= 1.5
├── main.tf                      # instancia os 3 módulos
├── variables.tf                 # variáveis raiz (region, project_name, etc.)
├── outputs.tf                   # ec2_public_dns, rds_endpoint, vpc_id
├── terraform.tfvars.example     # valores de exemplo (sem segredos reais)
└── modules/
    ├── networking/
    │   ├── main.tf              # VPC, subnets, IGW, route table, SGs
    │   ├── variables.tf
    │   └── outputs.tf
    ├── compute/
    │   ├── main.tf              # aws_key_pair, data LabRole, aws_instance
    │   ├── variables.tf
    │   ├── outputs.tf
    │   └── user_data.sh         # script de boot da EC2
    └── database/
        ├── main.tf              # aws_db_subnet_group, aws_db_instance
        ├── variables.tf
        └── outputs.tf

docs/
└── architecture-design.md       # preenchido a partir do template

.github/workflows/
└── terraform-plan.yml           # workflow_dispatch com terraform plan
```

---

## 3. versions.tf

Único arquivo `.tf` sem `# TODO:` por design — é declarativo e não exige customização do aluno.

```hcl
terraform {
  required_version = ">= 1.5"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
  }
}

provider "aws" {
  region = var.aws_region
}
```

A região é passada por variável para manter `versions.tf` sem valores hardcoded. O default de `aws_region` em `variables.tf` é `"us-east-1"`.

---

## 4. Módulo networking

### Recursos

| Recurso Terraform | Nome lógico | Configuração-chave |
|---|---|---|
| `aws_vpc` | `main` | `cidr_block = var.vpc_cidr`, `enable_dns_hostnames = true` |
| `aws_subnet` | `public` | `10.0.1.0/24`, `us-east-1a`, `map_public_ip_on_launch = true` |
| `aws_subnet` | `private_a` | `10.0.2.0/24`, `us-east-1a` |
| `aws_subnet` | `private_b` | `10.0.3.0/24`, `us-east-1b` |
| `aws_internet_gateway` | `main` | associado à VPC |
| `aws_route_table` | `public` | rota `0.0.0.0/0 → IGW` |
| `aws_route_table_association` | `public` | subnet pública ↔ route table pública |
| `aws_security_group` | `ec2` | ingresso 80/0.0.0.0/0, ingresso 22/`var.ssh_allowed_cidr`, egresso irrestrito |
| `aws_security_group` | `rds` | ingresso 5432 somente de `aws_security_group.ec2.id` |

### Regra crítica do SG do RDS

A regra de ingresso do RDS **deve** usar `source_security_group_id`, nunca `cidr_blocks`:

```hcl
# dentro de aws_security_group "rds" ou como aws_security_group_rule separado
ingress {
  from_port                = 5432
  to_port                  = 5432
  protocol                 = "tcp"
  security_groups          = [aws_security_group.ec2.id]
  description              = "PostgreSQL acessível apenas pela EC2"
}
```

### Variáveis de entrada

| Variável | Tipo | Default | Descrição |
|---|---|---|---|
| `project_name` | `string` | — | Prefixo para nomes dos recursos |
| `vpc_cidr` | `string` | `"10.0.0.0/16"` | CIDR da VPC |
| `ssh_allowed_cidr` | `string` | — | CIDR permitido na porta 22 da EC2 |

### Outputs

| Output | Valor |
|---|---|
| `vpc_id` | `aws_vpc.main.id` |
| `public_subnet_id` | `aws_subnet.public.id` |
| `private_subnet_ids` | `[aws_subnet.private_a.id, aws_subnet.private_b.id]` |
| `ec2_security_group_id` | `aws_security_group.ec2.id` |
| `rds_security_group_id` | `aws_security_group.rds.id` |

---

## 5. Módulo compute

### Recursos

| Recurso Terraform | Nome lógico | Configuração-chave |
|---|---|---|
| `data "aws_iam_instance_profile"` | `lab_role` | `name = "LabRole"` |
| `aws_key_pair` | `moodle` | `public_key = var.ec2_public_key` |
| `aws_instance` | `moodle` | `t3.medium`, AMI Amazon Linux 2023, subnet pública, `iam_instance_profile = data.aws_iam_instance_profile.lab_role.name` |

### AMI Amazon Linux 2023

Usar data source para buscar a AMI mais recente, evitando IDs hardcoded que variam por região:

```hcl
data "aws_ami" "amazon_linux_2023" {
  most_recent = true
  owners      = ["amazon"]

  filter {
    name   = "name"
    values = ["al2023-ami-*-x86_64"]
  }
}
```

### Injeção do user_data

```hcl
user_data = templatefile("${path.module}/user_data.sh", {
  db_host     = var.db_host
  db_port     = var.db_port
  db_name     = var.db_name
  db_user     = var.db_user
  db_password = var.db_password
})
```

### user_data.sh — sequência de boot

O script deve seguir esta ordem e logar cada etapa em `/var/log/user-data.log`:

1. Atualizar pacotes do sistema (`dnf update -y`).
2. Instalar Docker Engine via repositório oficial do Amazon Linux 2023 (`dnf install -y docker`).
3. Iniciar e habilitar o serviço Docker (`systemctl enable --now docker`).
4. Instalar o Docker Compose v2 como plugin CLI (baixar binário para `/usr/local/lib/docker/cli-plugins/docker-compose` a partir do GitHub releases).
5. Adicionar o usuário `ec2-user` ao grupo `docker`.
6. Criar o diretório `/opt/moodle/`.
7. Criar `/opt/moodle/docker-compose.yml` com a definição dos serviços `moodle` e `db` apontando para o RDS externo (sem serviço `db` local — apenas o serviço `moodle` conectando-se ao RDS via variáveis de ambiente).
8. Criar `/opt/moodle/.env` com as variáveis interpoladas pelo `templatefile()`.
9. Executar `docker compose -f /opt/moodle/docker-compose.yml up -d`.

**Observação sobre o docker-compose.yml do user_data:** na EC2, o banco é o RDS externo, não um contêiner. O `docker-compose.yml` gerado pelo `user_data.sh` deve declarar apenas o serviço `moodle` (sem o serviço `db`) e apontar `MOODLE_DATABASE_HOST` para o endpoint do RDS.

### Variáveis de entrada

| Variável | Tipo | Sensível | Descrição |
|---|---|---|---|
| `project_name` | `string` | não | Prefixo para nomes |
| `public_subnet_id` | `string` | não | ID da subnet pública |
| `ec2_security_group_id` | `string` | não | SG da EC2 |
| `ec2_public_key` | `string` | não | Chave pública SSH |
| `db_host` | `string` | não | Endpoint do RDS |
| `db_port` | `number` | não | Porta do RDS (5432) |
| `db_name` | `string` | não | Nome do banco |
| `db_user` | `string` | sim | Usuário do banco |
| `db_password` | `string` | sim | Senha do banco |

### Outputs

| Output | Valor |
|---|---|
| `ec2_public_dns` | `aws_instance.moodle.public_dns` |
| `ec2_instance_id` | `aws_instance.moodle.id` |

---

## 6. Módulo database

### Recursos

| Recurso Terraform | Nome lógico | Configuração-chave |
|---|---|---|
| `aws_db_subnet_group` | `moodle` | `subnet_ids = var.private_subnet_ids` |
| `aws_db_instance` | `moodle` | `engine = "postgres"`, `engine_version = "15"`, `instance_class = "db.t3.micro"`, `allocated_storage = 20`, `publicly_accessible = false`, `skip_final_snapshot = true` |

### Variáveis de entrada

| Variável | Tipo | Sensível | Descrição |
|---|---|---|---|
| `project_name` | `string` | não | Prefixo para nomes |
| `private_subnet_ids` | `list(string)` | não | IDs das subnets privadas |
| `rds_security_group_id` | `string` | não | SG do RDS |
| `db_name` | `string` | não | Nome do banco |
| `db_username` | `string` | **sim** | Usuário do banco |
| `db_password` | `string` | **sim** | Senha do banco |

### Outputs

| Output | Valor | Sensível |
|---|---|---|
| `rds_endpoint` | `aws_db_instance.moodle.address` | não |
| `rds_port` | `aws_db_instance.moodle.port` | não |

---

## 7. Root module (terraform/)

### main.tf — ordem de instanciação

```
networking → database → compute
```

O módulo `compute` depende de `database` (precisa do `rds_endpoint`) e de `networking` (precisa do `public_subnet_id` e `ec2_security_group_id`). O módulo `database` depende de `networking` (precisa de `private_subnet_ids` e `rds_security_group_id`). Terraform resolve essas dependências automaticamente pelas referências de output.

### variables.tf raiz — variáveis obrigatórias

| Variável | Tipo | Sensível | Default |
|---|---|---|---|
| `aws_region` | `string` | não | `"us-east-1"` |
| `project_name` | `string` | não | `"moodle-challenge"` |
| `ec2_instance_type` | `string` | não | `"t3.medium"` |
| `ec2_public_key` | `string` | não | — |
| `ssh_allowed_cidr` | `string` | não | — |
| `db_username` | `string` | **sim** | — |
| `db_password` | `string` | **sim** | — |
| `db_name` | `string` | não | `"moodle"` |

### outputs.tf raiz

```hcl
output "vpc_id" {
  value = module.networking.vpc_id
}

output "ec2_public_dns" {
  value = module.compute.ec2_public_dns
}

output "rds_endpoint" {
  value = module.database.rds_endpoint
}
```

---

## 8. Workflow terraform-plan.yml

O stub existente em `.github/workflows/terraform-plan.yml` deve ser substituído pela implementação completa. Estrutura do job `terraform-plan`:

```
steps:
  1. actions/checkout@v4
  2. aws-actions/configure-aws-credentials@v4
       aws-access-key-id:     ${{ secrets.AWS_ACCESS_KEY_ID }}
       aws-secret-access-key: ${{ secrets.AWS_SECRET_ACCESS_KEY }}
       aws-session-token:     ${{ secrets.AWS_SESSION_TOKEN }}
       aws-region:            us-east-1
  3. hashicorp/setup-terraform@v3  (terraform_version: "~1.9")
  4. terraform init -backend=false  (working-directory: terraform)
  5. terraform plan                 (working-directory: terraform)
```

O trigger `on: workflow_dispatch` aceita o input opcional `terraform_dir` (default `terraform`) para permitir rodar o plan em subdiretórios alternativos sem editar o YAML.

O job **não deve** conter `if: false` nem o job `placeholder`. O bloco `on: {}` do stub deve ser substituído pelo `workflow_dispatch` real.

---

## 9. docs/architecture-design.md

Gerado copiando `docs/architecture-design-template.md` e substituindo todos os blocos `<!-- TODO: ... -->` por conteúdo real. As seções obrigatórias e seus títulos exatos são verificados pelo teste `test_architecture_template_sections.py`:

- `## Visão Geral`
- `## Diagrama de Arquitetura`
- `## Decisões de Design`
- `## Componentes` com subseções `### VPC`, `### Subnets`, `### Internet Gateway e Route Table`, `### Security Group — EC2`, `### Security Group — RDS`, `### Instância EC2`, `### RDS PostgreSQL`
- `## Segurança`
- `## Escalabilidade`
- `## Custo Estimado`

O diagrama pode ser Mermaid, uma imagem PNG/SVG ou draw.io exportado. Deve cobrir: VPC + CIDR, subnets pública e privadas, IGW, Route Table, EC2 (t3.medium), RDS (db.t3.micro), SG-EC2, SG-RDS e o fluxo Internet → IGW → EC2 → RDS.

A seção `## Custo Estimado` deve ter valores numéricos reais da AWS Pricing Calculator e um link para a estimativa gerada (URL do tipo `https://calculator.aws/pricing/2/saveduserconfig?key=...`).

---

## 10. Restrições absolutas (resumo técnico)

Estas restrições derivam das limitações do AWS Learner Lab e são verificadas na rubrica:

| Proibido | Alternativa obrigatória |
|---|---|
| `resource "aws_iam_role"` | `data "aws_iam_instance_profile"` com `name = "LabRole"` |
| `resource "aws_iam_instance_profile"` | idem |
| `resource "aws_iam_user"` | não aplicável ao desafio |
| `resource "aws_route53_*"` | DNS público automático da EC2 (`public_dns`) |
| `resource "aws_acm_*"` | HTTP sem TLS na porta 80 |
| `resource "aws_cloudfront_*"` | acesso direto pelo DNS da EC2 |
| `cidr_blocks` na porta 5432 do RDS | `source_security_group_id` apontando para o SG da EC2 |
| `publicly_accessible = true` no RDS | `publicly_accessible = false` obrigatório |

---

## 11. Ordem de implementação recomendada

1. Validar o ambiente Docker local (`docker compose up -d` + health check).
2. Criar `terraform/versions.tf` e `terraform/variables.tf` raiz.
3. Implementar o módulo `networking` (sem dependências externas).
4. Implementar o módulo `database` (depende de outputs do `networking`).
5. Implementar o módulo `compute` incluindo o `user_data.sh` (depende dos dois anteriores).
6. Preencher `terraform/main.tf` e `terraform/outputs.tf` raiz.
7. Executar `terraform fmt`, `terraform validate` e `terraform plan`.
8. Implementar o workflow `terraform-plan.yml`.
9. Preencher `docs/architecture-design.md` a partir do template.
10. Executar os testes Python (`pytest tests/ -v`) para verificar conformidade estrutural.
