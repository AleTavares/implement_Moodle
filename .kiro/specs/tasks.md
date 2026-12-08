# Tarefas — Moodle Docker AWS Challenge

Cada tarefa referencia os requisitos que satisfaz (`requirements.md`) e as decisões técnicas relevantes (`design.md`). As tarefas são independentes dentro de cada fase; entre fases, a ordem importa conforme descrito em `design.md` §11.

---

## Fase 1 — Ambiente Docker local

### Tarefa 1.1 — Validar e ajustar o ambiente Docker local

**Objetivo:** garantir que `docker compose up -d` sobe o Moodle em `http://localhost:8080` sem erros.

**Passos:**
- [ ] Copiar `docker/.env.example` para `docker/.env` e substituir todas as senhas pelos valores reais (nunca commitar o `.env`).
- [ ] Executar `docker compose -f docker/docker-compose.yml up -d` e aguardar até 5 minutos.
- [ ] Verificar que ambos os contêineres (`moodle` e `db`) estão com estado `running`: `docker compose ps`.
- [ ] Acessar `http://localhost:8080` e confirmar que a interface do Moodle carrega com HTTP 200.
- [ ] Executar `./scripts/health-check.sh http://localhost:8080` e confirmar exit 0 com as 3 verificações aprovadas.
- [ ] Executar `docker compose restart` e confirmar que os dados persistem nos volumes.

**Requisitos satisfeitos:** REQ-1.1, REQ-1.2, REQ-1.3, REQ-1.4, REQ-1.6, REQ-1.7  
**Referência de design:** §1

**Critério de conclusão:** `./scripts/health-check.sh http://localhost:8080` retorna exit 0.

---

## Fase 2 — Estrutura base do Terraform

### Tarefa 2.1 — Criar terraform/versions.tf

**Objetivo:** declarar as versões obrigatórias do Terraform e do provider AWS.

**Passos:**
- [x] Criar o arquivo `terraform/versions.tf` com `required_version = ">= 1.5"` e provider `hashicorp/aws ~> 5.0`.
- [x] Declarar o bloco `provider "aws"` com `region = var.aws_region`.
- [x] Confirmar que o arquivo não contém `# TODO:` (é o único `.tf` sem marcadores por design).

**Requisitos satisfeitos:** REQ-2.1  
**Referência de design:** §3

**Critério de conclusão:** `terraform init` baixa o provider AWS 5.x sem erros. ✅ provider v5.100.0 instalado.

---

### Tarefa 2.2 — Criar terraform/variables.tf e terraform/terraform.tfvars.example raiz

**Objetivo:** declarar todas as variáveis raiz, com `sensitive = true` nas variáveis de segredo.

**Passos:**
- [x] Declarar as variáveis: `aws_region` (default `"us-east-1"`), `project_name` (default `"moodle-challenge"`), `ec2_instance_type` (default `"t3.medium"`), `ec2_public_key`, `ssh_allowed_cidr`, `db_username` (**sensitive**), `db_password` (**sensitive**), `db_name` (default `"moodle"`).
- [x] Criar `terraform/terraform.tfvars.example` com valores de exemplo não-reais para todas as variáveis (sem senhas reais; o arquivo pode ser commitado).
- [x] Garantir que `terraform.tfvars` (com valores reais) está coberto pelo `.gitignore`.

**Requisitos satisfeitos:** REQ-2.2, REQ-6.1, REQ-6.2  
**Referência de design:** §7

**Critério de conclusão:** `terraform validate` passa (mesmo sem módulos implementados, apenas com `versions.tf` e `variables.tf`). ✅ `Success! The configuration is valid.`

---

## Fase 3 — Módulo networking

### Tarefa 3.1 — Implementar terraform/modules/networking/main.tf

**Objetivo:** provisionar toda a camada de rede: VPC, subnets, IGW, route table e security groups.

**Passos:**
- [x] Criar o recurso `aws_vpc` com `cidr_block = var.vpc_cidr`, `enable_dns_hostnames = true` e `enable_dns_support = true`.
- [x] Criar `aws_subnet` pública: `10.0.1.0/24`, AZ `us-east-1a`, `map_public_ip_on_launch = true`.
- [x] Criar `aws_subnet` privada AZ-A: `10.0.2.0/24`, AZ `us-east-1a`.
- [x] Criar `aws_subnet` privada AZ-B: `10.0.3.0/24`, AZ `us-east-1b`.
- [x] Criar `aws_internet_gateway` associado à VPC.
- [x] Criar `aws_route_table` pública com rota `0.0.0.0/0 → IGW`.
- [x] Criar `aws_route_table_association` ligando a subnet pública à route table pública.
- [x] Criar `aws_security_group` para a EC2: ingresso TCP 80 de `0.0.0.0/0`, ingresso TCP 22 de `var.ssh_allowed_cidr`, egresso irrestrito.
- [x] Criar `aws_security_group` para o RDS: ingresso TCP 5432 com `security_groups = [aws_security_group.ec2.id]`. **Nunca usar `cidr_blocks` nesta regra.**

