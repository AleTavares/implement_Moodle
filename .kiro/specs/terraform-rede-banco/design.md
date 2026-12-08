# Design Document

## Overview

Este documento descreve o design técnico para a criação da infraestrutura Terraform que cobre os módulos `networking` e `database`, os arquivos raiz do projeto Terraform e um stub do módulo `compute`. O objetivo é provisionar, via Terraform, a VPC, subnets, security groups, Internet Gateway e instância RDS PostgreSQL 15 no AWS Learn Lab (`us-east-1`), seguindo as restrições de permissão do ambiente educacional e as boas práticas definidas em `docs/security-practices.md`.

A entrega deve passar em `terraform fmt -check -recursive`, `terraform validate` e `pytest tests/` sem quebrar nenhum teste existente.

**Escopo desta spec:**

- Arquivos raiz do Terraform: `versions.tf`, `main.tf`, `variables.tf`, `outputs.tf`, `terraform.tfvars.example`
- Módulo `networking` completo (VPC, subnets, IGW, route table, SG_EC2, SG_RDS)
- Módulo `database` completo (subnet group, RDS PostgreSQL 15)
- Módulo `compute` como stub (três arquivos obrigatórios, outputs nulos)
- Entradas novas no `.gitignore`

**Fora do escopo:** implementação do `user_data.sh` e recursos EC2/key pair — tratados na spec `terraform-compute`.

---

## Architecture

### Topologia de rede

```
us-east-1
└── VPC 10.0.0.0/16  (enable_dns_hostnames = true)
    ├── Subnet pública  10.0.1.0/24  us-east-1a  → EC2 (HTTP/SSH)
    ├── Subnet privada  10.0.2.0/24  us-east-1a  → RDS (AZ-A)
    └── Subnet privada  10.0.3.0/24  us-east-1b  → RDS subnet group (AZ-B)

Internet → IGW → Route Table pública (0.0.0.0/0 → IGW) → Subnet pública → EC2
                                                           EC2 → RDS :5432 (subnet privada)
```

### Diagrama Mermaid

```mermaid
graph TD
    INTERNET["🌐 Internet"]

    subgraph VPC["VPC — 10.0.0.0/16 (us-east-1)"]
        IGW["Internet Gateway"]
        RT["Route Table Pública\n0.0.0.0/0 → IGW"]

        subgraph SUB_PUB["Subnet Pública 10.0.1.0/24 (us-east-1a)"]
            SG_EC2["SG EC2\n:80 de 0.0.0.0/0\n:22 de ssh_allowed_cidr\negress: tudo"]
        end

        subgraph SUB_PRIV_A["Subnet Privada 10.0.2.0/24 (us-east-1a)"]
            SG_RDS["SG RDS\n:5432 somente de SG_EC2"]
            RDS["RDS PostgreSQL 15\ndb.t3.micro · 20 GB\npublicly_accessible=false"]
        end

        subgraph SUB_PRIV_B["Subnet Privada 10.0.3.0/24 (us-east-1b)"]
            SG_RDS2["(subnet group — AZ obrigatória)"]
        end
    end

    INTERNET -->|"HTTP :80"| IGW
    IGW --> RT
    RT --> SG_EC2
    SG_EC2 -->|":5432"| SG_RDS
    SG_RDS --> RDS
    RDS -.->|"subnet group"| SG_RDS2
```

### Fluxo entre módulos

```mermaid
graph LR
    ROOT["terraform/\nmain.tf"] -->|"project_name\naws_region\nssh_allowed_cidr"| NET["module.networking"]
    ROOT -->|"project_name\ndb_username\ndb_password\ndb_name\nprivate_subnet_ids\nrds_security_group_id"| DB["module.database"]
    ROOT -->|"project_name\naws_region"| COMP["module.compute (stub)"]
    NET -->|"private_subnet_ids\nrds_security_group_id"| DB
    NET -->|"public_subnet_id\nec2_security_group_id"| COMP
```

---

## Components and Interfaces

### Estrutura de arquivos a criar

