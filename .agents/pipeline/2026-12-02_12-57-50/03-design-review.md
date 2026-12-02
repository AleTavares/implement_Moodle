# Design Review — Fase 3: CI/CD + Documentação de Arquitetura (T3.1–T3.3 + T4.1–T4.4)

**Review of:** `02-design.md` Revision 2  
**Prior review:** this same file, first pass (8 findings — 2 HIGH, 3 MEDIUM, 3 NIT — CHANGES_REQUESTED)  
**Source verified:** actual files in `c:\Users\nicol\implement_Moodle`  
**Verdict:** APPROVED

---

## Prior Findings Re-Check

### Finding 1 — HIGH: `environment: AWS_ACCESS_KEY_ID` missing from job
**Status: CLOSED.**  
Revision 2 adds `environment: AWS_ACCESS_KEY_ID` explicitly to the `terraform-plan` job and documents the environment name and the path (`Settings → Environments → AWS_ACCESS_KEY_ID → Environment secrets`) in the header comment block. The validation table also adds `grep 'environment: AWS_ACCESS_KEY_ID' .github/workflows/terraform-plan.yml` as an explicit acceptance check. Fully resolved.

### Finding 2 — HIGH: Exit code handling logic is fragile
**Status: CLOSED.**  
Revision 2 replaces the two-step `continue-on-error` approach with single-step shell-level exit code capture (`set +e; terraform plan -detailed-exitcode; TF_EXIT=$?; echo "exitcode=$TF_EXIT" >> $GITHUB_OUTPUT`). The `$GITHUB_OUTPUT` write happens before any `exit` call, so `steps.plan.outputs.exitcode` is reliably set for all three exit codes. The separate `Verificar resultado` step and its `steps.plan.outputs.exitcode` string-comparison dependency are gone. Fully resolved.

### Finding 3 — MEDIUM: Architecture doc describes RDS SG egress as "blocked"
**Status: CLOSED.**  
Revision 2 now reads: "Egress: all traffic to `0.0.0.0/0` (unrestricted). RDS does not initiate external connections in practice, but the egress rule is open." This matches what `terraform/modules/networking/main.tf` actually provisions (confirmed: lines 151–157 have `cidr_blocks = ["0.0.0.0/0"]`). The Escalabilidade section also notes that a production setup would remove this egress block. Fully resolved.

### Finding 4 — MEDIUM: "Verificar resultado" step name must be explicit in YAML block
**Status: CLOSED (moot).**  
Revision 2 eliminates the `Verificar resultado do Terraform Plan` step entirely (absorbed into the single plan step). This finding no longer applies. All remaining `run:` steps — `Terraform Init`, `Terraform Plan`, `Exibir resumo do plano no GitHub Step Summary` — have explicit `name:` YAML keys shown in the design. Fully resolved.

### Finding 5 — MEDIUM: Extra EBS (RDS) cost table row not explained
**Status: CLOSED.**  
Revision 2 states explicitly: "The template has four cost rows; FR-5.9 requires five — a second EBS row for RDS storage (`EBS gp2 20 GB RDS — USD 2.30`) is an intentional addition required by the requirements, not a template deviation." Fully resolved.

### Finding 6 — NIT: "No route table association" is imprecise
**Status: CLOSED.**  
Revision 2 now reads: "The private subnets have no explicit route table association and fall back to the VPC's main route table, which has only the local (`10.0.0.0/16`) route — no path to the internet gateway." Matches the fix requested. Fully resolved.

### Finding 7 — NIT: Preservation constraint mixes run: and uses: step counts
**Status: CLOSED.**  
Revision 2 now reads: "Of the five steps, three use `run:` (`Terraform Init`, `Terraform Format Check`, `Terraform Validate`) and are checked by `test_workflow_step_comments.py`. The other two use `uses:` actions (`Checkout do repositório`, `Setup Terraform`) and are not tested by that check but must still be preserved." Fully resolved.