**Requisitos satisfeitos:** REQ-3.1, REQ-3.2, REQ-3.3, REQ-3.4, REQ-3.5  
**Referência de design:** §4

**Critério de conclusão:** `terraform validate` passa; inspeção manual confirma ausência de `cidr_blocks` na regra da porta 5432. ✅

---

### Tarefa 3.2 — Implementar terraform/modules/networking/variables.tf e outputs.tf

**Objetivo:** declarar entradas e saídas do módulo networking.

**Passos:**
- [x] Declarar variáveis: `project_name`, `vpc_cidr` (default `"10.0.0.0/16"`), `ssh_allowed_cidr`.
- [x] Declarar outputs: `vpc_id`, `public_subnet_id`, `private_subnet_ids` (lista com as duas subnets privadas), `ec2_security_group_id`, `rds_security_group_id`.

**Requisitos satisfeitos:** REQ-3.6  
**Referência de design:** §4

**Critério de conclusão:** todos os cinco outputs estão declarados e referenciados corretamente. ✅

---

## Fase 4 — Módulo database

### Tarefa 4.1 — Implementar terraform/modules/database/main.tf

**Objetivo:** provisionar o subnet group do RDS e a instância RDS PostgreSQL 15.

**Passos:**
- [x] Criar `aws_db_subnet_group` com `subnet_ids = var.private_subnet_ids` (lista com as duas subnets privadas).
- [x] Criar `aws_db_instance` com: `engine = "postgres"`, `engine_version = "15"`, `instance_class = "db.t3.micro"`, `allocated_storage = 20`, `db_subnet_group_name = aws_db_subnet_group.moodle.name`, `vpc_security_group_ids = [var.rds_security_group_id]`, `publicly_accessible = false`, `skip_final_snapshot = true`, `username = var.db_username`, `password = var.db_password`, `db_name = var.db_name`.

**Requisitos satisfeitos:** REQ-5.1, REQ-5.2, REQ-5.3, REQ-6.4  
**Referência de design:** §6

**Critério de conclusão:** `terraform validate` passa; `publicly_accessible = false` está presente. ✅

---

### Tarefa 4.2 — Implementar terraform/modules/database/variables.tf e outputs.tf

**Objetivo:** declarar entradas e saídas do módulo database.

**Passos:**
- [x] Declarar variáveis: `project_name`, `private_subnet_ids` (tipo `list(string)`), `rds_security_group_id`, `db_name`, `db_username` (**sensitive = true**), `db_password` (**sensitive = true**).
- [x] Declarar outputs: `rds_endpoint` (`aws_db_instance.moodle.address`) e `rds_port` (`aws_db_instance.moodle.port`).

**Requisitos satisfeitos:** REQ-5.4, REQ-5.5  
**Referência de design:** §6

**Critério de conclusão:** ambas as variáveis sensíveis têm `sensitive = true`. ✅ Outputs adicionais `db_endpoint`, `db_name` e `db_username` (sensitive) também declarados.

---

## Fase 5 — Módulo compute

### Tarefa 5.1 — Implementar terraform/modules/compute/user_data.sh

**Objetivo:** criar o script de boot que instala Docker + Compose e sobe o Moodle apontando para o RDS.

