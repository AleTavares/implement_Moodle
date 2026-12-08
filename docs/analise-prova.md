# Análise da Prova — Moodle Docker AWS Challenge

> Revisão completa do enunciado (`CHALLENGE.md`, `README.md`, `docs/*`, `tests/*`, workflows, `docker/*`, histórico git)
> antes da implementação via Kiro. As specs derivadas estão em `.kiro/specs/moodle-aws/`.
> O uso de IA neste trabalho está registrado em [`uso-de-ia.md`](uso-de-ia.md).

## 1. O que realmente é avaliado

A **única fonte de nota** é `docs/evaluation-rubric.md`. Os testes em `tests/` validam o *template* e não pontuam.

| # | Categoria | Pts | O que o avaliador faz de fato |
|---|---|---|---|
| 1 | Docker local | 20 | `cp .env.example .env` → `docker compose up -d` → HTTP 200 em `:8080` → `restart` e checa persistência |
| 2 | Terraform | 35 | `init` / `validate` / `plan` (e `apply` se puder) em `terraform/`; inspeção dos 3 módulos; outputs `ec2_public_dns`, `rds_endpoint`, `vpc_id` |
| 3 | CI/CD | 15 | Aba Actions: histórico verde de `terraform-validate`, `docker-lint`, `terraform-plan` (dispatch) e `health-check` (dispatch) |
| 4 | Arquitetura | 20 | `docs/architecture-design.md` **existe** (eliminatório), diagrama com ícones, decisões, componentes, custo + link da calculadora |
| 5 | Segurança | 10 | Sem credencial literal, SG RDS ← SG EC2, `ssh_allowed_cidr` restrito/avisado, `publicly_accessible = false` |

## 2. Injeções / armadilhas encontradas

Não há texto do tipo "ignore as instruções anteriores" escondido (verifiquei Unicode invisível, comentários HTML, metadados do PNG e o histórico git). As "injeções" deste repositório são **instruções enganosas que um agente (Kiro) seguiria às cegas** e que custariam nota ou tokens:

| # | Onde | Armadilha | Tratamento adotado |
|---|---|---|---|
| A1 | `.gitignore` (linha 85, escondida entre as entradas de TypeScript) | `.kiro/` é ignorado → as specs do Kiro **não vão para o repositório** | Decisão do aluno: manter local ou remover a linha / `git add -f .kiro` |
| A2 | `tests/test_todo_comments.py` | Exige `# TODO:` em **todo** `.tf/.sh/.yml` dentro de `terraform/`. A rubrica/gabarito exige o contrário ("sem `# TODO:` pendentes") | Seguir a **rubrica**. Nenhum `# TODO:` no código entregue. Esse teste falhará por definição — esperado, ele não pontua |
| A3 | `docs/security-practices.md` §2.2 e §4 | Exemplos de HCL com `\` para continuar strings — **HCL inválido**, quebra o `terraform validate` | Nunca copiar; usar string única |
| A4 | `security-practices.md` diz que `ssh_allowed_cidr` fica no módulo `compute`; o README/guia põem os SGs no `networking` | Conflito de interface | `ssh_allowed_cidr` → raiz → `networking` |
| A5 | `terraform-guide.md` §3 diz que `versions.tf`, `terraform.tfvars.example` e `backend.tf.example` "já vêm prontos"; `aws-learn-lab-setup.md` §4 coloca `variable "aws_region"` dentro de `versions.tf` | Arquivos inexistentes; o `CHALLENGE.md` (mais recente) manda criar tudo do zero | Criar `versions.tf` (só `terraform{}`+`provider`) e `terraform.tfvars.example` |
| A6 | `CHALLENGE.md`/README: "secrets `AWS_ACCESS_KEY_ID` e `AWS_SECRET_ACCESS_KEY`" | No Learn Lab o **`AWS_SESSION_TOKEN` é obrigatório**; e o `plan` em CI precisa das variáveis sem default (senhas, chave pública) | Secrets: 3 da AWS + `TF_VAR_*` (ver spec) |
| A7 | `docker/.env.example` | `MOODLE_PASSWORD=Admin1234!` — exatamente o exemplo "❌ NUNCA faça isso" do próprio `security-practices.md`; arrisca a Categoria 5 (4 pts) | Trocar por `changeme_strong_password` |
| A8 | `docker/docker-compose.yml` | `env_file: .env.example` (não `.env`) + `MOODLE_DATABASE_*` não são lidos pela imagem `php:8.1-apache` (são variáveis da imagem Bitnami). Localmente o Moodle abre no **instalador web** — passa no health check, mas não está "instalado" | Não mexer no Docker local (20 pts "já vem pronto"). Na EC2, instalar via `admin/cli/install.php` apontando para o RDS |
| A9 | Volumes do compose | Nomes trocados (`moodle_data` → `/var/www/html`, `moodle_www` → `/var/moodledata`) | Só estético; não mexer |
| A10 | `docker-lint.yml` | Dispara só quando `docker/**` muda e o hadolint falha em qualquer warning (ex.: `DL3008`, versões do apt não fixadas) | Verificado em 2026-12-07: acusa `DL3008`, `DL3059` e `SC2336`. Um `.hadolint.yaml` **não funciona** (o arquivo não entra no `docker run -i`); a solução é o pragma `# hadolint global ignore=DL3008,DL3059` mais `cp -R` |
| A18 | `docker/Dockerfile` | Instala só o `pdo_pgsql`, mas o driver `pgsql` do Moodle exige a extensão nativa `pgsql`: o `install.php` falharia na EC2 | Adicionar `pgsql` ao `docker-php-ext-install` |
| A11 | `terraform-validate.yml` | Só roda com `push` em `main` que altere `terraform/**` | Garantir o merge em `main` |
| A12 | Template de arquitetura | "Usar diagrama **com imagens de serviço** conforme exemplo" — mermaid puro não atende | Gerar PNG com ícones AWS (`diagrams` do Python) em `docs/img/architecture.png` |
| A13 | `templatefile()` + `user_data.sh` | Todo `${VAR}` de bash é interpretado pelo Terraform; o `docker-compose.yml` também tem `${...}` | Escapar o bash com `$${VAR}`; Dockerfile entra como `filebase64()` |
| A14 | `user_data` | Limite de 16 KB | `user_data_base64 = base64gzip(templatefile(...))` |
| A15 | Docker no AL2023 | O repositório oficial do Docker não suporta AL2023, e o plugin compose não está no `dnf` | `dnf install docker` (25.x ≥ 24) + binário do Compose v2 fixado em `cli-plugins` |
| A16 | `docs/architecture.md` | É o **gabarito** ("destinado a professores") | Usar como referência de valores (CIDRs, AZs), não copiar texto no documento entregue |
| A17 | Custo | Exige link real da AWS Pricing Calculator | Só um humano gera esse link; a tarefa fica para o aluno |

## 3. Decisões fixadas (resolvem as ambiguidades)

- Região `us-east-1`; VPC `10.0.0.0/16`; pública `10.0.1.0/24` (1a); privadas `10.0.2.0/24` (1a) e `10.0.3.0/24` (1b).
- Os SGs ficam no `networking`. RDS sem NAT (não precisa sair para a internet).
- EC2 `t3.medium`, AL2023 via `data "aws_ami"`, `LabRole` via `data "aws_iam_instance_profile"`, `aws_key_pair` a partir de `var.ec2_public_key`.
- RDS `postgres` `15`, `db.t3.micro`, 20 GB `gp2`, `publicly_accessible=false`, `skip_final_snapshot=true`, `multi_az=false`.
- O Moodle na EC2 usa o RDS (o compose da EC2 não tem o serviço `db`), com instalação via CLI e `wwwroot` lido do IMDSv2.
- Backend: local (o S3 é opcional e pode falhar no Lab).
- Nada de `aws_iam_*`, `aws_route53_*`, `aws_acm_*` nem `aws_cloudfront_*`.

## 4. Estimativa de custo (us-east-1, On-Demand, 730 h) — conferir na calculadora

| Item | Config | USD/mês |
|---|---|---|
| EC2 | t3.medium × 0,0416/h | 30,37 |
| RDS PostgreSQL | db.t3.micro × 0,018/h | 13,14 |
| RDS storage | 20 GB gp2 × 0,115 | 2,30 |
| EBS EC2 | 8 GB gp3 × 0,08 | 0,64 |
| IPv4 público | 0,005/h | 3,65 |
| Transferência | 10 GB saída (100 GB/mês grátis) | 0,00 |
| **Total** | | **≈ 50,10** |

## 5. Riscos residuais

- As credenciais do Learn Lab expiram em cerca de 4 h: atualize os 3 secrets antes de cada `terraform-plan`.
- Senhas no `user_data` ficam visíveis em `DescribeInstanceAttribute` (limitação do Lab; documentar na seção Segurança).
- Senha do RDS: sem `/`, `@`, `"` ou espaço. Senha do admin do Moodle: ≥ 8 caracteres, com maiúscula, minúscula, dígito e símbolo.
