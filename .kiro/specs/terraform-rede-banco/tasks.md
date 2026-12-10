# Implementation Plan: terraform-rede-banco

## Overview

Implementação incremental dos arquivos Terraform que cobrem a camada de rede (`networking`), banco de dados (`database`) e stub do módulo `compute`, além dos arquivos raiz do projeto Terraform e atualização do `.gitignore`. A ordem respeita as dependências entre módulos: `networking` é criado antes de `database` (que consome seus outputs), e `main.tf` só é escrito após todos os módulos existirem.

A entrega é considerada completa quando `terraform fmt -check -recursive`, `terraform validate` e `pytest tests/` passam sem erros.

---

## Tasks

- [x] 1. Atualizar `.gitignore` com padrões Terraform
  - [x] 1.1 Adicionar os padrões Terraform ao `.gitignore`
    - Acrescentar ao bloco Terraform existente no `.gitignore` as linhas: `.terraform/`, `*.tfstate`, `*.tfstate.*`, `tfplan`, `*.tfplan`, `crash.log` e `terraform.tfvars`
    - Verificar que `.terraform.lock.hcl` **não** consta no arquivo (não deve ser ignorado)
    - Garantir que os padrões `*.tfvars` e `terraform.tfstate` já cobertos permaneçam (o arquivo atual usa `*.tfvars` e `terraform.tfstate` separados — consolidar sem remover cobertura)
    - _Requisitos: 1.1, 1.2, 1.3, 1.4, 1.5, 6.3, 12.3_

- [x] 2. Criar `terraform/versions.tf`
  - [x] 2.1 Escrever o arquivo `terraform/versions.tf`
    - Bloco `terraform {}` com `required_version = "~> 1.9"`
    - Bloco `required_providers` declarando `hashicorp/aws` com `version = "~> 5.0"`
    - Bloco `provider "aws"` com `region = var.aws_region` e `default_tags { tags = { Project = var.project_name } }` para aplicar tag `Project` a todos os recursos
    - Este é o **único** arquivo `.tf` sem exigência de `# TODO:` (excluído em `_EXCLUDED_FILES` do `test_todo_comments.py`)
    - _Requisitos: 2.1, 2.2, 2.3_

- [x] 3. Criar `terraform/variables.tf`
  - [x] 3.1 Declarar todas as variáveis raiz obrigatórias
    - Variáveis com `default`: `aws_region = "us-east-1"`, `ec2_instance_type = "t3.medium"`
    - Variáveis sem `default` (não sensíveis): `project_name`, `ssh_allowed_cidr`, `db_name` — todas com `type = string` e `description` não vazia
    - Variáveis sensíveis sem `default`: `db_username`, `db_password`, `ec2_public_key`, `moodle_admin_password` — todas com `sensitive = true`, `type = string`, `description` não vazia
    - `ec2_public_key` deve ter `description` contendo literalmente a expressão `"formato OpenSSH"`
    - Incluir ao menos um comentário `# TODO:` indicando melhoria futura
    - _Requisitos: 4.1, 4.2, 4.3, 4.4_

- [x] 4. Criar módulo `terraform/modules/networking/`
  - [x] 4.1 Criar `terraform/modules/networking/variables.tf`
    - Declarar `project_name` (string, obrigatória), `aws_region` (string, obrigatória) e `ssh_allowed_cidr` (string, obrigatória)
    - Adicionar bloco `validation` em `ssh_allowed_cidr` usando `can(cidrhost(var.ssh_allowed_cidr, 0))` com mensagem de erro adequada
    - Incluir ao menos um `# TODO:`
    - _Requisitos: 7.7, 8.7_
  - [x] 4.2 Criar `terraform/modules/networking/main.tf`
    - Recurso `aws_vpc.main`: `cidr_block = "10.0.0.0/16"`, `enable_dns_hostnames = true`, tag `Name = "${var.project_name}-vpc"`
    - Recurso `aws_subnet.public`: `cidr_block = "10.0.1.0/24"`, `availability_zone = "us-east-1a"`, `map_public_ip_on_launch = true`
    - Recurso `aws_subnet.private_a`: `cidr_block = "10.0.2.0/24"`, `availability_zone = "us-east-1a"`
    - Recurso `aws_subnet.private_b`: `cidr_block = "10.0.3.0/24"`, `availability_zone = "us-east-1b"`
    - Recurso `aws_internet_gateway.main`: `vpc_id = aws_vpc.main.id`
    - Recurso `aws_route_table.public` com rota `0.0.0.0/0 → aws_internet_gateway.main.id`
    - Recurso `aws_route_table_association.public` vinculando a route table à subnet pública
    - Recurso `aws_security_group.ec2`: ingress TCP 80 de `0.0.0.0/0`; ingress TCP 22 de `var.ssh_allowed_cidr`; egress protocolo `-1` para `0.0.0.0/0`
    - Recurso `aws_security_group.rds`: ingress TCP 5432 com `security_groups = [aws_security_group.ec2.id]` no bloco `ingress` — **sem** `cidr_blocks` nessa regra
    - Incluir ao menos um `# TODO:` (ex.: VPC Flow Logs em produção)
    - _Requisitos: 7.1, 7.2, 7.3, 7.4, 7.5, 7.6, 8.1, 8.2, 8.3, 8.4, 8.5, 11.4_
  - [x] 4.3 Criar `terraform/modules/networking/outputs.tf`
    - `vpc_id = aws_vpc.main.id`
    - `public_subnet_id = aws_subnet.public.id`
    - `private_subnet_ids = [aws_subnet.private_a.id, aws_subnet.private_b.id]`
    - `ec2_security_group_id = aws_security_group.ec2.id`
    - `rds_security_group_id = aws_security_group.rds.id`
    - Incluir ao menos um `# TODO:`
    - _Requisitos: 8.6_

