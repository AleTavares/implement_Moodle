# Evidências — Moodle Docker AWS Challenge
Data da auditoria: 04/12/2026
Repositório: https://github.com/danleltavarez/implement_Moodle
Conta AWS: 699208406866 | Região: us-east-1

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

| Categoria | Pts máx | Status | Pts comprovados |
|---|---|---|---|
| Docker local | 20 | ✅ Funcional | 16–20 |
| Terraform | 35 | ✅ Aplicado e validado | 30–35 |
| CI/CD | 15 | ⚠️ Código OK, execuções pendentes | 9–15 |
| Arquitetura | 20 | ✅ Arquivo completo | 17–20 |
| Segurança | 10 | ✅ Todos os critérios atendidos | 10 |
| **TOTAL** | **100** | | **82–100** |

---

## Capturas manuais pendentes
Ver `CAPTURAS-PENDENTES.md` para instruções detalhadas de cada print.

## Resultados de testes automáticos
- pytest: **66/66 passed** (04/12/2026)
- terraform fmt -check: **exit 0**
- terraform validate: **Success! The configuration is valid.**
- docker compose config: **exit 0**
- HTTP localhost:8080: **200 OK**
- HTTP localhost:8080/login/index.php: **200 OK**
- HTTP ec2-44-203-244-81...: **200 OK**
- pg_isready na EC2: **accepting connections**
