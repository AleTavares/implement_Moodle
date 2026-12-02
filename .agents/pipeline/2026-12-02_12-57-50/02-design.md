# Technical Design — Fase 3: CI/CD + Documentação de Arquitetura (T3.1–T3.3 + T4.1–T4.4)
## Revision 2 — post design-review.json

## Overview

This delivery makes six concrete, targeted changes to the repository. Five are surgical edits to existing files; one is a new file created from a template. No architectural decisions are deferred — every choice below is final and implementable without further analysis.

The changes are ordered by dependency: the Terraform module correction (Task 1) is a one-line fix independent of everything else. The three workflow edits (Tasks 2–4) are independent of each other and of the documentation. The architecture document (Task 5) draws on the implemented Terraform modules but does not depend on the workflow files. The README update (Task 6) is the smallest change and is done last.

The technology stack is locked: GitHub Actions workflows in YAML, Terraform HCL, Markdown with Mermaid for the architecture diagram. No new languages, tools, or dependencies are introduced.

---

## Task 1 — LabInstanceProfile correction in `terraform/modules/compute/main.tf`

**Current state verified:** line 29 of the file reads `name = "LabInstanceProfile"`. The student corrected this locally. No change is needed.

**Action:** verify only. The implementation step must read the file and confirm the value is `"LabInstanceProfile"`. If for any reason it still reads `"LabRole"`, apply the one-line substitution. No other change to the file is permitted. After verification, run `terraform fmt -check` to confirm formatting is not disrupted.

---

## Task 2 — `terraform-validate.yml`: remove `if: hashFiles(...)` from job

**Root cause:** GitHub Actions evaluates `hashFiles()` expressions in job-level `if:` conditions using the runner context, not the event context. At job-level, `hashFiles()` always returns an empty string, so the condition `hashFiles('terraform/versions.tf') != ''` evaluates to `false` and the job is permanently skipped regardless of whether the file exists.

**Change:** delete the entire `if:` line from the `terraform-validate` job. The job becomes unconditional — it always runs when the path filter matches. If `terraform/versions.tf` is absent, `terraform init` will fail with a clear error message, which is the correct observable failure mode.

**Preservation constraint:** all five `name:` fields in the existing steps must be kept verbatim. Of the five steps, three use `run:` (`Terraform Init`, `Terraform Format Check`, `Terraform Validate`) and are checked by `test_workflow_step_comments.py`. The other two use `uses:` actions (`Checkout do repositório`, `Setup Terraform`) and are not tested by that check but must still be preserved. All inline `# TODO:` comments in those steps must also be preserved, since `test_todo_comments.py` scans `terraform/` but not `.github/workflows/` — however, the comments are part of the established style and must not be removed. The `on:` trigger block (push + pull_request targeting main with `paths: terraform/**`) must not change.

**Resulting job structure:**
```yaml
jobs:
  terraform-validate:
    name: Validate Terraform
    runs-on: ubuntu-latest
    # (no if: line)
    steps:
      - name: Checkout do repositório
        uses: actions/checkout@v4
      - name: Setup Terraform
        uses: hashicorp/setup-terraform@v3
      - name: Terraform Init
        run: terraform init -backend=false
        working-directory: terraform
        # (preserve existing TODO comments)
      - name: Terraform Format Check
        run: terraform fmt -check -recursive
        working-directory: terraform
      - name: Terraform Validate
        run: terraform validate
        working-directory: terraform
```

**Edge case:** if `versions.tf` is deleted from the repository, `terraform init` fails with a clear error rather than a silent skip. This is the desired behavior — silent skips mask real problems.

---

## Task 3 — `docker-lint.yml`: pass `--env-file docker/.env.example` to `docker compose config`

**Root cause:** `docker-compose.yml` uses `${VAR}` interpolation for all environment values. When `docker compose config --quiet` runs on the GitHub Actions runner, no environment variables are set and no `.env` file is loaded automatically (Compose v2 looks for `.env` in the current working directory, which is the repository root, not `docker/`). The `docker-compose.yml` interpolates six variables: `POSTGRES_DB`, `POSTGRES_USER`, `POSTGRES_PASSWORD`, `MOODLE_USERNAME`, `MOODLE_PASSWORD`, `MOODLE_SITE_NAME`. All six are defined in `docker/.env.example` with demonstration values (`changeme_strong_password`, `admin`, `Admin1234!`, etc.). `MOODLE_WWWROOT` is hardcoded as `http://localhost:8080` in the compose file and does not require interpolation.