- [x] 5. Criar módulo `terraform/modules/database/`
  - [x] 5.1 Criar `terraform/modules/database/variables.tf`
    - Declarar: `project_name` (string), `private_subnet_ids` (list(string)), `rds_security_group_id` (string)
    - Declarar com `sensitive = true` e sem `default`: `db_username` (string), `db_password` (string), `db_name` (string)
    - Incluir ao menos um `# TODO:`
    - _Requisitos: 9.6, 9.8, 9.9_
  - [x] 5.2 Criar `terraform/modules/database/main.tf`
    - Recurso `aws_db_subnet_group.main`: `subnet_ids = var.private_subnet_ids`
    - Recurso `aws_db_instance.moodle`: `engine = "postgres"`, `engine_version = "15"`, `instance_class = "db.t3.micro"`, `identifier = "${var.project_name}-db"`, `allocated_storage = 20`, `storage_type = "gp2"`, `publicly_accessible = false`, `multi_az = false`, `skip_final_snapshot = true`, `db_subnet_group_name = aws_db_subnet_group.main.name`, `vpc_security_group_ids = [var.rds_security_group_id]`, `username = var.db_username`, `password = var.db_password`, `db_name = var.db_name`
    - Incluir ao menos um `# TODO:` (ex.: habilitar Multi-AZ em produção)
    - _Requisitos: 9.1, 9.2, 9.3, 9.4, 9.5, 9.9_
  - [x] 5.3 Criar `terraform/modules/database/outputs.tf`
    - `rds_endpoint`: valor `aws_db_instance.moodle.address` (atributo sem porta), `description` não vazia
    - `rds_port`: valor `aws_db_instance.moodle.port`, tipo `number`, `description` não vazia
    - Incluir ao menos um `# TODO:`
    - _Requisitos: 9.7, 9.9_

- [x] 6. Criar módulo `terraform/modules/compute/` (stub)
  - [x] 6.1 Criar `terraform/modules/compute/variables.tf`
    - Declarar `project_name` (string, obrigatória) e `aws_region` (string, obrigatória) com `description` não vazia
    - Incluir ao menos um `# TODO:` indicando que a implementação completa é da spec `terraform-compute`
    - _Requisitos: 10.2, 10.3_
  - [x] 6.2 Criar `terraform/modules/compute/main.tf`
    - Conteúdo mínimo: apenas um comentário `# TODO:` indicando implementação futura na spec `terraform-compute`
    - _Requisitos: 10.1, 10.2_
  - [x] 6.3 Criar `terraform/modules/compute/outputs.tf`
    - Output `ec2_public_dns`: `value = null`, `description` não vazia; incluir `# TODO:` indicando preenchimento na spec `terraform-compute`
    - Output `ec2_instance_id`: `value = null`, `description` não vazia; incluir `# TODO:`
    - _Requisitos: 10.2, 10.4_

- [x] 7. Criar `terraform/main.tf`
  - [x] 7.1 Escrever o arquivo `terraform/main.tf` instanciando os três módulos
    - Bloco `module "networking"`: `source = "./modules/networking"`, passando `project_name`, `aws_region`, `ssh_allowed_cidr`
    - Bloco `module "database"`: `source = "./modules/database"`, passando `project_name`, `db_username`, `db_password`, `db_name`, `private_subnet_ids = module.networking.private_subnet_ids`, `rds_security_group_id = module.networking.rds_security_group_id`
    - Bloco `module "compute"`: `source = "./modules/compute"`, passando ao menos `project_name` e `aws_region`
    - Incluir ao menos um `# TODO:` (ex.: configurar backend remoto S3 em produção)
    - _Requisitos: 3.1, 3.2, 3.3, 3.4, 11.3_

