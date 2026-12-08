# Relatório — Moodle Docker AWS Challenge

## Identificação

| Campo | Valor |
|---|---|
| **Nome** | Gabriel de Souza Oliveira |
| **RA** | 6325262 |
| **Disciplina** | DevOps |
| **Curso** | Análise e Desenvolvimento de Sistemas — UniFAAT |
| **Data de entrega** | Dezembro de 2026 |
| **Repositório** | https://github.com/biel334/implement_Moodle |

---

## Objetivo do Desafio

Implementar e documentar uma solução completa que combine:

1. **Containerização local com Docker:** executar o Moodle 4.1+ com PostgreSQL 15 localmente via `docker compose up -d`, acessível em `http://localhost:8080`.
2. **Infraestrutura como Código com Terraform:** provisionar VPC, subnets, security groups, EC2 e RDS PostgreSQL na AWS usando três módulos (`networking`, `compute`, `database`), respeitando as restrições do AWS Learner Lab.
3. **Automação de deploy:** instalar o Moodle automaticamente no boot da EC2 via `user_data.sh`, clonando o repositório, fazendo o build da imagem Docker e rodando o instalador CLI do Moodle apontando para o RDS externo.
4. **CI/CD com GitHub Actions:** workflows de validação (`terraform-validate.yml`), lint (`docker-lint.yml`), plan (`terraform-plan.yml`) e health check (`health-check.yml`).
5. **Documentação de arquitetura:** documento completo em `docs/architecture-design.md` com diagrama Mermaid, decisões de design, componentes e estimativa de custo.

---

## Arquitetura

A arquitetura completa está documentada em [`docs/architecture-design.md`](architecture-design.md). Resumo:

- **VPC** `10.0.0.0/16` com DNS habilitado em `us-east-1`
- **1 subnet pública** `10.0.1.0/24` (us-east-1a) — EC2
- **2 subnets privadas** `10.0.2.0/24` (us-east-1a) e `10.0.3.0/24` (us-east-1b) — RDS
- **Internet Gateway** com Route Table pública (`0.0.0.0/0 → IGW`)
- **SG EC2:** TCP 80 aberto, TCP 22 restrito ao CIDR do operador
- **SG RDS:** TCP 5432 aceito apenas do SG da EC2 (nunca `cidr_blocks`)
- **EC2** `t3.medium` Amazon Linux 2023 — clona o repo, builda a imagem e instala o Moodle via CLI
- **RDS** PostgreSQL 15 `db.t3.micro` 20 GB, `publicly_accessible = false`
- **IAM:** `LabInstanceProfile` via `data "aws_iam_instance_profile"` — nenhum `resource` IAM criado

---

## Passo a Passo do que Foi Implementado

### 1. Ambiente Docker local

- Copiado `docker/.env.example` para `docker/.env`
- Corrigido o `docker/Dockerfile`: adicionada extensão PHP `pgsql` nativa (além de `pdo_pgsql`), necessária para o driver `pgsql` do Moodle 4.x
- Executado `docker compose --env-file .env up -d --build` — build da imagem e subida dos serviços `moodle` e `db`
- Moodle instalado via CLI não-interativo: `docker exec docker-moodle-1 php admin/cli/install.php --non-interactive --agree-license ...`
- Resultado: **"Instalação terminada com sucesso."**
- Corrigida permissão do `config.php` para `www-data` após install
- HTTP 200 em `http://localhost:8080` e `http://localhost:8080/login/index.php`
- Título da página: `Página inicial | moodle`

### 2. Infraestrutura Terraform

Estrutura criada em `terraform/` com três módulos:

| Módulo | Recursos |
|---|---|
| `networking` | VPC, 3 subnets, IGW, Route Table, SG-EC2, SG-RDS |
| `database` | `aws_db_subnet_group`, `aws_db_instance` PostgreSQL 15 |
| `compute` | `data aws_ami`, `data aws_iam_instance_profile`, `aws_key_pair`, `aws_instance` |

Validações executadas:
- `terraform fmt -recursive` — sem diferenças de formatação
- `terraform init -backend=false` — provider AWS v5.100.0 instalado
- `terraform validate` — **Success! The configuration is valid.**

### 3. Script user_data.sh

O `terraform/modules/compute/user_data.sh` executa no primeiro boot da EC2:

1. `dnf update -y` e instalação de Docker + git
2. `systemctl enable --now docker` + Docker Compose v2 como plugin
3. `git clone https://github.com/biel334/implement_Moodle` → build de `docker/Dockerfile`
4. Obtenção do DNS público via IMDSv2 para definir `wwwroot`
5. Aguarda o RDS responder (loop de 30 tentativas com `</dev/tcp/host/port`)
6. `docker run` com volumes persistentes na porta 80
7. `docker exec ... php admin/cli/install.php --non-interactive` como `www-data`, com senha do admin via variável `sensitive`

Escapes de templatefile: todo `${}` bash escapado como `$${}`, variáveis Terraform como `${var}`.

Variável nova: `moodle_admin_pass` (sensitive) — sem valor padrão, injetada via `TF_VAR_moodle_admin_pass` no CI/CD.

### 4. CI/CD — GitHub Actions

| Workflow | Gatilho | Estado |
|---|---|---|
| `terraform-validate.yml` | push/PR em `main` | ✅ Implementado |
| `docker-lint.yml` | push/PR em `main` | ✅ Implementado |
| `terraform-plan.yml` | `workflow_dispatch` | ✅ Implementado |
| `health-check.yml` | `workflow_dispatch` | ✅ Implementado |