### Finding 8 — NIT: Architecture document EC2 description omits the git clone dependency
**Status: CLOSED.**  
Revision 2 adds to the EC2 Instância description: "The `user_data.sh` script clones the repository (`https://github.com/NxcolasDev/implement_Moodle.git`) to obtain the `Dockerfile` and `entrypoint.sh` required for the Docker build. The repository must be publicly accessible at instance boot time." Also added to the Escalabilidade section. Fully resolved.

---

## New Findings

### Finding 1 — NIT: Environment name `AWS_ACCESS_KEY_ID` is unverifiable from source; design presents it as confirmed fact without citing evidence

**Where:** Task 4, "Environment declaration" section.

**Problem:** The design states: "This is a confirmed architectural fact (see Finding 1 from the design review): the environment name is exactly `AWS_ACCESS_KEY_ID` as the student configured it." The prior review's Finding 1 stated the environment name based on the design's own claim — it did not independently verify it against any source file, because GitHub Environment configuration lives in GitHub Settings (the UI), not in the repository. No tracked file in the repository contains the environment name. The user's chat messages (message 3) confirm SSM access and SSH/Terraform CLI availability but do not name a GitHub Environment.

This creates a documentation loop: the revision cites the prior review as confirmation, but the prior review cited the design as the source. If the student actually created the environment under a different name, `environment: AWS_ACCESS_KEY_ID` on the job would fail silently (all `${{ secrets.* }}` would evaluate to empty strings — the same symptom as before the fix).

**Concrete fix:** Add a one-sentence note in the design acknowledging this is an external configuration fact that cannot be verified from source: "The environment name `AWS_ACCESS_KEY_ID` was stated by the student in the project context. The implementer must verify the actual environment name in GitHub Settings → Environments before writing this value."  
Alternatively, add a validation step to the final acceptance list: `gh api repos/{owner}/{repo}/environments` to list environments, confirming `AWS_ACCESS_KEY_ID` exists.

---

## Verified Assumptions

1. **`LabInstanceProfile` is correct in `compute/main.tf`.** Confirmed: `data "aws_iam_instance_profile" "lab_role"` block at line 29 reads `name = "LabInstanceProfile"`. No change needed.

2. **`terraform-validate.yml` still has the `hashFiles(...)` condition.** Confirmed: line 25 reads `if: ${{ hashFiles('terraform/versions.tf') != '' }}`. The fix (delete the `if:` line) is still needed.

3. **`docker-lint.yml` Validar step is still missing `--env-file`.** Confirmed: current command is `docker compose -f docker/docker-compose.yml config --quiet`. No `--env-file` flag present.

4. **`docker-compose.yml` interpolates exactly these six variables:** `POSTGRES_DB`, `POSTGRES_USER`, `POSTGRES_PASSWORD`, `MOODLE_USERNAME`, `MOODLE_PASSWORD`, `MOODLE_SITE_NAME`. Confirmed by scanning all `${VAR}` occurrences in the file. `MOODLE_WWWROOT` is hardcoded as `http://localhost:8080` (not interpolated).

5. **`docker/.env.example` defines all six interpolated variables.** Confirmed: `POSTGRES_DB=moodle`, `POSTGRES_USER=moodle`, `POSTGRES_PASSWORD=changeme_strong_password`, `MOODLE_USERNAME=admin`, `MOODLE_PASSWORD=Admin1234!`, `MOODLE_SITE_NAME=Moodle Challenge` — all present with demonstration values. No real credentials.

6. **`docs/architecture-design.md` does not yet exist.** Confirmed: not present in the repository.

7. **`test_todo_comments.py` scans only `docker/` and `terraform/`.** Confirmed: `_CONFIG_DIRS` is `[docker/, terraform/]`. `.github/workflows/` is not in scope.