- [x] 8. Criar `terraform/outputs.tf`
  - [x] 8.1 Escrever o arquivo `terraform/outputs.tf` com os dois outputs raiz
    - Output `vpc_id`: `value = module.networking.vpc_id`, `description` não vazia, `sensitive = false`
    - Output `rds_endpoint`: `value = module.database.rds_endpoint`, `description` não vazia, `sensitive = false`
    - Incluir `# TODO:` explicitando que `ec2_public_dns` (referenciando `module.compute.ec2_public_dns`) será adicionado na spec `terraform-compute`
    - _Requisitos: 5.1, 5.2, 5.3, 5.4_

- [x] 9. Criar `terraform/terraform.tfvars.example`
  - [x] 9.1 Escrever o arquivo com placeholders para todas as variáveis
    - Listar as 9 variáveis: `aws_region`, `project_name`, `ec2_instance_type`, `ec2_public_key`, `ssh_allowed_cidr`, `db_username`, `db_password`, `db_name`, `moodle_admin_password`
    - Valores no formato `"<DESCRIÇÃO>"` sem nenhum valor real
    - Incluir `# TODO:` imediatamente acima de cada variável sensível (`ec2_public_key`, `db_username`, `db_password`, `moodle_admin_password`) orientando o aluno a preencher antes do `terraform apply`
    - _Requisitos: 6.1, 6.2_

- [x] 10. Verificação final
  > Concluída com Claude Code após o fim dos créditos do Kiro, que deixou esta tarefa incompleta. Resultados no WSL: `fmt -check` exit 0; `validate` "Success! The configuration is valid."; `pytest tests/` 97 passed. Ajuste extra aprovado pelo usuário: segunda `validation` em `ssh_allowed_cidr` (networking) recusando `0.0.0.0/0` (testado: `0.0.0.0/0` → erro; `203.0.113.10/32` → aceito).
  - [x] 10.1 Executar `terraform fmt -check -recursive` no diretório `terraform/`
    - Corrigir qualquer arquivo com formatação incorreta usando `terraform fmt -recursive`
    - O comando deve retornar código de saída 0 sem listar arquivos
    - _Requisitos: 12.4_
  - [x] 10.2 Executar `terraform init -backend=false` e depois `terraform validate`
    - `terraform init -backend=false` no diretório `terraform/` para baixar o provider sem configurar backend
    - `terraform validate` deve retornar código de saída 0 e exibir "Success! The configuration is valid."
    - _Requisitos: 3.5, 4.5, 10.5, 11.1_
  - [x] 10.3 Executar `pytest tests/` e garantir que todos os testes passam
    - Cobrir `test_gitignore_patterns.py` (padrões `.terraform/`, `*.tfstate`, etc.)
    - Cobrir `test_terraform_module_structure.py` (três arquivos por módulo)
    - Cobrir `test_todo_comments.py` (todo `.tf` exceto `versions.tf` tem `# TODO:`)
    - _Requisitos: 1.1–1.5, 10.1, 11.1, 12.1, 12.2, 12.3_

---

## Notes

- Tarefas marcadas com `*` são opcionais e podem ser puladas para um MVP mais rápido. Nesta spec não há sub-tarefas opcionais: o design explicita que PBT não se aplica a IaC declarativa e os testes PBT relevantes já existem no repositório.
- A ordem 4 → 5 → 6 → 7 → 8 é obrigatória: `main.tf` referencia os outputs dos módulos, que precisam existir antes do `terraform validate`.
- `terraform init -backend=false` é o comando correto para CI sem credenciais AWS; não use `terraform init` simples (tentaria configurar backend remoto se existente).
- O arquivo `terraform.tfvars` **nunca** é criado nesta spec — apenas o `.example` é versionado.
- Todos os arquivos `.tf` (exceto `versions.tf`) precisam de ao menos um `# TODO:` para passar em `test_todo_comments.py`.

---

## Task Dependency Graph

```json
{
  "waves": [
    { "id": 0, "tasks": ["1.1", "2.1", "3.1"] },
    { "id": 1, "tasks": ["4.1", "4.2", "4.3"] },
    { "id": 2, "tasks": ["5.1", "5.2", "5.3", "6.1", "6.2", "6.3"] },
    { "id": 3, "tasks": ["7.1", "8.1", "9.1"] },
    { "id": 4, "tasks": ["10.1", "10.2"] },
    { "id": 5, "tasks": ["10.3"] }
  ]
}
```