Secrets necessários no GitHub:
`AWS_ACCESS_KEY_ID`, `AWS_SECRET_ACCESS_KEY`, `AWS_SESSION_TOKEN`, `TF_DB_PASSWORD`, `TF_EC2_PUBLIC_KEY`, `TF_MOODLE_ADMIN_PASS`

---

## Comandos Executados e Resultados

```bash
# Docker local
docker compose --env-file .env up -d --build
# Resultado: docker-db-1 Healthy, docker-moodle-1 Up

docker exec docker-moodle-1 php admin/cli/install.php --non-interactive ...
# Resultado: "Instalação terminada com sucesso."

curl -s -o /dev/null -w "%{http_code}" http://localhost:8080/
# Resultado: 200

curl -s -o /dev/null -w "%{http_code}" http://localhost:8080/login/index.php
# Resultado: 200

# Terraform
terraform -chdir=terraform fmt -recursive   # sem saída = OK
terraform -chdir=terraform init -backend=false
# Resultado: "Terraform has been successfully initialized!"

terraform -chdir=terraform validate
# Resultado: "Success! The configuration is valid."

# Testes
python3 -m pytest tests/ -q
# Resultado: 64 passed
```

---

## Dificuldades e Soluções

| Dificuldade | Como foi resolvida |
|---|---|
| **Dockerfile sem extensão `pgsql` nativa** — o Moodle 4.x usa o driver `pgsql` nativo (não `pdo_pgsql`), causando erro "dbtype pgsql não disponível" no instalador CLI | Adicionada a linha `pgsql \` no `RUN docker-php-ext-install` do Dockerfile, ao lado de `pdo_pgsql` |
| **config.php criado como root** — ao rodar `docker exec ... php admin/cli/install.php`, o PHP rodava como root e o `config.php` ficava inacessível ao Apache (`www-data`) | Executado `docker exec ... chown www-data:www-data /var/www/html/config.php` após o install; no `user_data.sh` da EC2, o install é rodado com `su -s /bin/bash www-data -c "php ..."` |
| **Escapes no templatefile()** — o Terraform interpreta `${VAR}` e `$(cmd)` no `.sh`, causando erro "Invalid expression token" | Os `${}` do bash são escapados como `$${}`; `$()` não precisa de escape; as variáveis do Terraform permanecem como `${var}` |
| **bitnami/moodle:4 incompatível com PostgreSQL** — a imagem Bitnami passou a requerer licença paga e não suportava o RDS PostgreSQL de forma confiável | Substituída pela imagem própria construída a partir de `docker/Dockerfile` via `git clone` + `docker build` na EC2 |
| **Variável `moodle_admin_pass` ausente** — o instalador CLI exige `--adminpass` mas este valor não existia como variável Terraform | Adicionada variável `moodle_admin_pass` com `sensitive = true` em `variables.tf` (módulo compute e root), passada via `TF_VAR_moodle_admin_pass` no CI/CD |
| **Acesso ao AWS Learner Lab encerrado** — a primeira tentativa de deploy não foi possível | Deploy feito em 2026-12-07, em nova sessão do Learner Lab, a partir do GitHub Codespaces |
| **RDS recusou a descrição do subnet group** — havia um travessão no texto | Trocado por hífen em `modules/database/main.tf` |
| **EC2 recusou o volume de 20 GB** — o filtro `al2023-ami-*` selecionava uma variante da AMI que exige 30 GB | Filtro restrito a `al2023-ami-2023.*-x86_64` (AMI padrão) |

---

## Conclusão

O ambiente Docker local foi configurado, o Moodle instalado com sucesso e validado com HTTP 200. A infraestrutura Terraform está completa em três módulos, passando em `validate` e `fmt -check`. O `user_data.sh` foi reescrito para clonar o repositório, buildar a imagem local e instalar o Moodle via CLI com senha segura. Os workflows de CI/CD estão implementados.

O deploy na AWS foi feito em 2026-12-07: `terraform apply` criou a infraestrutura, o Moodle foi instalado na EC2 e o health check passou. Ficam pendentes o print do Moodle local e o workflow Terraform Plan (ver `docs/evidencias/CHECKLIST.md`).

---

## Evidências

| # | Descrição | Arquivo |
|---|---|---|
| 1 | `docker compose ps` — ambos os serviços `Up` | `docs/evidencias/01-docker-compose-ps.txt` |
| 2 | `git log --oneline` — histórico de commits | `docs/evidencias/02-git-log.txt` |
| 3 | `terraform validate` — configuração válida | `docs/evidencias/03-terraform-validate.txt` |
| 4 | Health check local — HTTP 200, título Moodle | `docs/evidencias/04-health-check-local.txt` |
| 5 | Checklist completo com pendências e instruções | `docs/evidencias/CHECKLIST.md` |
| 6 | `terraform plan` | `docs/evidencias/07-terraform-plan.txt` |
| 7 | `terraform apply` e lista de recursos | `docs/evidencias/10-terraform-apply.txt` |
| 8 | Health check na EC2 | `docs/evidencias/11-health-check-ec2.txt` |
| 9 | Identidade na AWS | `docs/evidencias/14-aws-identity.txt` |

> O print do Moodle local e o workflow Terraform Plan ainda estão pendentes. Veja `docs/evidencias/CHECKLIST.md`.
