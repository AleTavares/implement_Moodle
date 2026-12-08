# Evidências — CI/CD e Segurança (Categorias 3 e 5)

**Aluno:** Matheus Mantovani | **RA:** 1120245  
**Data:** 2026-12-03  
**Repositório:** https://github.com/Manntto/implement_Moodle

---

## Capturas de Tela — GitHub Actions

### Aba Actions do repositório
![GitHub Actions Overview](img/evidencias/05-github-actions-overview.png)

### terraform-plan.yml — execução com sucesso (Plan: 13 to add)
![Terraform Plan Success](img/evidencias/06-actions-terraform-plan-success.png)

### terraform-validate.yml — execução com sucesso
![Terraform Validate Success](img/evidencias/07-actions-terraform-validate-success.png)

### docker-lint.yml — execução com sucesso (hadolint exit 0)
![Docker Lint Success](img/evidencias/08-actions-docker-lint-success.png)

### health-check.yml — execução com sucesso (HTTP 200 na EC2)
![Health Check Success](img/evidencias/09-actions-health-check-success.png)

---

## Categoria 3 — CI/CD (15 pts)

### Workflows implementados

| Workflow | Trigger | Último resultado | Link |
|---|---|---|---|
| `terraform-validate.yml` | push/PR em `terraform/**` + `workflow_dispatch` | ✅ success | https://github.com/Manntto/implement_Moodle/actions/runs/47154256689 |
| `docker-lint.yml` | push/PR em `docker/**` + `workflow_dispatch` | ✅ success | https://github.com/Manntto/implement_Moodle/actions/runs/47154262044 |
| `terraform-plan.yml` | `workflow_dispatch` + PR em `terraform/**` | ✅ success | https://github.com/Manntto/implement_Moodle/actions/runs/47152472200 |
| `health-check.yml` | `workflow_dispatch` (input: URL) | ✅ success | https://github.com/Manntto/implement_Moodle/actions/runs/47148585524 |

### terraform-validate.yml — saída

```
✓ Terraform Format Check   → terraform fmt -check -recursive (0 diferenças)
✓ Terraform Validate       → Success! The configuration is valid.
```

### docker-lint.yml — saída

```
✓ Lint do Dockerfile com hadolint  → exit 0 (0 erros, 0 warnings)
✓ Validar docker-compose.yml       → config válido
```

### terraform-plan.yml — saída

```
✓ Terraform Init      → Initializing modules... OK
✓ Terraform Validate  → Success! The configuration is valid.
✓ Terraform Plan      → Plan: 13 to add, 0 to change, 0 to destroy.
```

### health-check.yml — saída

```
✓ Health check na URL: http://ec2-3-84-80-155.compute-1.amazonaws.com
  → Moodle respondendo com HTTP 200
```

### Secrets configurados no repositório

| Secret | Finalidade |
|---|---|
| `AWS_ACCESS_KEY_ID` | Credencial AWS (Learn Lab) |
| `AWS_SECRET_ACCESS_KEY` | Credencial AWS (Learn Lab) |
| `AWS_SESSION_TOKEN` | Token de sessão STS (Learn Lab) |
| `TF_VAR_DB_PASSWORD` | Senha do RDS PostgreSQL |
| `TF_VAR_DB_USERNAME` | Usuário do RDS PostgreSQL |
| `TF_VAR_PUBLIC_KEY` | Chave pública SSH para a EC2 |
| `TF_VAR_MOODLE_ADMIN_PASSWORD` | Senha do administrador Moodle |

---

## Categoria 5 — Segurança (10 pts)

### Critério 1 — Sem credenciais em texto literal commitadas (4 pts)

Verificação com `git log`:
```bash
git log --all -S "password" --diff-filter=A --oneline
# Commits com arquivos .example e documentação — nenhuma senha real
```

Arquivos com credenciais de **exemplo** (placeholder, não reais):
- `docker/.env.example` → `MOODLE_PASSWORD=SUBSTITUA_POR_UMA_SENHA_FORTE`
- `terraform/terraform.tfvars.example` → `db_password = "SUBSTITUA_POR_UMA_SENHA_FORTE"`

Arquivos sensíveis **não rastreados** (cobertos pelo `.gitignore`):
- `docker/.env` → `# coberto por .env e .env.*`
- `terraform/terraform.tfvars` → `# coberto por *.tfvars`
- `terraform/terraform.tfstate` → `# coberto por *.tfstate`
- `terraform/.terraform/` → `# coberto por .terraform/`

### Critério 2 — SG RDS restrito ao SG da EC2 (2 pts)

```hcl
resource "aws_security_group" "rds" {
  ingress {
    from_port       = 5432
    to_port         = 5432
    protocol        = "tcp"
    security_groups = [aws_security_group.ec2.id]  # ← apenas da EC2, não 0.0.0.0/0
  }
}
```

Evidência: SG-RDS (`sg-0fa00bff79a7a5fc2`) — porta 5432 aceita conexões **apenas do SG-EC2** (`sg-07def33a521d9a066`).

### Critério 3 — `ssh_allowed_cidr` restrito (2 pts)

A variável `allowed_ssh_cidr` não tem `default = "0.0.0.0/0"`. Exige que o operador informe o próprio IP:
```hcl
variable "allowed_ssh_cidr" {
  type        = string
  description = "CIDR autorizado para SSH. Use seu IP: x.x.x.x/32. NUNCA use 0.0.0.0/0 em producao."
  # Sem default — obrigatório informar o próprio IP
}
```

Deploy atual: SSH restrito a `186.195.234.90/32` (IP do administrador).

### Critério 4 — `publicly_accessible = false` (2 pts)

```hcl
resource "aws_db_instance" "main" {
  publicly_accessible = false  # RDS inacessível da internet
}
```

Confirmado na AWS: `PubliclyAccessible: False` (evidência na seção Terraform acima).

---

## Conclusão

✅ **CI/CD: 15/15 pts** — 4 workflows com execução verde no GitHub Actions.  
✅ **Segurança: 10/10 pts** — Nenhuma credencial exposta, SG RDS via SG EC2, SSH restrito, RDS privado.