```
terraform/
├── versions.tf                      ← provider AWS ~> 5.0 ; required_version ~> 1.9
├── main.tf                          ← instancia os 3 módulos
├── variables.tf                     ← variáveis raiz (9 variáveis)
├── outputs.tf                       ← vpc_id, rds_endpoint
├── terraform.tfvars.example         ← placeholders sem valores reais
└── modules/
    ├── networking/
    │   ├── main.tf                  ← VPC, subnets, IGW, RT, SG_EC2, SG_RDS
    │   ├── variables.tf
    │   └── outputs.tf
    ├── database/
    │   ├── main.tf                  ← aws_db_subnet_group, aws_db_instance
    │   ├── variables.tf
    │   └── outputs.tf
    └── compute/
        ├── main.tf                  ← stub (TODO)
        ├── variables.tf             ← project_name, aws_region
        └── outputs.tf               ← ec2_public_dns = null, ec2_instance_id = null
```

**Entradas novas no `.gitignore`** (a adicionar ao bloco Terraform existente):

```
.terraform/
*.tfstate
*.tfstate.*
tfplan
*.tfplan
crash.log
```

> O arquivo `.terraform.lock.hcl` **não** entra no `.gitignore` — deve ser versionado para reprodutibilidade.

---

### Módulo `networking`

#### Recursos

| Recurso HCL | Atributos principais |
|---|---|
| `aws_vpc.main` | `cidr_block = "10.0.0.0/16"`, `enable_dns_hostnames = true` |
| `aws_subnet.public` | `cidr_block = "10.0.1.0/24"`, `availability_zone = "us-east-1a"`, `map_public_ip_on_launch = true` |
| `aws_subnet.private_a` | `cidr_block = "10.0.2.0/24"`, `availability_zone = "us-east-1a"` |
| `aws_subnet.private_b` | `cidr_block = "10.0.3.0/24"`, `availability_zone = "us-east-1b"` |
| `aws_internet_gateway.main` | `vpc_id = aws_vpc.main.id` |
| `aws_route_table.public` | rota `0.0.0.0/0 → aws_internet_gateway.main.id` |
| `aws_route_table_association.public` | associa `aws_route_table.public` à `aws_subnet.public` |
| `aws_security_group.ec2` | ingress TCP 80 `0.0.0.0/0`; ingress TCP 22 `var.ssh_allowed_cidr`; egress `-1` `0.0.0.0/0` |
| `aws_security_group.rds` | ingress TCP 5432 `security_groups = [aws_security_group.ec2.id]` (nunca `cidr_blocks`) |

#### Variáveis de entrada

| Nome | Tipo | Obrigatória | Descrição |
|---|---|---|---|
| `project_name` | `string` | sim | Prefixo para nomenclatura dos recursos |
| `aws_region` | `string` | sim | Região AWS (passada pelo raiz) |
| `ssh_allowed_cidr` | `string` | sim | CIDR autorizado para SSH; validação: formato `x.x.x.x/n` |

Validação recomendada para `ssh_allowed_cidr`:

```hcl
validation {
  condition     = can(cidrhost(var.ssh_allowed_cidr, 0))
  error_message = "ssh_allowed_cidr deve ser um CIDR IPv4 válido (ex: 203.0.113.10/32)."
}
```

#### Outputs

| Nome | Valor | Tipo |
|---|---|---|
| `vpc_id` | `aws_vpc.main.id` | `string` |
| `public_subnet_id` | `aws_subnet.public.id` | `string` |
| `private_subnet_ids` | `[aws_subnet.private_a.id, aws_subnet.private_b.id]` | `list(string)` |
| `ec2_security_group_id` | `aws_security_group.ec2.id` | `string` |
| `rds_security_group_id` | `aws_security_group.rds.id` | `string` |

---

### Módulo `database`

#### Recursos

| Recurso HCL | Atributos principais |
|---|---|
| `aws_db_subnet_group.main` | `subnet_ids = var.private_subnet_ids` (AZ-A e AZ-B) |
| `aws_db_instance.moodle` | `engine = "postgres"`, `engine_version = "15"`, `instance_class = "db.t3.micro"`, `allocated_storage = 20`, `storage_type = "gp2"`, `publicly_accessible = false`, `multi_az = false`, `skip_final_snapshot = true` |

O `identifier` da instância RDS deve ser derivado de `var.project_name` (ex.: `"${var.project_name}-db"`).

#### Variáveis de entrada

| Nome | Tipo | Sensitive | Obrigatória | Descrição |
|---|---|---|---|---|
| `project_name` | `string` | não | sim | Prefixo para nomenclatura |
| `private_subnet_ids` | `list(string)` | não | sim | IDs das subnets privadas (vem de `module.networking`) |
| `rds_security_group_id` | `string` | não | sim | ID do SG_RDS (vem de `module.networking`) |
| `db_username` | `string` | **sim** | sim | Usuário master do RDS |
| `db_password` | `string` | **sim** | sim | Senha master do RDS |
| `db_name` | `string` | não | sim | Nome do banco de dados inicial |