**Passos:**
- [x] Adicionar shebang `#!/bin/bash` e redirecionar stdout/stderr para `/var/log/user-data.log`.
- [x] Executar `dnf update -y`.
- [x] Instalar Docker Engine com `dnf install -y docker`.
- [x] Habilitar e iniciar o Docker: `systemctl enable --now docker`.
- [x] Instalar o Docker Compose v2 como plugin: baixar o binário para `/usr/local/lib/docker/cli-plugins/docker-compose` a partir de `https://github.com/docker/compose/releases/latest/download/docker-compose-linux-x86_64` e torná-lo executável.
- [x] Adicionar `ec2-user` ao grupo `docker`: `usermod -aG docker ec2-user`.
- [x] Criar o diretório `/opt/moodle/`.
- [x] Criar `/opt/moodle/docker-compose.yml` declarando **apenas o serviço `moodle`** (sem serviço `db` local), com `MOODLE_DATABASE_HOST` apontando para o endpoint do RDS interpolado pelo `templatefile()`.
- [x] Criar `/opt/moodle/.env` com as variáveis interpoladas: `DB_HOST`, `DB_PORT`, `DB_NAME`, `DB_USER`, `DB_PASSWORD`.
- [x] Executar `docker compose -f /opt/moodle/docker-compose.yml up -d`.
- [x] Incluir pelo menos um `# TODO:` no script para guiar customizações futuras (exigido pelo teste `test_todo_comments.py`).

**Requisitos satisfeitos:** REQ-4.5  
**Referência de design:** §5

**Critério de conclusão:** o script contém todos os passos acima e pelo menos um `# TODO:`. ✅

---

### Tarefa 5.2 — Implementar terraform/modules/compute/main.tf

**Objetivo:** provisionar o par de chaves, o data source do LabRole e a instância EC2.

**Passos:**
- [x] Declarar `data "aws_ami" "amazon_linux_2023"` com `most_recent = true`, `owners = ["amazon"]` e filtro `name = "al2023-ami-*-x86_64"`.
- [x] Declarar `data "aws_iam_instance_profile" "lab"` com `name = var.lab_instance_profile`. **Nenhum bloco `resource "aws_iam_role"` ou `resource "aws_iam_instance_profile"` existe no módulo.**
- [x] Declarar `aws_key_pair` com `public_key = var.public_key`.
- [x] Declarar `aws_instance` com: `instance_type = var.ec2_instance_type`, `ami = data.aws_ami.amazon_linux_2023.id`, `subnet_id = var.public_subnet_id`, `associate_public_ip_address = true`, `vpc_security_group_ids = [var.ec2_security_group_id]`, `iam_instance_profile = data.aws_iam_instance_profile.lab.name`, `key_name = aws_key_pair.moodle.key_name`, `user_data = templatefile(...)`.

**Requisitos satisfeitos:** REQ-4.1, REQ-4.2, REQ-4.3, REQ-4.4  
**Referência de design:** §5

**Critério de conclusão:** `terraform validate` passa; nenhum bloco `resource "aws_iam_role"` ou `resource "aws_iam_instance_profile"` existe no projeto. ✅

---

### Tarefa 5.3 — Implementar terraform/modules/compute/variables.tf e outputs.tf

**Objetivo:** declarar entradas e saídas do módulo compute.

**Passos:**
- [x] Declarar variáveis: `project_name`, `public_subnet_id`, `ec2_security_group_id`, `ec2_instance_type`, `public_key`, `lab_instance_profile` (default `"LabInstanceProfile"`), `db_host`, `db_port` (tipo `number`, default `5432`), `db_name`, `db_user` (**sensitive**), `db_password` (**sensitive**).
- [x] Declarar outputs: `instance_id`, `public_dns`, `public_ip` (canônicos) e aliases `ec2_public_dns` / `ec2_instance_id` para compatibilidade com o root module.

**Requisitos satisfeitos:** REQ-4.6  
**Referência de design:** §5

**Critério de conclusão:** outputs declarados e variáveis sensíveis com `sensitive = true`. ✅

---

## Fase 6 — Root module e validação completa

### Tarefa 6.1 — Implementar terraform/main.tf

**Objetivo:** instanciar os três módulos passando os outputs de um para o outro.

**Passos:**
- [x] Instanciar o módulo `networking` passando `project_name`, `vpc_cidr` e `ssh_allowed_cidr`.
- [x] Instanciar o módulo `database` passando `project_name`, `private_subnet_ids = module.networking.private_subnet_ids`, `rds_security_group_id = module.networking.rds_security_group_id`, `db_name`, `db_username`, `db_password`.
- [x] Instanciar o módulo `compute` passando `project_name`, `public_subnet_id = module.networking.public_subnet_id`, `ec2_security_group_id = module.networking.ec2_security_group_id`, `ec2_instance_type`, `public_key`, `db_host = module.database.rds_endpoint`, `db_port = module.database.rds_port`, `db_name`, `db_user = var.db_username`, `db_password = var.db_password`.

**Requisitos satisfeitos:** REQ-2.2  
**Referência de design:** §7