**Change:** in the step named `Validar docker-compose.yml`, change the `run:` command from:
```
docker compose -f docker/docker-compose.yml config --quiet
```
to:
```
docker compose -f docker/docker-compose.yml --env-file docker/.env.example config --quiet
```

The `--env-file` flag is placed between the `-f` argument and the subcommand, which is the correct position for Compose v2 global flags.

**Preservation constraint:** the `name:` field of this step (`Validar docker-compose.yml`) and both inline `# TODO:` comments in the file must be preserved verbatim. The `on:` trigger must not change.

**Edge case:** if `docker/.env.example` is deleted, the step fails with a clear "file not found" message. This is the correct behavior — it fails fast rather than silently substituting empty strings.

---

## Task 4 — `terraform-plan.yml`: replace stub with complete implementation

**Current state:** the file contains `on: {}` (no trigger), a placeholder job with `if: false`, and an extensive comment block with `# TODO:` orientation text in the header and in the commented-out job template.

**Trigger decision:** `workflow_dispatch` only. No push or pull_request triggers. Rationale: AWS Learn Lab credentials expire in approximately 4 hours; automatic triggers on push would immediately fail on any run after the secrets expire. Manual dispatch gives the student full control over when credentials are refreshed and the workflow run is initiated.

**Job structure:** one job named `terraform-plan`, `runs-on: ubuntu-latest`, no `if:` condition.

**Environment declaration:** the student has stored all seven secrets as **GitHub Environment secrets** in an environment named `AWS_ACCESS_KEY_ID`. GitHub Actions only surfaces Environment secrets to jobs that declare `environment: <env_name>` at the job level. Without that declaration, every `${{ secrets.* }}` expression evaluates to an empty string and the workflow silently fails at credential configuration. The job must therefore declare:

```yaml
environment: AWS_ACCESS_KEY_ID
```

This is a confirmed architectural fact (see Finding 1 from the design review): the environment name is exactly `AWS_ACCESS_KEY_ID` as the student configured it. The header comment must document the environment name and the path to manage its secrets (Settings → Environments → AWS_ACCESS_KEY_ID → Environment secrets).

### Steps (in order)

**Step 1 — Checkout:**
```yaml
- name: Checkout do repositório
  uses: actions/checkout@v4
  # Faz o checkout do código para que o runner tenha acesso aos arquivos do Terraform.
```

**Step 2 — Configure AWS credentials:**
```yaml
- name: Configurar credenciais AWS
  uses: aws-actions/configure-aws-credentials@v4
  with:
    aws-access-key-id:     ${{ secrets.AWS_ACCESS_KEY_ID }}
    aws-secret-access-key: ${{ secrets.AWS_SECRET_ACCESS_KEY }}
    aws-session-token:     ${{ secrets.AWS_SESSION_TOKEN }}
    aws-region:            us-east-1
  # Injeta as credenciais temporárias do Learn Lab (STS). aws-session-token é
  # obrigatório porque o Learn Lab usa sessões STS (credenciais temporárias).
```

**Step 3 — Setup Terraform:**
```yaml
- name: Setup Terraform
  uses: hashicorp/setup-terraform@v3
  # Instala o Terraform CLI no runner usando a action oficial da HashiCorp.
```

**Step 4 — Terraform Init:**
```yaml
- name: Terraform Init
  run: terraform init -backend=false
  working-directory: terraform
  # Inicializa sem backend remoto. O runner não tem o state local do aluno;
  # -backend=false evita erros de configuração de backend inexistente.
```

**Step 5 — Terraform Plan (exit code handling):**

The `-detailed-exitcode` flag produces three exit codes: 0 (no changes), 2 (changes planned), 1 (error). Both 0 and 2 are success for this workflow; 1 must fail the job.

The implementation uses shell-level exit code capture in a single step (not the two-step `continue-on-error` approach from the previous design draft). This is the correct approach because it does not rely on the `hashicorp/setup-terraform@v3` action reliably setting `outputs.exitcode` before exiting under all failure modes (including hard Terraform errors and OOM kills). The shell captures the exit code immediately after the process exits, which is unconditionally reliable.