#### Outputs

| Nome | Valor | Tipo | Sensitive |
|---|---|---|---|
| `rds_endpoint` | `aws_db_instance.moodle.address` | `string` | não |
| `rds_port` | `aws_db_instance.moodle.port` | `number` | não |

> `aws_db_instance.address` retorna o hostname sem porta — conforme exigido pelo módulo `compute` para montar a conexão Moodle.

---

### Módulo `compute` (stub)

Este módulo existe apenas para satisfazer os testes do template e o `terraform validate`. A implementação real é realizada na spec `terraform-compute`.

#### `main.tf` (stub)

```hcl
# TODO: Implementar na spec terraform-compute — EC2, key pair, user_data.sh e LabRole.
```

#### Variáveis de entrada mínimas

| Nome | Tipo | Descrição |
|---|---|---|
| `project_name` | `string` | Passado pelo raiz |
| `aws_region` | `string` | Passado pelo raiz |

#### Outputs (nulos)

```hcl
output "ec2_public_dns" {
  # TODO: Será preenchido na spec terraform-compute.
  value       = null
  description = "DNS público da instância EC2 (preenchido na spec terraform-compute)."
}

output "ec2_instance_id" {
  # TODO: Será preenchido na spec terraform-compute.
  value       = null
  description = "ID da instância EC2 (preenchido na spec terraform-compute)."
}
```

---

### Terraform Raiz

#### `versions.tf`

```hcl
terraform {
  required_version = "~> 1.9"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
  }
}

provider "aws" {
  region = var.aws_region

  default_tags {
    tags = {
      Project = var.project_name
    }
  }
}
```

> Este é o único arquivo `.tf` **sem** exigência de `# TODO:` — excluído explicitamente em `test_todo_comments.py` via `_EXCLUDED_FILES`.

#### `variables.tf` — variáveis raiz

| Nome | Tipo | Default | Sensitive | Sem `default` obrigatório |
|---|---|---|---|---|
| `aws_region` | `string` | `"us-east-1"` | não | — |
| `project_name` | `string` | — | não | sim |
| `ec2_instance_type` | `string` | `"t3.medium"` | não | — |
| `ssh_allowed_cidr` | `string` | — | não | sim |
| `db_name` | `string` | — | não | sim |
| `db_username` | `string` | — | **sim** | sim |
| `db_password` | `string` | — | **sim** | sim |
| `ec2_public_key` | `string` | — | **sim** | sim |
| `moodle_admin_password` | `string` | — | **sim** | sim |

A `description` de `ec2_public_key` deve conter literalmente a expressão `"formato OpenSSH"`.

#### `outputs.tf` — outputs raiz

| Nome | Valor | Sensitive | Descrição |
|---|---|---|---|
| `vpc_id` | `module.networking.vpc_id` | `false` | ID da VPC provisionada |
| `rds_endpoint` | `module.database.rds_endpoint` | `false` | Endpoint do RDS PostgreSQL (hostname sem porta) |

> O output `ec2_public_dns` **não** é declarado nesta spec — um `# TODO:` em `outputs.tf` deve registrar que ele será adicionado na spec `terraform-compute`.

#### `terraform.tfvars.example`

Lista todas as 9 variáveis com valores no formato `"<DESCRIÇÃO>"`. As 4 variáveis sensíveis (`ec2_public_key`, `db_username`, `db_password`, `moodle_admin_password`) devem ter um `# TODO:` imediatamente acima orientando o aluno a preencher antes do `terraform apply`.

---

## Data Models

### Mapeamento de variáveis entre módulos

```
terraform/variables.tf
  aws_region           → provider "aws" + module.networking + module.compute
  project_name         → module.networking + module.database + module.compute
  ec2_instance_type    → module.compute (spec futura)
  ec2_public_key       → module.compute (spec futura)
  ssh_allowed_cidr     → module.networking
  db_username          → module.database
  db_password          → module.database
  db_name              → module.database
  moodle_admin_password→ module.compute (spec futura)

module.networking.outputs
  vpc_id               → terraform/outputs.tf (via module.networking.vpc_id)
  public_subnet_id     → module.compute (spec futura)
  private_subnet_ids   → module.database
  ec2_security_group_id→ module.compute (spec futura)
  rds_security_group_id→ module.database

module.database.outputs
  rds_endpoint         → terraform/outputs.tf (via module.database.rds_endpoint)
  rds_port             → module.compute (spec futura)

module.compute.outputs
  ec2_public_dns       → terraform/outputs.tf (spec futura)
  ec2_instance_id      → (referência interna, spec futura)
```