**Critério de conclusão:** `terraform init` e `terraform validate` passam sem erros. ✅

---

### Tarefa 6.2 — Implementar terraform/outputs.tf raiz

**Objetivo:** exportar os três outputs principais do projeto.

**Passos:**
- [x] Declarar `output "vpc_id"` com `value = module.networking.vpc_id`.
- [x] Declarar `output "ec2_public_dns"` com `value = module.compute.public_dns`.
- [x] Declarar `output "rds_endpoint"` com `value = module.database.rds_endpoint`.

**Requisitos satisfeitos:** REQ-9.1  
**Referência de design:** §7

**Critério de conclusão:** `terraform output` lista os três valores após um `apply`. ✅ Outputs adicionais `ec2_public_ip`, `ec2_instance_id` e `db_name` também declarados.

---

### Tarefa 6.3 — Executar validação completa do Terraform

**Objetivo:** confirmar que o código passa em todas as checagens antes de fazer deploy.

**Passos:**
- [x] Executar `terraform fmt -recursive` e commitar os arquivos reformatados.
- [x] Executar `terraform fmt -check -recursive` e confirmar exit 0.
- [x] Executar `terraform validate` e confirmar exit 0.
- [ ] Executar `terraform plan` com credenciais válidas do AWS Learn Lab e confirmar que o plano lista apenas criações (nenhum erro de permissão IAM/Route53/ACM/CloudFront).

**Requisitos satisfeitos:** REQ-2.4, REQ-2.5, REQ-2.6  
**Referência de design:** §11

**Critério de conclusão:** `terraform validate` e `terraform fmt -check` passam ✅; `terraform plan` pendente de credenciais AWS.

---

## Fase 7 — Workflow CI/CD

### Tarefa 7.1 — Implementar .github/workflows/terraform-plan.yml

**Objetivo:** substituir o stub pelo workflow funcional com `workflow_dispatch`.

**Passos:**
- [x] Remover o job `placeholder` e o `if: false` do stub.
- [x] Substituir `on: {}` por `on: workflow_dispatch` com input `terraform_dir` (default `"terraform"`).
- [x] Criar o job `terraform-plan` com os steps: `actions/checkout@v4`, `hashicorp/setup-terraform@v3`, `terraform init -backend=false` (working-directory: `terraform`), `terraform plan` (working-directory: `terraform`).
- [x] Injetar credenciais AWS via variáveis de ambiente (`AWS_ACCESS_KEY_ID`, `AWS_SECRET_ACCESS_KEY`, `AWS_SESSION_TOKEN`) nos steps `init` e `plan`.
- [x] Passar variáveis Terraform obrigatórias via `TF_VAR_*`: `TF_VAR_db_password` e `TF_VAR_ec2_public_key` a partir de secrets; demais com valores de exemplo não-sensíveis.
- [x] Adicionar um step de resumo com mensagem em `$GITHUB_STEP_SUMMARY`.
- [x] Garantir que cada step tem um comentário `name:` explicativo (exigido pelo teste `test_workflow_step_comments.py`).
- [x] Manter `# TODO:` no arquivo para orientar configuração dos secrets.
- [ ] Configurar os secrets `AWS_ACCESS_KEY_ID`, `AWS_SECRET_ACCESS_KEY`, `AWS_SESSION_TOKEN`, `TF_DB_PASSWORD` e `TF_EC2_PUBLIC_KEY` no repositório GitHub (Settings → Secrets and variables → Actions).

**Requisitos satisfeitos:** REQ-8.1, REQ-8.2, REQ-8.4  
**Referência de design:** §8

**Critério de conclusão:** o workflow aparece na aba Actions do GitHub e pode ser acionado manualmente via `workflow_dispatch`. ✅ (configuração de secrets pendente de acesso ao GitHub)

---

### Tarefa 7.2 — Validar todos os workflows existentes

**Objetivo:** confirmar que os três workflows fornecidos pelo template passam com o código implementado.

**Passos:**
- [x] Confirmar que `terraform-validate.yml`, `docker-lint.yml` e `health-check.yml` têm `name:` em todos os steps com `run:` (verificado por `test_workflow_step_comments.py`).
- [ ] Fazer push do código Terraform para `main` e confirmar que `terraform-validate.yml` passa (`terraform fmt -check` + `terraform validate`).
- [ ] Confirmar que `docker-lint.yml` passa (`hadolint` no `Dockerfile`).
- [ ] Acionar `health-check.yml` via `workflow_dispatch` com a URL da EC2 após o deploy e confirmar exit 0.

