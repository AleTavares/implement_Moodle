# Requirements Document

## Introduction

Entrega do "Moodle Docker AWS Challenge" (UniFAAT, DevOps) no AWS Learner Lab: Docker local, Terraform (networking/database/compute), `user_data.sh`, CI/CD e documento de arquitetura. A nota segue a rubrica (100 pts; `docs/architecture-design.md` é eliminatório). Todo o código já foi validado e está em `.kiro/specs/moodle-aws/files/`; ver o design.md.

## Glossary

- **Repo**: este repositório (fork do template).
- **Lab**: AWS Learner Lab (credenciais temporárias de ~4 h; sem IAM/Route 53/ACM/CloudFront).
- **Files**: `.kiro/specs/moodle-aws/files/`, a fonte validada de todos os arquivos de código.

## Requirements

### Requirement 1: Docker local (Categoria 1 — 20 pts)

**User Story:** Como avaliador, quero subir o Moodle com `docker compose up -d`, para validar o ambiente local.

#### Acceptance Criteria

1. WHEN `cp .env.example .env && docker compose up -d` rodar em `docker/` THEN todos os contêineres SHALL ficar `running` e `http://localhost:8080` SHALL passar no `scripts/health-check.sh`.
2. THE Repo SHALL NOT alterar `docker/docker-compose.yml`.
3. WHEN `docker run --rm -i hadolint/hadolint < docker/Dockerfile` rodar THEN SHALL sair com 0 (via pragma `# hadolint global ignore=`; nunca via `.hadolint.yaml`).
4. THE Dockerfile SHALL instalar as extensões PHP `pgsql` e `pdo_pgsql`.

### Requirement 2: Terraform raiz

**User Story:** Como avaliador, quero rodar `terraform init/validate/plan` em `terraform/`, para avaliar a IaC.

#### Acceptance Criteria

1. THE Repo SHALL ter `terraform/versions.tf` com `required_version >= 1.5`, provider `hashicorp/aws ~> 5.0` e `region = var.aws_region`.
2. THE Repo SHALL ter `terraform/{main,variables,outputs}.tf` instanciando os módulos `networking`, `database` e `compute`.
3. THE Repo SHALL exportar os outputs `ec2_public_dns`, `ec2_public_ip`, `moodle_url`, `rds_endpoint` e `vpc_id`.
4. THE Repo SHALL ter `terraform/terraform.tfvars.example` sem valores reais.
5. WHEN `terraform fmt -check -recursive` e `terraform validate` rodarem THEN ambos SHALL passar.

### Requirement 3: Módulo networking

**User Story:** Como avaliador, quero ver a rede isolada corretamente, para pontuar networking e segurança.

#### Acceptance Criteria

1. THE módulo SHALL criar a VPC `10.0.0.0/16` com DNS hostnames e support ativos.
2. THE módulo SHALL criar as subnets públicas `10.0.1.0/24` (us-east-1a) e `10.0.4.0/24` (us-east-1b) com IP público automático.
3. THE módulo SHALL criar as subnets privadas `10.0.2.0/24` (1a) e `10.0.3.0/24` (1b).
4. THE módulo SHALL criar o IGW e a route table pública (`0.0.0.0/0 → IGW`) associada às duas subnets públicas.
5. THE SG da EC2 SHALL liberar 80/tcp de 0.0.0.0/0 e 22/tcp de `var.ssh_allowed_cidr` (com aviso na description).
6. THE SG do RDS SHALL liberar 5432/tcp somente a partir do SG da EC2.

### Requirement 4: Módulo database

**User Story:** Como avaliador, quero um RDS privado, para pontuar database e segurança.

#### Acceptance Criteria

1. THE módulo SHALL criar um `aws_db_subnet_group` com as 2 subnets privadas.
2. THE módulo SHALL criar `aws_db_instance` postgres 15, `db.t3.micro`, 20 GB gp2, `publicly_accessible = false`, `multi_az = false` e `skip_final_snapshot = true`.
3. THE variáveis `db_username` e `db_password` SHALL ser `sensitive = true`, sem default.

### Requirement 5: Módulo compute e user_data

**User Story:** Como avaliador, quero acessar o Moodle pelo DNS público da EC2, para pontuar compute.

#### Acceptance Criteria

1. THE módulo SHALL usar `data "aws_iam_instance_profile"` com `var.lab_instance_profile_name` (default `LabInstanceProfile`, que contém a role LabRole) e nenhum `resource "aws_iam_*"`.
2. THE módulo SHALL criar a EC2 `t3.micro` com AMI Amazon Linux 2023 na subnet pública, com key pair e user_data via `base64gzip(templatefile())`.
3. WHEN a EC2 inicializar THEN o user_data SHALL instalar Docker ≥ 24 e o Compose v2, executar `docker compose up -d` e instalar o Moodle apontando para o RDS de forma idempotente.
4. WHEN o DNS público mudar (lab reiniciado) THEN o Moodle SHALL continuar acessível (`wwwroot` dinâmico).

### Requirement 6: CI/CD (Categoria 3 — 15 pts)

**User Story:** Como avaliador, quero ver os 4 workflows verdes na aba Actions.

#### Acceptance Criteria

1. THE `terraform-plan.yml` SHALL ter gatilho `workflow_dispatch` e rodar `terraform plan` com os secrets AWS (incluindo `AWS_SESSION_TOKEN`) e `TF_VAR_*`.
2. THE workflows SHALL ter `name:` em todo step.

### Requirement 7: Segurança (Categoria 5 — 10 pts)

**User Story:** Como avaliador, quero não encontrar credenciais no repositório.

#### Acceptance Criteria

1. THE `docker/.env.example` SHALL NOT conter `Admin1234!`.
2. THE Repo SHALL NOT versionar senhas, chaves ou `terraform.tfvars`.

### Requirement 8: Documento de arquitetura (Categoria 4 — 20 pts; eliminatório)

**User Story:** Como avaliador, quero ler um desenho técnico completo da solução.

#### Acceptance Criteria

1. THE Repo SHALL ter `docs/architecture-design.md` com todos os títulos do template e zero `<!-- TODO`.
2. THE documento SHALL incluir `docs/img/architecture.png` com ícones AWS cobrindo VPC, subnets, IGW, RT, EC2, RDS, SGs e o fluxo Internet → IGW → EC2 → RDS.
3. THE documento SHALL preencher Decisões (com justificativas), Componentes, Segurança, Escalabilidade e Custo (valores + espaço para o link da calculadora).

### Requirement 9: Operação no Learner Lab

**User Story:** Como aluno, quero executar tudo o que depende de AWS numa única sessão de 4 h, com poucos comandos.

#### Acceptance Criteria

1. THE Repo SHALL ter `scripts/lab-session.sh` com os subcomandos `check`, `secrets`, `deploy`, `status` e `destroy`.
2. THE script SHALL exigir `GH_REPO` explícito (o `origin` aponta para o template do professor).
3. THE tasks do Kiro SHALL NOT exigir credenciais AWS.
