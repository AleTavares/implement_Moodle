# Requirements — Fase 3: CI/CD + Documentação de Arquitetura (T3.1–T3.3 + T4.1–T4.4)

## Assumptions

- `terraform/modules/compute/main.tf` already references `LabInstanceProfile` locally (confirmed by the student). The implementation step must verify the file content and correct it if the value is still `LabRole`.
- `pytest tests/ -v` currently passes 66+ tests with 0 failures. Any change made must not break existing tests, including `test_todo_comments.py` (which requires `# TODO:` to remain in every tracked `.tf`, `.yml`, `.sh`, and `.env.example` config file) and `test_workflow_step_comments.py` (which requires every `run:` step in every workflow to have a non-empty `name:` field).
- `terraform fmt -check -recursive` passes on all tracked `.tf` files. The student's `terraform.tfvars` is not tracked by Git.
- The `docs/architecture-design-template.md` file is the authoritative template source. The required section headings tested by `test_architecture_template_sections.py` must all appear in the produced `docs/architecture-design.md`.
- `docs/architecture-design.md` does not yet exist in the repository.
- The AWS Pricing Calculator shared link is a manual student action and cannot be generated programmatically; a placeholder comment and instructions must be left in the document.
- T2.7, T2.8, and T3.4 remain pending human action (apply, cloud-init validation, public URL) and are out of scope for this delivery.

---

## Summary

This delivery closes six concrete gaps in the repository:

1. **Data source correction** — confirm or fix `LabInstanceProfile` in `terraform/modules/compute/main.tf`.
2. **`terraform-validate.yml` fix** — remove the `if: hashFiles(...)` job condition that causes the job to be silently skipped.
3. **`docker-lint.yml` fix** — pass `docker/.env.example` explicitly to `docker compose config --quiet` so variable interpolation does not fail on the CI runner.
4. **`terraform-plan.yml` implementation** — replace the non-functional stub with a complete `workflow_dispatch` pipeline that authenticates to AWS, runs `terraform init -backend=false`, and runs `terraform plan` with all sensitive inputs via `TF_VAR_*` secrets.
5. **Architecture document** — produce `docs/architecture-design.md` from the template with every `<!-- TODO: -->` replaced by real content, including a Mermaid diagram, and a single placeholder for the Pricing Calculator link.
6. **README update** — update only the sections affected by the LabInstanceProfile correction and SSM credential strategy.

---

## Functional Requirements

### FR-1 — LabInstanceProfile data source

**File:** `terraform/modules/compute/main.tf`

- FR-1.1: The `data "aws_iam_instance_profile"` block must have `name = "LabInstanceProfile"` (not `"LabRole"`).
- FR-1.2: No other change to `compute/main.tf` is permitted beyond this name correction.
- FR-1.3: The file must pass `terraform fmt -check` after any edit.

### FR-2 — `terraform-validate.yml` correction

**File:** `.github/workflows/terraform-validate.yml`

- FR-2.1: The `if:` condition `${{ hashFiles('terraform/versions.tf') != '' }}` must be removed from the `terraform-validate` job entirely.
- FR-2.2: The `on:` trigger must remain unchanged: `push` and `pull_request` targeting `main` with `paths: terraform/**`.
- FR-2.3: All existing step `name:` fields and inline comments in steps must be preserved verbatim (required by `test_workflow_step_comments.py`).
- FR-2.4: The resulting job must execute unconditionally whenever the path filter matches; if `terraform/versions.tf` is absent, `terraform init` will fail with a clear error message rather than a silent skip.

### FR-3 — `docker-lint.yml` correction

**File:** `.github/workflows/docker-lint.yml`

- FR-3.1: The step named `Validar docker-compose.yml` must be changed from:
  ```
  docker compose -f docker/docker-compose.yml config --quiet
  ```
  to:
  ```
  docker compose -f docker/docker-compose.yml --env-file docker/.env.example config --quiet
  ```
- FR-3.2: No real credentials or secret values may appear in the workflow file. Only `docker/.env.example` (which contains demonstration values) is used.
- FR-3.3: The `on:` trigger must remain unchanged: `push` and `pull_request` with `paths: docker/**`.
- FR-3.4: All existing step `name:` fields and inline comments must be preserved verbatim.

