# Implementation Plan — Fase 3: CI/CD + Documentação de Arquitetura (T3.1–T3.3 + T4.1–T4.4)

> **Source:** `02-design.md` (Revision 2, APPROVED). Every item below maps directly to a task in that document. No architectural decisions are deferred.

---

- [ ] 1. **Verify `LabInstanceProfile` in `terraform/modules/compute/main.tf`**

      Read line 29 (the `data "aws_iam_instance_profile"` block's `name =` argument). The student already corrected it. Confirm the value is `"LabInstanceProfile"`. If it still reads `"LabRole"`, apply the one-line substitution. No other change to the file is permitted.

      Files: `terraform/modules/compute/main.tf`

      Verify: `cd terraform && terraform fmt -check -recursive` from the repo root — exits 0 with no output.

---

- [ ] 2. **Remove the `if: hashFiles(...)` line from `terraform-validate.yml`**

      Delete the two-line block:
      ```
          # Só executa se o arquivo terraform/versions.tf existir, pois os alunos
          # precisam criar o diretório terraform/ como parte do desafio.
          if: ${{ hashFiles('terraform/versions.tf') != '' }}
      ```
      The job becomes unconditional. All five `name:` fields and all inline `# TODO:` comments in the existing steps must be preserved verbatim. The `on:` trigger block must not change.

      Files: `.github/workflows/terraform-validate.yml`

      Verify: `python -m pytest tests/ -v --tb=short -k "workflow"` — all workflow step tests pass; additionally confirm with `python -c "import yaml,sys; d=yaml.safe_load(open('.github/workflows/terraform-validate.yml')); sys.exit(0 if 'if' not in d['jobs']['terraform-validate'] else 1)"` exits 0.

---

- [ ] 3. **Add `--env-file docker/.env.example` to `docker-lint.yml`**

      In the step named `Validar docker-compose.yml`, change the `run:` command from:
      ```
      docker compose -f docker/docker-compose.yml config --quiet
      ```
      to:
      ```
      docker compose -f docker/docker-compose.yml --env-file docker/.env.example config --quiet
      ```
      Preserve the step's `name:` field and both `# TODO:` inline comments verbatim. The `on:` trigger must not change.

      Files: `.github/workflows/docker-lint.yml`

      Verify: `python -m pytest tests/ -v --tb=short -k "workflow"` passes; additionally `python -c "import yaml; s=yaml.safe_load(open('.github/workflows/docker-lint.yml')); steps=[st for st in s['jobs']['docker-lint']['steps'] if st.get('name')=='Validar docker-compose.yml']; sys.exit(0 if '--env-file docker/.env.example' in steps[0]['run'] else 1)"` exits 0.

---

- [ ] 4. **Replace stub with complete `terraform-plan.yml`**

      Rewrite `.github/workflows/terraform-plan.yml` in full. The resulting file must contain:

      - The existing multi-line header comment block (preserve all existing `# TODO:` markers in the header), updated to document:
        - GitHub Environment name: `AWS_ACCESS_KEY_ID`
        - Path: Settings → Environments → AWS_ACCESS_KEY_ID → Environment secrets
        - All seven secrets: `AWS_ACCESS_KEY_ID`, `AWS_SECRET_ACCESS_KEY`, `AWS_SESSION_TOKEN`, `TF_VAR_EC2_PUBLIC_KEY`, `TF_VAR_DB_USERNAME`, `TF_VAR_DB_PASSWORD`, `TF_VAR_SSH_ALLOWED_CIDR`
        - Expiration warning (~4 hours)
        - Backend-local limitation (CI runner has no existing state)
      - `on: workflow_dispatch` (no push/PR triggers)
      - One job: `terraform-plan`, `name: Terraform Plan`, `runs-on: ubuntu-latest`, `environment: AWS_ACCESS_KEY_ID` (no `if:`)
      - Six steps in this order, each with the `name:` shown:
        1. `Checkout do repositório` — `uses: actions/checkout@v4`
        2. `Configurar credenciais AWS` — `uses: aws-actions/configure-aws-credentials@v4` with `aws-access-key-id`, `aws-secret-access-key`, `aws-session-token`, `aws-region: us-east-1`
        3. `Setup Terraform` — `uses: hashicorp/setup-terraform@v3`
        4. `Terraform Init` — `run: terraform init -backend=false`, `working-directory: terraform`
        5. `Terraform Plan` — `id: plan`, `run:` with `set +e; terraform plan -detailed-exitcode; TF_EXIT=$?; echo "exitcode=$TF_EXIT" >> $GITHUB_OUTPUT; if [ $TF_EXIT -eq 1 ]; then exit 1; fi`, `working-directory: terraform`, `env:` block with all four `TF_VAR_*` secrets. Contains one `# TODO:` comment inside the run block.
        6. `Exibir resumo do plano no GitHub Step Summary` — `if: always()`, `run:` writing to `$GITHUB_STEP_SUMMARY`
      - Must NOT contain: `-out=tfplan`, `terraform apply`, `on: {}`, `if: false`

      Files: `.github/workflows/terraform-plan.yml`

      Verify: `python -m pytest tests/ --tb=short -q` — 0 failed, ≥ 66 passed. Additionally confirm:
      - `python -c "import yaml; d=yaml.safe_load(open('.github/workflows/terraform-plan.yml')); assert 'workflow_dispatch' in d['on'], 'missing trigger'"` exits 0
      - `python -c "import yaml; d=yaml.safe_load(open('.github/workflows/terraform-plan.yml')); j=d['jobs']['terraform-plan']; assert j.get('environment')=='AWS_ACCESS_KEY_ID'"` exits 0
      - File content does not contain the string `terraform apply` or `-out=tfplan`

---

- [ ] 5. **Create `docs/architecture-design.md` from the template**

      Create the new file at `docs/architecture-design.md`. Copy the template's seven section headings verbatim (they are verified by grep checks): `## Visão Geral`, `## Diagrama de Arquitetura`, `## Decisões de Design`, `## Componentes`, `## Segurança`, `## Escalabilidade`, `## Custo Estimado`. Replace every `<!-- TODO: -->` block with the content specified in design Task 5, with these constraints:

      - **Visão Geral:** four paragraphs as specified in the design.
      - **Diagrama de Arquitetura:** replace `![Diagrama Exemplo](img/diagrama.png)` and all surrounding `<!-- TODO: -->` comments with the Mermaid fenced block specified in the design (`graph TD` with all 11 nodes and edges). The string `img/diagrama.png` must not appear anywhere in the file.
      - **Decisões de Design:** fill the table with the six rows specified in the design; change `LabRole via data source` to `LabInstanceProfile via data source` in the row's choice column.
      - **Componentes:** fill each subsection (VPC, Subnets, Internet Gateway e Route Table, Security Group — EC2, Security Group — RDS, Instância EC2, RDS PostgreSQL) with the content specified in the design.
      - **Segurança:** seven numbered controls as specified in the design.
      - **Escalabilidade:** two subsections (current limitations and production scaling) as specified in the design.
      - **Custo Estimado:** five-row table (EC2, RDS, EBS EC2, EBS RDS, Transferência) plus a `<!-- TODO: substitua pelo link gerado em calculator.aws -->` placeholder (this is the **only** `<!-- TODO: -->` that may remain).

      Files: `docs/architecture-design.md` (new file, tracked by git)

      Verify:
      - `python -m pytest tests/ --tb=short -q` — 0 failed, ≥ 66 passed
      - `python -c "content=open('docs/architecture-design.md').read(); assert content.count('TODO') == 1, f'Expected 1 TODO, got {content.count(chr(84)+chr(79)+chr(68)+chr(79))}'"` exits 0
      - `python -c "assert '\`\`\`mermaid' in open('docs/architecture-design.md').read()"` exits 0
      - `python -c "assert 'img/diagrama.png' not in open('docs/architecture-design.md').read()"` exits 0

---

- [ ] 6. **Update README.md with two targeted additions**

      In the "Infraestrutura AWS com Terraform" section, make exactly two changes:

      1. In the `compute` module row of the module table, change `LabRole` to `LabInstanceProfile` and add a note: "O nome real do perfil no AWS Learn Lab padrão é `LabInstanceProfile` (não `LabRole`). Confirme no console AWS (IAM → Instance Profiles) antes do `terraform apply`."
      2. After the module table, add a short callout paragraph explaining that `user_data.sh` fetches the database password and Moodle admin password from SSM SecureString parameters at boot time (parameter names `/moodle-challenge/db_password` and `/moodle-challenge/moodle_admin_password`), and that these parameters must be created before running `terraform apply`.

      No other sections are touched. The Docker local section, CI/CD section, health check section, test section, and all other content must remain unchanged.

      Files: `README.md`

      Verify: `python -m pytest tests/ --tb=short -q` — 0 failed, ≥ 66 passed.

---

## Digest

### Files touched

| File | Block / signature | Test covering it | Pre-change state verified |
|---|---|---|---|
| `terraform/modules/compute/main.tf` | `data "aws_iam_instance_profile" "lab_role"` block at line 28–30 | `test_terraform_module_structure.py` | `name = "LabInstanceProfile"` already set — verify only |
| `.github/workflows/terraform-validate.yml` | `jobs.terraform-validate.if` line (remove) and its preceding comment line | `test_workflow_step_comments.py` | `if: ${{ hashFiles('terraform/versions.tf') != '' }}` present on 2 lines |
| `.github/workflows/docker-lint.yml` | `jobs.docker-lint.steps[2].run` (step named `Validar docker-compose.yml`) | `test_workflow_step_comments.py` | `docker compose -f docker/docker-compose.yml config --quiet` present |
| `.github/workflows/terraform-plan.yml` | Full file — replace stub with implementation | `test_workflow_step_comments.py`, `test_todo_comments.py` (not in scope but step names must have `name:`) | `on: {}`, `if: false` stub present |
| `docs/architecture-design.md` | New file — all seven required sections | `test_architecture_template_sections.py` checks template only; grep checks target new file | Does not exist yet |
| `README.md` | "Infraestrutura AWS com Terraform" section — `compute` row and paragraph after table | `test_docs_exist.py` (README itself not checked but no test should break) | `LabRole` present in compute row; no SSM callout paragraph |

### Build and test commands (verified)

- **Test suite:** `python -m pytest tests/ -v` from repo root — baseline is **66 passed, 0 failed** (confirmed by running `python -m pytest tests/ --tb=no -q` → `66 passed in 10.72s`)
- **Terraform format:** `cd terraform && terraform fmt -check -recursive` — exits 0 (no changes needed after item 1)
- **No new tools or dependencies** introduced by any change