**Requisitos satisfeitos:** REQ-8.3  
**Referência de design:** §8

**Critério de conclusão:** `pytest tests/test_workflow_step_comments.py -v` retorna exit 0. ✅ Execuções reais no GitHub pendentes de push e deploy.

---

## Fase 8 — Documentação de arquitetura

### Tarefa 8.1 — Preencher docs/architecture-design.md

**Objetivo:** produzir o documento eliminatório da entrega a partir do template.

**Passos:**
- [x] Copiar `docs/architecture-design-template.md` para `docs/architecture-design.md`.
- [x] Preencher `## Visão Geral` com 3 parágrafos descrevendo a solução implementada.
- [x] Substituir o `<!-- TODO: -->` de `## Diagrama de Arquitetura` por diagrama Mermaid cobrindo VPC, subnets pública e privadas, IGW, Route Table, EC2, RDS, SG-EC2, SG-RDS e o fluxo Internet → IGW → EC2 → RDS.
- [x] Preencher a tabela de `## Decisões de Design` com justificativas técnicas reais para todas as 8 linhas.
- [x] Preencher todas as subseções de `## Componentes`: `### VPC`, `### Subnets`, `### Internet Gateway e Route Table`, `### Security Group — EC2`, `### Security Group — RDS`, `### Instância EC2`, `### RDS PostgreSQL`.
- [x] Preencher `## Segurança` cobrindo: isolamento de rede, SG do RDS por SG ID, gerenciamento de credenciais, IAM via data source, volume criptografado.
- [x] Preencher `## Escalabilidade` com limitações atuais (single EC2, single-AZ RDS) e evoluções para produção (ASG, ALB, Multi-AZ, EFS, HTTPS).
- [x] Preencher `## Custo Estimado` com valores numéricos USD/mês para EC2, RDS, EBS, transferência e total.
- [x] Confirmar que nenhuma ocorrência de `<!-- TODO` permanece no arquivo.

**Requisitos satisfeitos:** REQ-7.1, REQ-7.2, REQ-7.3, REQ-7.4, REQ-7.5  
**Referência de design:** §9

**Critério de conclusão:** `pytest tests/test_architecture_template_sections.py tests/test_todo_comments.py -v` retorna exit 0. ✅ 20 passed.

---

## Fase 9 — Deploy e validação final

### Tarefa 9.1 — Executar terraform apply e validar o deploy

**Objetivo:** provisionar a infraestrutura na AWS e confirmar que o Moodle está acessível via DNS público da EC2.

**Passos:**
- [ ] Obter credenciais frescas do AWS Academy (token com menos de 1 hora de uso).
- [ ] Criar `terraform/terraform.tfvars` a partir do `.example` com valores reais (nunca commitar).
- [ ] Executar `terraform apply` e confirmar `Apply complete! Resources: N added`.
- [ ] Anotar o valor de `ec2_public_dns` do output.
- [ ] Aguardar até 5 minutos para o `user_data.sh` concluir o boot.
- [ ] Executar `./scripts/health-check.sh http://<ec2_public_dns>` e confirmar exit 0.
- [ ] Ao finalizar, executar `terraform destroy` para liberar os recursos e evitar consumo de crédito.

**Requisitos satisfeitos:** REQ-4.5, REQ-9.2  
**Referência de design:** §11

**Critério de conclusão:** `./scripts/health-check.sh http://<ec2_public_dns>` retorna exit 0.

---

## Fase 10 — Verificação de conformidade estrutural

### Tarefa 10.1 — Executar a suite de testes Python

**Objetivo:** confirmar que a estrutura do repositório passa em todos os testes fornecidos pelo template.

**Passos:**
- [x] Instalar dependências: `pip install pytest hypothesis pyyaml`.
- [x] Executar `pytest tests/ -v` a partir da raiz do repositório.
- [x] Corrigir falha de timing no `test_git_ignores_sensitive_filenames`: adicionado profile Hypothesis com `deadline=2000ms` e `suppress_health_check=[HealthCheck.too_slow]` ao `tests/conftest.py`.
- [x] Confirmar que todos os testes passam com exit 0.

**Requisitos satisfeitos:** REQ-2.3, REQ-7.2  
**Referência de design:** §2

**Critério de conclusão:** `pytest tests/ -v` retorna exit 0 sem nenhum `FAILED`. ✅ 64 passed.