### FR-4 — `terraform-plan.yml` implementation

**File:** `.github/workflows/terraform-plan.yml`

- FR-4.1: The file must replace the entire existing stub content.
- FR-4.2: The `on:` trigger must be `workflow_dispatch` only. No `push` or `pull_request` triggers.
- FR-4.3: There must be a single job (suggested name: `terraform-plan`) with `runs-on: ubuntu-latest`.
- FR-4.4: The job must **not** include an `if: false` or `on: {}` guard.
- FR-4.5: The job must include exactly the following steps, in order:
  1. **Checkout** — `actions/checkout@v4`
  2. **Configure AWS credentials** — `aws-actions/configure-aws-credentials@v4` with `aws-access-key-id`, `aws-secret-access-key`, `aws-session-token` (all from GitHub secrets), and `aws-region: us-east-1`
  3. **Setup Terraform** — `hashicorp/setup-terraform@v3`
  4. **Terraform Init** — `terraform init -backend=false`, `working-directory: terraform`
  5. **Terraform Plan** — `terraform plan -detailed-exitcode`, `working-directory: terraform`, with the following environment variables set:
     - `TF_VAR_ec2_public_key: ${{ secrets.TF_VAR_EC2_PUBLIC_KEY }}`
     - `TF_VAR_db_username: ${{ secrets.TF_VAR_DB_USERNAME }}`
     - `TF_VAR_db_password: ${{ secrets.TF_VAR_DB_PASSWORD }}`
     - `TF_VAR_ssh_allowed_cidr: ${{ secrets.TF_VAR_SSH_ALLOWED_CIDR }}`
  6. **(Optional)** Step that appends a plain-text plan summary to `$GITHUB_STEP_SUMMARY`.