```yaml
- name: Terraform Plan
  id: plan
  run: |
    # Executa o plan sem gerar arquivo de saída (sem -out=tfplan) para evitar
    # expor dados sensíveis do estado em artefatos do CI.
    # -detailed-exitcode: 0=sem mudanças, 2=mudanças planejadas, 1=erro.
    # TODO: com backend local, o runner não tem o state do apply do aluno —
    #       o plan mostrará todos os recursos como "a criar" mesmo que já existam na AWS.
    set +e
    terraform plan -detailed-exitcode
    TF_EXIT=$?
    echo "exitcode=$TF_EXIT" >> $GITHUB_OUTPUT
    if [ $TF_EXIT -eq 1 ]; then
      echo "Terraform plan falhou com erro (exit code 1). Verifique os logs acima."
      exit 1
    fi
    echo "Terraform plan concluído (exit code: $TF_EXIT — 0=sem mudanças, 2=mudanças planejadas)"
  working-directory: terraform
  env:
    TF_VAR_ec2_public_key:   ${{ secrets.TF_VAR_EC2_PUBLIC_KEY }}
    TF_VAR_db_username:      ${{ secrets.TF_VAR_DB_USERNAME }}
    TF_VAR_db_password:      ${{ secrets.TF_VAR_DB_PASSWORD }}
    TF_VAR_ssh_allowed_cidr: ${{ secrets.TF_VAR_SSH_ALLOWED_CIDR }}
```

This design eliminates the separate `Verificar resultado do Terraform Plan` step and the `continue-on-error: true` dependency. The `# TODO:` comment inside the step satisfies the acceptance check (`grep -c 'TODO' .github/workflows/terraform-plan.yml >= 1`).

The `id: plan` is kept so the step summary (Step 6) can reference `steps.plan.outputs.exitcode`, which is set by the `echo "exitcode=$TF_EXIT" >> $GITHUB_OUTPUT` line before any exit.

**Step 6 — Step summary:**
```yaml
- name: Exibir resumo do plano no GitHub Step Summary
  if: always()
  run: |
    # Publica um resumo do plano na aba Summary do GitHub Actions.
    # Sem o state real do apply, todos os recursos aparecem como "a criar".
    echo "## Terraform Plan — Resumo" >> $GITHUB_STEP_SUMMARY
    echo "" >> $GITHUB_STEP_SUMMARY
    echo "Exit code: ${{ steps.plan.outputs.exitcode }}" >> $GITHUB_STEP_SUMMARY
    echo "" >> $GITHUB_STEP_SUMMARY
    echo "> **Nota:** O runner não tem o state local do apply. O plano mostra" >> $GITHUB_STEP_SUMMARY
    echo "> todos os recursos como 'a criar' mesmo que já existam na AWS." >> $GITHUB_STEP_SUMMARY
```

### Header comment block

The existing multi-line header comment in the stub file documents the required secrets and the Learn Lab expiration caveat. It must be preserved. The revised file carries forward the existing `# TODO:` markers from the original header and adds environment-specific guidance. The header must document:
- **GitHub Environment name:** `AWS_ACCESS_KEY_ID` (not repository-level secrets)
- **Path to manage secrets:** Settings → Environments → AWS_ACCESS_KEY_ID → Environment secrets
- **All seven secrets:** `AWS_ACCESS_KEY_ID`, `AWS_SECRET_ACCESS_KEY`, `AWS_SESSION_TOKEN`, `TF_VAR_EC2_PUBLIC_KEY`, `TF_VAR_DB_USERNAME`, `TF_VAR_DB_PASSWORD`, `TF_VAR_SSH_ALLOWED_CIDR`
- **Expiration warning:** credentials expire in ~4 hours; refresh before each run
- **Backend-local limitation:** CI runner has no existing state; plan will show all resources as "to create"

**What must NOT appear:** `-out=tfplan`, `terraform apply`, `on: {}`, `if: false`.

### Error handling

| Failure condition | Behavior | Recoverable |
|---|---|---|
| `environment:` key missing or wrong name | All `${{ secrets.* }}` evaluate to empty strings; `configure-aws-credentials` fails with auth error | Fatal — add `environment: AWS_ACCESS_KEY_ID` to job |
| Secrets not configured in the Environment | `configure-aws-credentials` fails with auth error | Fatal — student must set secrets in GitHub Settings → Environments |
| Credentials expired | `configure-aws-credentials` fails with `ExpiredTokenException` | Recoverable — student refreshes secrets from Learn Lab portal and re-runs |
| `terraform init` fails (missing `versions.tf`) | Step 4 fails and job stops | Fatal for that run — commit `versions.tf` first |
| `terraform plan` exit code 1 | Shell detects `TF_EXIT -eq 1`; `exit 1` fails the step and the job | Fatal for that run — inspect logs for Terraform error |
| `terraform plan` exit code 2 (changes planned) | Shell detects `TF_EXIT != 1`; step exits 0; job succeeds | Not an error — expected behavior with no prior state |
| `terraform plan` exit code 0 (no changes) | Step exits 0; job succeeds | Not an error — means plan saw no drift |

