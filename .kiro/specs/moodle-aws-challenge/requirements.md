# Requirements Document

## Introduction

Entrega do *Moodle Docker AWS Challenge* (DevOps — ADS UniFAAT). Os requisitos abaixo foram
extraídos **apenas** de `CHALLENGE.md` e `docs/evaluation-rubric.md`. Cada critério cita a origem
(`[CH]` = CHALLENGE.md, `[RUB Cn]` = rubrica, categoria n, `[RD]` = README.md) e os pontos.
Nada que não esteja nessas fontes é requisito.

Total: 100 pts. **Eliminatório:** sem `docs/architecture-design.md`, nota zero.

## Requirements

### Requirement 1 — Ambiente Docker local (20 pts)

**User Story:** Como avaliador, quero subir o Moodle local com um comando, para validar a stack sem ajustes manuais.

#### Acceptance Criteria
1. QUANDO o avaliador copiar `docker/.env.example` para `docker/.env` e rodar `docker compose up -d` em `docker/`, ENTÃO todos os contêineres DEVEM ficar `running`. [RUB C1 — 6 pts]
2. `docker compose config --quiet` DEVE terminar sem erro. [RUB C1 — 4 pts]
3. `http://localhost:8080` DEVE responder HTTP 200 com a interface do Moodle 4.1+ e PostgreSQL 15. [CH][RUB C1 — 6 pts]
4. Os dados DEVEM persistir em volumes nomeados após `docker compose restart`. [RUB C1 — 4 pts]

### Requirement 2 — Infraestrutura Terraform (35 pts)

**User Story:** Como avaliador, quero `terraform validate/plan` passando e a infra criada no Learn Lab, para comprovar IaC funcional.

#### Acceptance Criteria
1. `terraform/` DEVE ter `versions.tf` (provider AWS `~> 5.0`), `main.tf`, `variables.tf`, `outputs.tf` e os módulos `networking`, `compute`, `database`, cada um com `main.tf`, `variables.tf` e `outputs.tf` preenchidos (sem stubs). [CH][RUB C2 — 5 pts]
2. `terraform validate` DEVE passar. [RUB C2 — 5 pts]
3. `networking` DEVE criar VPC, 1 subnet pública, 2 subnets privadas em AZs distintas, IGW, route table pública (`0.0.0.0/0 → IGW`), SG da EC2 (80 e 22) e SG do RDS (5432 a partir do SG da EC2). [RD][RUB C2 — 7 pts]
4. `compute` DEVE criar EC2 `t3.medium` com AMI Amazon Linux 2023, instance profile do Learn Lab via `data "aws_iam_instance_profile"`, `aws_key_pair` e `user_data.sh` injetado com `templatefile()`. [RD][RUB C2 — 9 pts]
5. `database` DEVE criar `aws_db_subnet_group` (2 AZs privadas) e `aws_db_instance` PostgreSQL 15, `db.t3.micro`, 20 GB, `publicly_accessible = false`. [RD][RUB C2 — 7 pts]
6. A raiz DEVE exportar os outputs `ec2_public_dns`, `rds_endpoint` e `vpc_id`. [RUB C2 — 2 pts]
7. O código NÃO DEVE declarar `aws_iam_role`, `aws_iam_user`, `aws_iam_instance_profile`, `aws_route53_*`, `aws_acm_*` ou `aws_cloudfront_*`. [CH]

### Requirement 3 — `user_data.sh` (dentro da Categoria 2)

**User Story:** Como avaliador, quero que a EC2 suba o Moodle sozinha no boot.

#### Acceptance Criteria
1. QUANDO a EC2 iniciar, o script DEVE instalar Docker 24+ e Docker Compose v2. [CH]
2. ENTÃO DEVE subir o Moodle com `docker compose up -d`, conectado ao RDS. [CH]
3. `./scripts/health-check.sh http://<ec2_public_dns>` DEVE terminar com exit 0. [CH passo 7]

### Requirement 4 — Pipelines CI/CD (15 pts)

**User Story:** Como avaliador, quero ver execuções verdes na aba Actions do fork.

#### Acceptance Criteria
1. `terraform-validate.yml` DEVE rodar em push/PR para `main` e passar (`fmt -check` + `validate`). [RUB C3 — 5 pts]
2. `docker-lint.yml` DEVE rodar em push/PR e o `hadolint` NÃO DEVE reportar erros no `Dockerfile`. [RUB C3 — 4 pts]
3. `terraform-plan.yml` DEVE ser acionado por `workflow_dispatch` e executar `terraform plan` com sucesso usando os secrets `AWS_ACCESS_KEY_ID` e `AWS_SECRET_ACCESS_KEY` (+ `AWS_SESSION_TOKEN`, obrigatório no Learn Lab). [CH][RUB C3 — 4 pts]
4. `health-check.yml` DEVE rodar via `workflow_dispatch` com input `moodle_url` e terminar com exit 0. [RUB C3 — 2 pts]
5. A aba Actions do fork DEVE ter histórico de execuções. [RUB checklist]
6. Cada step dos workflows DEVE ter um comentário explicativo. [RD]

### Requirement 5 — Documento de arquitetura (20 pts, eliminatório)

**User Story:** Como avaliador, quero `docs/architecture-design.md` completo, para avaliar o desenho técnico.

#### Acceptance Criteria
1. O arquivo DEVE existir, gerado a partir do template, mantendo os títulos das seções. [CH][RUB C4 — 4 pts]
2. O diagrama (com ícones de serviço) DEVE cobrir VPC, subnets pública/privadas, EC2, RDS, SGs e o fluxo Internet → IGW → EC2 → RDS. [RUB C4 — 6 pts]
3. "Decisões de Design" DEVE ter justificativas técnicas reais. [RUB C4 — 4 pts]
4. "Componentes" DEVE descrever VPC, subnets, EC2, RDS e SGs. [RUB C4 — 3 pts]
5. "Custo Estimado" DEVE ter valores da AWS Pricing Calculator e o link da estimativa. [RUB C4 — 3 pts]
6. NÃO DEVE restar nenhum `<!-- TODO: -->`. [CH Armadilhas]

### Requirement 6 — Segurança (10 pts)

#### Acceptance Criteria
1. Nenhuma credencial literal em arquivo commitado ou no histórico. [RUB C5 — 4 pts]
2. SG do RDS restrito ao SG da EC2. [RUB C5 — 2 pts]
3. `ssh_allowed_cidr` restrito (não `0.0.0.0/0`) ou com aviso. [RUB C5 — 2 pts]
4. `publicly_accessible = false` no RDS. [RUB C5 — 2 pts]
5. Variáveis sensíveis com `sensitive = true`. [CH Dicas]

### Requirement 7 — Entrega

#### Acceptance Criteria
1. A entrega DEVE ser feita a partir do fork do template. [RUB checklist]
2. O PR para o upstream SÓ DEVE ser aberto depois que os Requirements 1 a 6 forem atendidos e verificados. [decisão do aluno]