- FR-4.6: `-detailed-exitcode` exit code 2 (changes planned) must be treated as success. Exit code 1 must be treated as an error. The implementation must handle this explicitly (e.g., via `continue-on-error` on the plan step combined with an explicit exit code check, or via shell logic).
- FR-4.7: Neither `-out=tfplan` nor `terraform apply` may appear anywhere in the file.
- FR-4.8: Every `run:` step must have a non-empty `name:` field (required by `test_workflow_step_comments.py`).
- FR-4.9: The file must retain at least one `# TODO:` comment (required by `test_todo_comments.py` for `.yml` files in `.github/workflows/` — note: this test only scans `docker/` and `terraform/` directories, so this requirement applies if and only if the test's `_CONFIG_DIRS` includes `.github/`). Regardless, the stub file currently contains `# TODO:` orientation comments that document required secrets and explain the backend-local limitation; these comments must be preserved or carried forward to the implemented file.

  > **Clarification on `test_todo_comments.py`:** The test scans `docker/` and `terraform/` only. Workflow files under `.github/workflows/` are not in scope for that test. However, the task prompt explicitly requires `grep -c 'TODO' .github/workflows/terraform-plan.yml >= 1`, so at least one `# TODO:` orientation comment must remain in the implemented file to satisfy the acceptance check.

- FR-4.10: The header comment block must document:
  - All seven required GitHub secrets: `AWS_ACCESS_KEY_ID`, `AWS_SECRET_ACCESS_KEY`, `AWS_SESSION_TOKEN`, `TF_VAR_EC2_PUBLIC_KEY`, `TF_VAR_DB_USERNAME`, `TF_VAR_DB_PASSWORD`, `TF_VAR_SSH_ALLOWED_CIDR`.
  - Explanation that credentials expire in ~4 hours and must be refreshed before each manual run.
  - Explanation that with a local backend the CI runner has no existing state, so the plan will show all resources as "to create" even if they already exist in AWS.

### FR-5 — `docs/architecture-design.md`

**Source:** `docs/architecture-design-template.md`  
**Destination:** `docs/architecture-design.md` (new file, tracked by Git)

- FR-5.1: The file must contain all seven required section headings from the template, verbatim, as standalone lines (required by `test_architecture_template_sections.py`):
  - `## Visão Geral`
  - `## Diagrama de Arquitetura`
  - `## Decisões de Design`
  - `## Componentes`
  - `## Segurança`
  - `## Escalabilidade`
  - `## Custo Estimado`
- FR-5.2: Every `<!-- TODO: -->` block in the template must be replaced with real content, with exactly one exception: the AWS Pricing Calculator link line, which must contain a placeholder comment `<!-- TODO: substitua pelo link gerado em calculator.aws -->` and clear human-readable instructions on how to generate the link manually.
- FR-5.3: The **Visão Geral** section must contain 2–4 paragraphs describing: Moodle 4.1 + PHP 8.1 + PostgreSQL 15; EC2 t3.medium + RDS db.t3.micro; Terraform-managed infrastructure; region us-east-1; AWS Learn Lab constraints.
- FR-5.4: The **Diagrama de Arquitetura** section must replace the `![Diagrama Exemplo](img/diagrama.png)` reference with a Mermaid diagram block. The diagram must include all of the following nodes and relationships:
  - VPC `10.0.0.0/16`
  - Subnet pública `10.0.1.0/24` (us-east-1a)
  - Subnet privada `10.0.2.0/24` (us-east-1a)
  - Subnet privada `10.0.3.0/24` (us-east-1b)
  - Internet Gateway
  - Route table pública
  - EC2 `t3.medium`
  - RDS `db.t3.micro` PostgreSQL 15
  - SG EC2 (portas 80 e 22)
  - SG RDS (porta 5432, origem SG EC2)
  - Flow: Internet → IGW → EC2 → RDS
- FR-5.5: The **Decisões de Design** table must have all rows filled with specific technical justifications (not the template placeholder text). Rows must cover: EC2 type, RDS engine, RDS class, AMI, network topology, and IAM access.
- FR-5.6: The **Componentes** section must describe each provisioned resource with real parameters: VPC CIDR, subnet CIDRs and AZs, IGW, route table, SG EC2 rules, SG RDS rule, EC2 (type, AMI, IMDSv2, volume gp3), and RDS (engine version, class, storage size/type, `publicly_accessible = false`, encryption).
- FR-5.7: The **Segurança** section must describe all of: RDS in private subnet, SG RDS origin restricted to SG EC2, IMDSv2 required (`http_tokens = "required"`), credentials via SSM SecureString, `ssh_allowed_cidr` restricted to a /32, `publicly_accessible = false`, and root volume encryption.
- FR-5.8: The **Escalabilidade** section must describe current Learn Lab limitations and what would change in production (ALB, Auto Scaling, Multi-AZ RDS, EFS for moodledata, TLS/ACM).
- FR-5.9: The **Custo Estimado** table must be filled with the following approximate values for us-east-1 On-Demand:
  - EC2 t3.medium Linux 730h ≈ USD 30.37/mês
  - RDS db.t3.micro PostgreSQL Single-AZ 730h ≈ USD 14.42/mês
  - EBS gp3 20 GB EC2 ≈ USD 1.60/mês
  - EBS gp2 20 GB RDS ≈ USD 2.30/mês
  - Transferência de dados 10 GB ≈ USD 0.90/mês
  - Total estimado ≈ USD 49.59/mês
- FR-5.10: The document must not contain the string `img/diagrama.png` (the template placeholder image reference must be removed).

### FR-6 — README update

**File:** `README.md`

- FR-6.1: In the section "Infraestrutura AWS com Terraform", the mention of `LabRole` for the IAM instance profile must be updated to note that the actual instance profile name in the standard Learn Lab environment is `LabInstanceProfile`, and that the student should confirm this in the AWS Console before running `terraform apply`.
- FR-6.2: A note must be added referencing the `user_data.sh` bootstrap and SSM SecureString as the credential delivery mechanism.
- FR-6.3: No sections other than those directly affected by the LabInstanceProfile correction and SSM credential note may be rewritten or reformatted.

---

## Non-Functional Requirements

- **NFR-1 Security:** No real passwords, private IP addresses (/32), private keys, or account ARNs may appear in any tracked file.
- **NFR-2 Test suite:** `pytest tests/ -v` must pass with 0 failures and 66+ tests after all changes.
- **NFR-3 Formatting:** `terraform fmt -check -recursive` from `terraform/` must exit 0 after any changes to `.tf` files.
- **NFR-4 Idempotence:** Every workflow file must remain valid YAML after editing. The plan step must not produce side effects (no apply, no state changes, no published plan artifacts containing sensitive data).

---

## Acceptance Criteria

1. `grep 'name = "LabInstanceProfile"' terraform/modules/compute/main.tf` returns a match.
2. `grep 'if:.*hashFiles' .github/workflows/terraform-validate.yml` returns no match (the condition is gone).
3. `grep -- '--env-file docker/.env.example' .github/workflows/docker-lint.yml` returns a match in the `Validar docker-compose.yml` step.
4. `.github/workflows/terraform-plan.yml` has `on:\n  workflow_dispatch:` and does **not** contain `on: {}` or `if: false`.
5. `.github/workflows/terraform-plan.yml` references all three AWS credential secrets: `secrets.AWS_ACCESS_KEY_ID`, `secrets.AWS_SECRET_ACCESS_KEY`, `secrets.AWS_SESSION_TOKEN`.
6. `.github/workflows/terraform-plan.yml` references all four `TF_VAR_*` secrets: `TF_VAR_EC2_PUBLIC_KEY`, `TF_VAR_DB_USERNAME`, `TF_VAR_DB_PASSWORD`, `TF_VAR_SSH_ALLOWED_CIDR`.
7. `.github/workflows/terraform-plan.yml` does **not** contain `-out=tfplan` or `terraform apply`.
8. `.github/workflows/terraform-plan.yml` contains `-detailed-exitcode` and logic to treat exit code 2 as success.
9. `grep -c 'TODO' .github/workflows/terraform-plan.yml` returns ≥ 1.
10. `git ls-files docs/architecture-design.md` returns a match (file is tracked).
11. `grep -c 'TODO' docs/architecture-design.md` returns exactly 1 (only the Pricing Calculator placeholder).
12. `docs/architecture-design.md` contains a fenced `mermaid` code block.
13. `docs/architecture-design.md` does not contain the string `img/diagrama.png`.
14. All seven required section headings (`## Visão Geral`, `## Diagrama de Arquitetura`, `## Decisões de Design`, `## Componentes`, `## Segurança`, `## Escalabilidade`, `## Custo Estimado`) appear as lines in `docs/architecture-design.md`.
15. `pytest tests/ -v` reports 0 failed tests and ≥ 66 passed tests.
16. `terraform fmt -check -recursive` from `terraform/` exits 0.
17. `git ls-files | grep -E '\.(env|tfvars|pem|key)$'` returns no output (except `.env.example`).
18. No real password, private key, account ARN, or /32 IP address appears in any tracked file.

---

## Out of Scope

The following items are explicitly excluded from this delivery and must not be implemented:

- **T2.7** — `terraform apply`, EC2 bootstrap validation, cloud-init verification, Moodle login via public DNS. Requires a live Learn Lab session and human action.
- **T2.8** — RDS accessibility test from inside and outside the EC2. Requires a running EC2 instance.
- **T3.4** — `health-check.yml` manual execution with a real public URL. Requires T2.7 to be complete.
- **T4.4** — Generating and inserting the AWS Pricing Calculator shared link. Requires the student to visit `calculator.aws`, configure the estimate manually, and copy the generated link. Only the placeholder comment and instructions are delivered.
- **GitHub Secrets configuration** — Configuring `AWS_ACCESS_KEY_ID`, `AWS_SECRET_ACCESS_KEY`, `AWS_SESSION_TOKEN`, and all `TF_VAR_*` secrets in the GitHub repository. This is a human action in the GitHub Settings UI.
- **`terraform apply`** in CI — explicitly prohibited; the plan workflow must not apply changes.
- **Route 53, ACM, CloudFront, NAT Gateway, IAM role/user creation** — blocked by Learn Lab constraints and not part of this architecture.
- **Upgrading Moodle, PHP, or PostgreSQL versions** — test suite pins to specific versions; changes would require professor authorization.