---

## Task 5 — `docs/architecture-design.md`

**Source:** `docs/architecture-design-template.md`  
**Destination:** `docs/architecture-design.md` (new file, tracked by Git)

The file is created by copying the template and replacing every `<!-- TODO: -->` block. The section headings must be preserved verbatim (required by `test_architecture_template_sections.py`, which scans the template file — the same headings must appear in the design file to satisfy the grep checks). `test_architecture_template_sections.py` checks the **template** file, not `architecture-design.md`, so the test itself is not at risk; however, the acceptance criteria grep checks target `architecture-design.md` directly, so all seven headings must be present.

The template has four cost rows; FR-5.9 requires five — a second EBS row for RDS storage (`EBS gp2 20 GB RDS — USD 2.30`) is an intentional addition required by the requirements, not a template deviation.

### Section: Visão Geral

Four paragraphs covering:
1. Overall solution purpose and AWS services provisioned.
2. Moodle 4.1 + PHP 8.1-apache running in Docker on EC2 t3.medium.
3. RDS PostgreSQL 15 (db.t3.micro) in private subnets, the network isolation model, and the SSM credential flow.
4. Learn Lab constraints (no Route 53, ACM, CloudFront, NAT; local Terraform backend; HTTP only; temporary credentials) and the Terraform tooling (≥1.5, AWS provider ~>5.0).

### Section: Diagrama de Arquitetura

Replace `![Diagrama Exemplo](img/diagrama.png)` and all surrounding `<!-- TODO: -->` comments with a Mermaid diagram. GitHub has rendered fenced ` ```mermaid ``` ` blocks natively since 2022. The string `img/diagrama.png` must not appear anywhere in the file.

**Mermaid diagram design:** use `graph TD` (top-down). Full node and edge specification:

```
graph TD
    Internet["🌐 Internet"]
    IGW["Internet Gateway\nmoodle-challenge-igw"]
    RT["Route Table Pública\n0.0.0.0/0 → IGW"]
    VPC["VPC 10.0.0.0/16\nmoodle-challenge-vpc"]
    SubPub["Subnet Pública\n10.0.1.0/24 (us-east-1a)"]
    SubPrivA["Subnet Privada A\n10.0.2.0/24 (us-east-1a)"]
    SubPrivB["Subnet Privada B\n10.0.3.0/24 (us-east-1b)"]
    SGEC2["SG EC2\nTCP 80 ← 0.0.0.0/0\nTCP 22 ← /32"]
    SGRDS["SG RDS\nTCP 5432 ← SG EC2"]
    EC2["EC2 t3.medium\nAmazon Linux 2023\nMoodle 4.1 + PHP 8.1\nDocker Compose"]
    RDS["RDS db.t3.micro\nPostgreSQL 15\n20 GB gp2\npublicly_accessible=false"]

    Internet --> IGW
    IGW --> RT
    RT --> SubPub
    SubPub --> SGEC2
    SGEC2 --> EC2
    EC2 --> SGRDS
    SGRDS --> SubPrivA
    SubPrivA --> RDS
    SubPrivB -.->|DB Subnet Group| RDS
    VPC -.- SubPub
    VPC -.- SubPrivA
    VPC -.- SubPrivB
```

### Section: Decisões de Design

Fill the table with real justifications derived from the implemented Terraform code:

| Componente | Escolha | Justificativa |
|---|---|---|
| Tipo de instância EC2 | `t3.medium` | 2 vCPUs / 4 GB RAM suportam o build Docker + Moodle + PHP sob carga educacional; instâncias menores (t3.small) causam OOM durante o `docker compose build` |
| Engine do banco de dados | RDS PostgreSQL 15 | Compatibilidade direta com o ambiente Docker local (`postgres:15`); driver `pgsql` nativo do Moodle 4.1 requer PostgreSQL; disponível no Learn Lab |
| Classe da instância RDS | `db.t3.micro` | Menor classe disponível para PostgreSQL 15 no Learn Lab; minimiza consumo de crédito; carga de um único usuário não exige mais recursos |
| AMI da EC2 | Amazon Linux 2023 | AMI oficial e mantida pela AWS; `dnf` suporta Docker 24+ sem repositórios externos; substituiu Amazon Linux 2 (EOL); data source busca a AMI mais recente automaticamente |
| Topologia de rede | 1 subnet pública + 2 privadas | EC2 precisa de IP público para HTTP e SSH; RDS não pode ser exposto à internet (`publicly_accessible = false`); `aws_db_subnet_group` exige ao menos 2 AZs distintas mesmo em Single-AZ |
| Acesso IAM na EC2 | LabInstanceProfile via `data "aws_iam_instance_profile"` | O Learn Lab bloqueia criação de `aws_iam_role` e `aws_iam_user`; `LabInstanceProfile` já existe na conta do Lab e concede acesso SSM necessário para buscar senhas em runtime |

### Section: Componentes

**VPC (`moodle-challenge-vpc`):** CIDR `10.0.0.0/16`, region us-east-1, `enable_dns_hostnames = true` (required so EC2 receives a public DNS hostname), `enable_dns_support = true`.

**Subnets:**
- `moodle-challenge-subnet-public`: `10.0.1.0/24`, us-east-1a, `map_public_ip_on_launch = true`. Hosts the EC2 instance.
- `moodle-challenge-subnet-private-a`: `10.0.2.0/24`, us-east-1a. Active AZ for the RDS Single-AZ instance.
- `moodle-challenge-subnet-private-b`: `10.0.3.0/24`, us-east-1b. Required second AZ for the `aws_db_subnet_group`.

**Internet Gateway and Route Table:** `moodle-challenge-igw` attached to the VPC. `moodle-challenge-rt-public` has a single route `0.0.0.0/0 → IGW`, associated exclusively with the public subnet. The private subnets have no explicit route table association and fall back to the VPC's main route table, which has only the local (`10.0.0.0/16`) route — no path to the internet gateway.