8. **`test_architecture_template_sections.py` checks `docs/architecture-design-template.md`, not `architecture-design.md`.** Confirmed: `TEMPLATE_PATH = REPO_ROOT / "docs" / "architecture-design-template.md"`.

9. **`test_docs_exist.py` does not check for `architecture-design.md`.** Confirmed: `REQUIRED_DOCS` lists `architecture-design-template.md` but not `architecture-design.md`. The new file will not break this test.

10. **Template has all seven required section headings.** Confirmed by reading `docs/architecture-design-template.md`: `## Visão Geral`, `## Diagrama de Arquitetura`, `## Decisões de Design`, `## Componentes`, `## Segurança`, `## Escalabilidade`, `## Custo Estimado` are all present as standalone lines.

11. **`terraform-plan.yml` stub still has `on: {}` and `if: false`.** Confirmed: file has `on: {}` as the trigger and a job with `if: false`. The design's replacement is still necessary.

12. **RDS module uses `storage_type = "gp2"`.** Confirmed: `terraform/modules/database/main.tf` line 16 sets `storage_type = "gp2"`.

13. **RDS SG egress is unrestricted (`0.0.0.0/0`).** Confirmed: `terraform/modules/networking/main.tf` lines 151–157 have an egress block with `cidr_blocks = ["0.0.0.0/0"]`. The description comment says "Egresso bloqueado" but the HCL rule allows all outbound — the design's Revision 2 now accurately describes this as unrestricted.

14. **`test_workflow_step_comments.py` collects `run:` steps from all workflow YAML files** including the current stub `terraform-plan.yml`. The stub's one `run:` step (`Placeholder`) has `name: Placeholder`, so the test currently passes. After replacement, all three new `run:` steps in the design have explicit `name:` fields.

15. **`README.md` has `LabRole` in the compute module row.** Confirmed: line 134 reads `IAM instance profile \`LabRole\` via **data source**`. Task 6 must update this.

16. **`user_data.sh` uses `git clone` as the primary mechanism for obtaining Dockerfile.** Confirmed by reading the first 50 lines: `dnf install -y docker git` and `curl` for Compose plugin are present; the git clone step follows. The repository must be publicly accessible.

17. **The `# TODO:` comment in the plan step body** (`# TODO: com backend local, o runner não tem o state do apply do aluno`) satisfies acceptance criterion AC-9 (`grep -c 'TODO' .github/workflows/terraform-plan.yml >= 1`). Confirmed by design: the comment is explicitly shown inside the plan step's `run:` block.

---

## Unverified / Wrong Assumptions

1. **UNVERIFIED — GitHub Environment name is `AWS_ACCESS_KEY_ID`.** The design asserts this as confirmed from the prior review, but the prior review also derived it only from the design. No tracked file in the repository contains the environment name. The student configured this in GitHub Settings (the UI). This is the basis of new Finding 1 (NIT). The fix (add a documentation note) does not block implementation.

---

## Summary

| # | Status | Severity | Topic |
|---|---|---|---|
| Prior 1 | CLOSED | HIGH | `environment: AWS_ACCESS_KEY_ID` added to job |
| Prior 2 | CLOSED | HIGH | Exit code handling replaced with shell-level capture |
| Prior 3 | CLOSED | MEDIUM | RDS SG egress accurately described as unrestricted |
| Prior 4 | CLOSED | MEDIUM | "Verificar resultado" step eliminated (moot) |
| Prior 5 | CLOSED | MEDIUM | Extra EBS row documented as intentional |
| Prior 6 | CLOSED | NIT | Private subnet routing mechanism clarified |
| Prior 7 | CLOSED | NIT | Preservation constraint clarified for run: vs uses: steps |
| Prior 8 | CLOSED | NIT | Git clone dependency documented in EC2 description |
| New 1 | — | NIT | GitHub Environment name cited as confirmed without independent evidence |

**HIGH findings: 0 — MEDIUM findings: 0 → APPROVED**