### Convenção de nomenclatura de recursos AWS

Todos os recursos seguem o padrão `"${var.project_name}-<sufixo>"`. Exemplos:

| Recurso | Name tag / identifier |
|---|---|
| `aws_vpc.main` | `"${var.project_name}-vpc"` |
| `aws_subnet.public` | `"${var.project_name}-subnet-public"` |
| `aws_subnet.private_a` | `"${var.project_name}-subnet-private-a"` |
| `aws_subnet.private_b` | `"${var.project_name}-subnet-private-b"` |
| `aws_security_group.ec2` | `"${var.project_name}-ec2-sg"` |
| `aws_security_group.rds` | `"${var.project_name}-rds-sg"` |
| `aws_db_instance.moodle` | identifier `"${var.project_name}-db"` |

---

## Correctness Properties

### Property 1: TODO em todos os arquivos .tf não excluídos

Todo arquivo `.tf` em `terraform/` e `terraform/modules/` (exceto `terraform/versions.tf`) deve conter ao menos uma linha começando por `# TODO:`. Verificado por `pytest tests/test_todo_comments.py`.

**Validates: Requirements 3.4, 7.7, 9.9, 10.2, 12.2**

### Property 2: Ausência de recursos IAM proibidos

Nenhum arquivo `.tf` do projeto pode declarar recursos dos tipos `aws_iam_role`, `aws_iam_user`, `aws_iam_instance_profile`, `aws_iam_role_policy`, `aws_route53_*`, `aws_acm_*` ou `aws_cloudfront_*`. Verificado por grep e `terraform validate`.

**Validates: Requirements 11.1**

### Property 3: SG_RDS sem cidr_blocks na porta 5432

A regra de ingress TCP na porta 5432 do SG_RDS deve referenciar o SG_EC2 via `security_groups = [aws_security_group.ec2.id]` no bloco `ingress` do recurso `aws_security_group` e não pode conter `cidr_blocks`. Verificado por inspeção de `terraform/modules/networking/main.tf`.

**Validates: Requirements 8.4, 8.5**

### Property 4: Estrutura de módulos completa

Cada módulo em `terraform/modules/{networking,database,compute}` deve conter exatamente os arquivos `main.tf`, `variables.tf` e `outputs.tf`. Verificado por `pytest tests/test_terraform_module_structure.py`.

**Validates: Requirements 10.1, 12.1**

### Property 5: Validação Terraform bem-sucedida

`terraform validate` deve retornar código de saída 0 após `terraform init`. Verificado por `terraform validate` no diretório `terraform/`.

**Validates: Requirements 3.5, 4.5, 10.5**

### Property 6: Padrões do .gitignore presentes e lock file não excluído

O `.gitignore` deve conter as entradas `.terraform/`, `*.tfstate`, `*.tfstate.*`, `tfplan`, `*.tfplan`, `crash.log` e **não** deve conter `.terraform.lock.hcl`. Verificado por `pytest tests/test_gitignore_patterns.py`.

**Validates: Requirements 1.1, 1.2, 1.3, 1.4, 1.5, 12.3**

## Error Handling

### Erros de validação antecipáveis

| Situação | Comportamento esperado | Mecanismo |
|---|---|---|
| `ssh_allowed_cidr` inválido (não-CIDR) | `terraform validate` falha com mensagem de validação | bloco `validation {}` em `variables.tf` do módulo `networking` |
| Variável sensível sem `default` não fornecida | `terraform apply` aborta com `No value for required variable` | ausência de `default` nas variáveis sensíveis |
| Recurso IAM proibido declarado | `terraform apply` falha com `AccessDenied` | restrição do AWS Learn Lab — evitada por design (nenhum recurso IAM é declarado) |
| `cidr_blocks` usado no SG_RDS porta 5432 | Compilação correta, mas viola requisito de segurança | validação via `pytest tests/` (teste a ser escrito na spec) |
| `terraform.tfvars.example` copiado sem alterar placeholders | `terraform apply` falha em variáveis sem `default` | comportamento nativo do Terraform |

