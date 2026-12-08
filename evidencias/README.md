# Evidências — Moodle Docker AWS Challenge
Data da auditoria: 04/12/2026 | Atualizado em: 07/12/2026
Repositório: https://github.com/danleltavarez/implement_Moodle
Conta AWS: 6992****6866 (AWS Academy Learner Lab) | Região: us-east-1

---

## Organização

| Pasta | Conteúdo |
|---|---|
| `01-docker/` | Docker Compose, containers, volumes, HTTP local |
| `02-terraform/` | fmt, validate, módulos, recursos AWS no tfstate |
| `03-cicd/` | Workflows GitHub Actions, gatilhos, secrets |
| `04-arquitetura/` | architecture-design.md, diagrama, custo |
| `05-seguranca/` | .gitignore, SGs, credenciais, tfstate |
| `06-aws/` | EC2, RDS, VPC, SGs (via AWS CLI) |
| `07-moodle/` | Container EC2, PHP, Moodle, HTTP remoto |
| `prints/` | Capturas de tela (ver CAPTURAS-PENDENTES.md) |

---

## Resumo de status por categoria

Os pontos são uma estimativa própria com base na rubrica (`docs/evaluation-rubric.md`),
não uma nota atribuída.

| Categoria | Pts máx | Status | Pts estimados |
|---|---|---|---|
| Docker local | 20 | ✅ Funcional. ⚠️ Teste de persistência com `docker compose restart` ainda não registrado | 16–20 |
| Terraform | 35 | ✅ Aplicado e validado | 30–35 |
| CI/CD | 15 | ⚠️ Docker Lint e Terraform Validate aprovados; Terraform Plan e Health Check não executados | 9–15 |
| Arquitetura | 20 | ✅ Arquivo completo | 17–20 |
| Segurança | 10 | ✅ Todos os critérios atendidos | 10 |
| **TOTAL** | **100** | | **82–100** |

### Execuções no GitHub Actions (situação em 07/12/2026)

| Workflow | Última execução | Resultado |
|---|---|---|
| Docker Lint | push do commit `93d68ee` (07/12/2026) | ✅ success |
| Terraform Validate | `workflow_dispatch` do commit `1db108d` (07/12/2026), run 47948414763 | ✅ success |
| Terraform Plan | — | ⏳ Não executado |
| Moodle Health Check | — | ⏳ Não executado |

---

## Capturas de tela

Feitas (em `prints/`, descritas em `01-docker/resultados.md` e `07-moodle/resultados.md`):

| ID | Captura | Arquivo |
|---|---|---|
| C1 | Painel do Moodle local (localhost:8080) | `prints/C1-moodle-local-dashboard.png` |
| C1b | Instalador web do Moodle local | `prints/C1b-moodle-local-instalador.png` |
| C1c | Containers `moodle` e `db` no Docker Desktop | `prints/C1c-docker-desktop-containers.png` |
| C5 | Página inicial do Moodle na EC2 | `prints/C5-moodle-ec2-homepage.png` |
| C7 | Painel do administrador na EC2 (implantação anterior) | `prints/C7-moodle-ec2-admin.png` |
| C8 | GitHub Actions: Terraform Validate #2 com status Success | `prints/C8-github-actions-validate.png` |
| C9 | GitHub Actions: Docker Lint #2 com status Success | `prints/C9-github-actions-docker-lint.png` |
| C9b | Terminal com `gh run list`: Docker Lint ✓ (complementar) | `prints/C9b-gh-run-list-terminal.png` |

Pendentes: C2, C3, C4, C6 e C10 a C15. Instruções em `CAPTURAS-PENDENTES.md`.

## Resultados de testes automáticos
- pytest: **66/66 passed** (04/12/2026 e 07/12/2026)
- terraform fmt -check: **exit 0** (07/12/2026)
- terraform validate: **Success! The configuration is valid.** (07/12/2026)
- docker compose config: **exit 0** (07/12/2026)
- hadolint no Dockerfile: **0 avisos** (07/12/2026)
- HTTP localhost:8080: **200 OK** (04/12/2026)
- HTTP localhost:8080/login/index.php: **200 OK** (04/12/2026)
- HTTP ec2-44-203-244-81...: **200 OK** (04/12/2026)
- pg_isready na EC2: **accepting connections** (04/12/2026)