**Security Group EC2 (`moodle-challenge-sg-ec2`):**
- Ingress: TCP 80 from `0.0.0.0/0` (Moodle HTTP)
- Ingress: TCP 22 from `var.ssh_allowed_cidr` (student's /32 — set in `terraform.tfvars`, not tracked)
- Egress: all traffic to `0.0.0.0/0` (EC2 needs internet access to pull Docker images and SSM endpoints)

**Security Group RDS (`moodle-challenge-sg-rds`):**
- Ingress: TCP 5432, source `aws_security_group.ec2.id` (SG reference, not CIDR — rule remains valid if EC2 IP changes)
- Egress: all traffic to `0.0.0.0/0` (unrestricted). RDS does not initiate external connections in practice, but the egress rule is open. A stricter production setup would remove this egress block entirely, relying on AWS's implicit deny-all outbound default.

**EC2 Instance (`moodle-challenge-ec2`):**
- Type: `t3.medium`
- AMI: latest `al2023-ami-*-x86_64` from owner `amazon` (resolved by data source at plan time)
- Subnet: `moodle-challenge-subnet-public`
- Security Group: `moodle-challenge-sg-ec2`
- IAM Instance Profile: `LabInstanceProfile` (via `data "aws_iam_instance_profile"`)
- Key Pair: `moodle-challenge-key` (student's ed25519 public key)
- `metadata_options`: `http_tokens = "required"`, `http_put_response_hop_limit = 1` (IMDSv2)
- Root volume: `gp3`, 20 GB, `encrypted = true`, `delete_on_termination = true`
- `user_data`: rendered by `templatefile()` with non-secret variables; secrets fetched from SSM at runtime. The `user_data.sh` script clones the repository (`https://github.com/NxcolasDev/implement_Moodle.git`) to obtain the `Dockerfile` and `entrypoint.sh` required for the Docker build. The repository must be publicly accessible at instance boot time.

**RDS Instance (`moodle-challenge-db`):**
- Engine: `postgres`, version `15`
- Class: `db.t3.micro`
- Storage: 20 GB, `storage_type = "gp2"`, `storage_encrypted = true`
- Multi-AZ: `false` (Single-AZ)
- `publicly_accessible = false`
- `skip_final_snapshot = true` (simplifies destroy in Lab)
- `deletion_protection = false`
- Subnet group: `moodle-challenge-db-subnet-group` (subnets private-a + private-b)
- Security Group: `moodle-challenge-sg-rds`

### Section: Segurança

Seven controls in the implemented configuration:

1. **RDS em subnet privada:** both private subnets have no explicit route table association and fall back to the VPC main route table, which has no IGW route. The RDS instance cannot be reached from the internet by any network path.
2. **SG RDS com origem no SG EC2:** the RDS security group uses `security_groups = [aws_security_group.ec2.id]` for the ingress rule on port 5432. This references the SG object, not an IP CIDR, so the rule remains valid even if the EC2 instance is replaced or its IP changes.
3. **IMDSv2 obrigatório:** `metadata_options { http_tokens = "required" }` prevents any process without a valid token from reading instance metadata. The `user_data.sh` script uses the two-step IMDSv2 token request (`PUT /latest/api/token` then `GET /latest/meta-data/...`) to obtain the public DNS hostname.
4. **Credenciais via SSM SecureString:** the database password (`/moodle-challenge/db_password`) and Moodle admin password (`/moodle-challenge/moodle_admin_password`) are stored as SSM SecureString parameters. The `user_data.sh` script retrieves them at runtime using `aws ssm get-parameter --with-decryption`, authorized by the `LabInstanceProfile` attached to the EC2. Passwords never appear in `user_data`, Terraform state outputs, cloud-init logs, or Git history.
5. **`ssh_allowed_cidr` restrito ao /32:** the value is set in `terraform.tfvars` (excluded from Git by `.gitignore`). The student fills in their own IP address with a `/32` prefix mask. The security group ingress rule for TCP 22 uses this variable directly.
6. **`publicly_accessible = false`:** the RDS instance attribute is explicitly set to `false`, preventing AWS from assigning a public endpoint.
7. **Volume raiz criptografado:** `root_block_device { encrypted = true }` applies AES-256 encryption to the EC2 root volume at no additional cost in us-east-1.

### Section: Escalabilidade

**Current limitations (Learn Lab):**
- Single EC2 instance: no horizontal scaling, single point of failure for the web tier.
- Single-AZ RDS: no automatic failover; a database failure requires manual recovery.
- Local Terraform state: state file lives on the student's machine; not shareable or auditable.
- HTTP only: no TLS certificate possible (Route 53 and ACM are blocked in the Learn Lab).
- Moodle data (`moodledata`) stored on the EC2 EBS volume: not shared between instances, lost if the instance is replaced.
- EC2 is in a public subnet to reach the internet; a production design would put EC2 in a private subnet behind an ALB.
- `user_data.sh` clones from a public GitHub repository at boot time: if GitHub is unreachable or the repository becomes private, the bootstrap fails silently after the clone step.

**What would change in production:**
- Replace single EC2 with an Auto Scaling Group behind an Application Load Balancer (ALB). The ALB handles TLS termination with an ACM certificate; the ASG adjusts capacity based on CPU/request metrics.
- Migrate `moodledata` to Amazon EFS, mounted on all EC2 instances in the ASG, so user uploads and course files are shared.
- Enable RDS Multi-AZ for automatic failover and minimal data loss RPO.
- Move compute to private subnets with a NAT Gateway for outbound internet access; expose only port 443 on the ALB to the internet.
- Use S3 for the Terraform state backend with DynamoDB state locking.
- Replace SSM SecureString with AWS Secrets Manager for automatic rotation support.
- Restrict the RDS SG egress rule (remove the `0.0.0.0/0` egress block entirely; RDS does not initiate outbound connections).

### Section: Custo Estimado

The table must have five rows (the template has four; FR-5.9 requires a second EBS row for RDS storage — this is intentional):

| Serviço | Tipo/Configuração | Custo estimado (USD/mês) |
|---|---|---|
| EC2 | `t3.medium`, Linux, On-Demand, 730h | USD 30.37 |
| RDS PostgreSQL | `db.t3.micro`, Single-AZ, 730h | USD 14.42 |
| Armazenamento EBS (EC2) | 20 GB gp3 | USD 1.60 |
| Armazenamento EBS (RDS) | 20 GB gp2 | USD 2.30 |
| Transferência de dados | ~10 GB saída | USD 0.90 |
| **Total estimado** | | **USD 49.59** |

The AWS Pricing Calculator link line must contain exactly:
```
<!-- TODO: substitua pelo link gerado em calculator.aws -->
```
...plus a human-readable instruction paragraph: visit `https://calculator.aws/`, add the services listed in the table with the same parameters (EC2 t3.medium Linux On-Demand 730h, RDS db.t3.micro PostgreSQL Single-AZ 730h, EBS gp3 20 GB, EBS gp2 20 GB, Data Transfer Out 10 GB, region us-east-1), click "Share" → "Save and share estimate", and paste the resulting URL in this document, replacing the `<!-- TODO: -->` placeholder.

This is the **only** `<!-- TODO: -->` that may remain in the file after implementation. `grep -c 'TODO' docs/architecture-design.md` must return exactly 1.

---

## Task 6 — README.md update

**Scope:** only two targeted additions to the existing "Infraestrutura AWS com Terraform" section. No other section is touched.

**Addition 1 — LabInstanceProfile note:** in the `compute` module row of the module table, change `LabRole` to `LabInstanceProfile` and add a note: "O nome real do perfil no AWS Learn Lab padrão é `LabInstanceProfile` (não `LabRole`). Confirme no console AWS (IAM → Instance Profiles) antes do `terraform apply`."

**Addition 2 — SSM + user_data note:** add a short callout paragraph after the module table, explaining that the `user_data.sh` script fetches the database password and Moodle admin password from SSM SecureString parameters at boot time (parameter names `/moodle-challenge/db_password` and `/moodle-challenge/moodle_admin_password`), and that the student must create these parameters before running `terraform apply`.

**What must not change:** all other sections, the structure of the module table, the Docker local section, the CI/CD section, the health check section, the test section.

---

## Validation approach

Each change maps to one or more testable assertions:

| Check | Command | Pass condition |
|---|---|---|
| LabInstanceProfile | `grep 'LabInstanceProfile' terraform/modules/compute/main.tf` | Match |
| hashFiles removed | `grep 'if:.*hashFiles' .github/workflows/terraform-validate.yml` | No match |
| --env-file added | `grep -- '--env-file docker/.env.example' .github/workflows/docker-lint.yml` | Match |
| Plan trigger | `grep 'workflow_dispatch' .github/workflows/terraform-plan.yml` | Match |
| Plan environment | `grep 'environment: AWS_ACCESS_KEY_ID' .github/workflows/terraform-plan.yml` | Match |
| Plan no apply | `grep 'terraform apply' .github/workflows/terraform-plan.yml` | No match |
| Plan no -out | `grep -- '-out=tfplan' .github/workflows/terraform-plan.yml` | No match |
| Plan AWS secrets | `grep 'AWS_SESSION_TOKEN' .github/workflows/terraform-plan.yml` | Match |
| Plan TF_VAR secrets | `grep 'TF_VAR_EC2_PUBLIC_KEY' .github/workflows/terraform-plan.yml` | Match |
| Plan detailed-exitcode | `grep 'detailed-exitcode' .github/workflows/terraform-plan.yml` | Match |
| Plan TODO preserved | `grep -c 'TODO' .github/workflows/terraform-plan.yml` | ≥ 1 |
| Arch doc tracked | `git ls-files docs/architecture-design.md` | Match |
| Arch doc TODOs | `grep -c 'TODO' docs/architecture-design.md` | Exactly 1 |
| Arch no old image | `grep 'img/diagrama.png' docs/architecture-design.md` | No match |
| Arch Mermaid block | `grep '^\`\`\`mermaid' docs/architecture-design.md` | Match |
| Arch sections | `grep '^## Visão Geral' docs/architecture-design.md` (×7) | All match |
| Terraform format | `terraform fmt -check -recursive` from `terraform/` | Exit 0 |
| Test suite | `pytest tests/ -v` | 0 failed, ≥ 66 passed |
| No private values | `git ls-files \| grep -E '\.(env\|tfvars\|pem\|key)$'` | No output (except `.env.example`) |

**Unit vs. integration testability:** all six changes are verifiable with static analysis (grep, YAML parse, pytest property tests) without running infrastructure. The workflow changes can be validated locally by parsing the YAML and checking structure. The architecture document can be validated by counting TODOs and checking Mermaid fences. The Terraform change requires `terraform fmt -check` and `terraform validate` which run without AWS credentials.

**Test suite impact:**
- `test_workflow_step_comments.py` will pick up the new `run:` steps in `terraform-plan.yml`. All new `run:` steps in this design have explicit `name:` fields: `Terraform Init`, `Terraform Plan`, `Exibir resumo do plano no GitHub Step Summary`.
- `test_todo_comments.py` scans only `docker/` and `terraform/`. `.github/workflows/` is not in scope, so the TODO count in `terraform-plan.yml` does not affect that test.
- `test_architecture_template_sections.py` checks `docs/architecture-design-template.md`, not `architecture-design.md`. Both files will have the required headings.
- `test_docs_exist.py` checks for `architecture-design-template.md` (among others) — not for `architecture-design.md`. The new file does not affect that test.

---

## Files to modify

| File | Change type |
|---|---|
| `terraform/modules/compute/main.tf` | Verify only (LabInstanceProfile already correct) |
| `.github/workflows/terraform-validate.yml` | Delete 2 lines (the `if:` line and its comment) |
| `.github/workflows/docker-lint.yml` | Edit 1 line (add `--env-file docker/.env.example`) |
| `.github/workflows/terraform-plan.yml` | Full replacement (keep header comment, replace body) |
| `docs/architecture-design.md` | New file created from template |
| `README.md` | 2 targeted additions in one section |

---

## Responses to Design Review Findings

### Finding 1 — HIGH: `environment: AWS_ACCESS_KEY_ID` missing from job
**Status: ADDRESSED.**
The design now explicitly requires `environment: AWS_ACCESS_KEY_ID` on the `terraform-plan` job. The header comment must document the environment name and the path to manage its secrets (Settings → Environments → AWS_ACCESS_KEY_ID → Environment secrets). This is reflected in the job structure section and the error handling table above.

### Finding 2 — HIGH: Exit code handling logic is fragile
**Status: ADDRESSED.**
The two-step `continue-on-error` approach has been replaced with single-step shell-level exit code capture (`set +e; terraform plan -detailed-exitcode; TF_EXIT=$?`). The `echo "exitcode=$TF_EXIT" >> $GITHUB_OUTPUT` line sets the output reliably before any `exit` call. This eliminates the separate `Verificar resultado do Terraform Plan` step and the dependency on `hashicorp/setup-terraform@v3` setting `outputs.exitcode` reliably for all failure modes.

### Finding 3 — MEDIUM: Architecture doc describes RDS SG egress as "blocked"
**Status: ADDRESSED.**
The Security Group RDS description now correctly states: "Egress: all traffic to `0.0.0.0/0` (unrestricted). RDS does not initiate external connections in practice, but the egress rule is open." The Escalabilidade section also notes that a production setup would remove this egress block entirely.

### Finding 4 — MEDIUM: "Verificar resultado" step name must be explicit in YAML block
**Status: ADDRESSED (moot).**
The two-step approach has been eliminated (Finding 2 resolution). The `Verificar resultado do Terraform Plan` step no longer exists. All remaining `run:` steps — `Terraform Init`, `Terraform Plan`, `Exibir resumo do plano no GitHub Step Summary` — are shown with explicit `name:` YAML keys in this design.

### Finding 5 — MEDIUM: Extra EBS (RDS) cost table row not explained
**Status: ADDRESSED.**
The design now explicitly states: "The template has four cost rows; FR-5.9 requires five — a second EBS row for RDS storage is an intentional addition required by the requirements."

### Finding 6 — NIT: "No route table association" is imprecise
**Status: ADDRESSED.**
All instances of "no route table association" in the design have been changed to: "The private subnets have no explicit route table association and fall back to the VPC's main route table, which has only the local (`10.0.0.0/16`) route — no path to the internet gateway."

### Finding 7 — NIT: Preservation constraint mixes run: and uses: step counts
**Status: ADDRESSED.**
The Task 2 preservation constraint now explicitly states: "Of the five steps, three use `run:` (`Terraform Init`, `Terraform Format Check`, `Terraform Validate`) and are checked by `test_workflow_step_comments.py`. The other two use `uses:` actions (`Checkout do repositório`, `Setup Terraform`) and are not tested by that check but must still be preserved."

### Finding 8 — NIT: Architecture document EC2 description omits the git clone dependency
**Status: ADDRESSED.**
The EC2 Instância section now states: "The `user_data.sh` script clones the repository (`https://github.com/NxcolasDev/implement_Moodle.git`) to obtain the `Dockerfile` and `entrypoint.sh` required for the Docker build. The repository must be publicly accessible at instance boot time." The Escalabilidade section also lists the git clone dependency as a current limitation.