### Erros de runtime

| Situação | Diagnóstico recomendado |
|---|---|
| `InvalidClientTokenId` | Credenciais temporárias expiradas — atualizar `~/.aws/credentials` com nova sessão |
| `AccessDenied creating ...` | Verificar se algum recurso IAM foi declarado por engano |
| `terraform validate` falha no módulo `compute` | Verificar se `variables.tf` do stub declara `project_name` e `aws_region` |
| `terraform fmt -check` falha | Executar `terraform fmt -recursive` antes de commitar |

---

## Testing Strategy

Esta feature é **Infraestrutura como Código** (IaC). Property-based testing para lógica pura não se aplica aqui — o código é declarativo, sem funções com domínios de entrada variáveis. Os testes adequados são de estrutura de arquivos, conformidade de formato e validação do provider.

### Testes de propriedade existentes no repositório

Os seguintes testes PBT já existem e continuarão válidos após a entrega desta spec:

| Arquivo de teste | O que valida | Requisitos cobertos |
|---|---|---|
| `test_terraform_module_structure.py` | Para qualquer módulo em `{networking, compute, database}`, os três arquivos obrigatórios existem | Req. 10.1, 12.1 |
| `test_todo_comments.py` | Para qualquer arquivo `.tf`, `.yml`, `.sh`, `.env.example` em `docker/` e `terraform/` (exceto `versions.tf`), contém ao menos um `# TODO:` | Req. 3.4, 7.7, 9.9, 10.2, 12.2 |
| `test_gitignore_patterns.py` | Para qualquer padrão sensível (`*.tfvars`, `terraform.tfstate`, etc.), o `.gitignore` o cobre; para nomes de arquivo gerados, `git check-ignore` retorna código 0 | Req. 1.1–1.8, 12.3 |

### Testes de fumaça (determinísticos)

| Verificação | Comando | Critérios cobertos |
|---|---|---|
| Formatação HCL | `terraform fmt -check -recursive` no diretório `terraform/` | Req. 12.4 |
| Validação de sintaxe e referências | `terraform validate` no diretório `terraform/` (após `terraform init -backend=false`) | Req. 3.5, 4.5, 10.5 |
| Ausência de recursos IAM proibidos | `grep -r "aws_iam_role\|aws_iam_user\|aws_iam_instance_profile" terraform/` deve retornar vazio | Req. 11.1 |

### Por que PBT não se aplica aqui

Terraform é configuração declarativa. Não há funções puras com domínio de entrada amplo para explorar com geradores. As propriedades universais relevantes (estrutura de módulos, presença de TODOs, cobertura do `.gitignore`) são verificadas por estrutura de arquivo — domínio finito e enumerável, coberto pelos testes `sampled_from` já existentes.

Testes de integração real (criar recursos na AWS) são inviáveis em CI por custo e por exigirem credenciais STS de sessão — ficam fora do escopo desta spec.

### Cobertura completa de requisitos

| Requisito | Testes | Verificação manual |
|---|---|---|
| Req. 1 — `.gitignore` | `test_gitignore_patterns.py` | `git check-ignore -v terraform.tfstate` |
| Req. 2 — `versions.tf` | `test_todo_comments.py` (exclusão), `terraform validate` | leitura direta |
| Req. 3 — `main.tf` | `terraform validate` | leitura direta |
| Req. 4 — `variables.tf` | `terraform validate` | leitura direta |
| Req. 5 — `outputs.tf` | `terraform validate` | leitura direta |
| Req. 6 — `.tfvars.example` | `test_gitignore_patterns.py` (padrão `*.tfvars`) | leitura direta |
| Req. 7 — VPC e subnets | `terraform validate` | `terraform plan` (requer credenciais) |
| Req. 8 — SGs | `terraform validate` | inspeção de `main.tf` do módulo `networking` |
| Req. 9 — RDS | `terraform validate` | inspeção de `main.tf` do módulo `database` |
| Req. 10 — stub `compute` | `test_terraform_module_structure.py` | `terraform validate` |
| Req. 11 — restrições Lab | grep por recursos IAM proibidos | `terraform plan` (requer credenciais) |
| Req. 12 — conformidade geral | `test_todo_comments.py`, `test_terraform_module_structure.py`, `pytest tests/` | `terraform fmt -check` |
