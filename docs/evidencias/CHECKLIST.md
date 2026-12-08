# Checklist de Evidências — Moodle Docker AWS Challenge

Aluno: Gabriel de Souza Oliveira | RA 6325262  
Data: 2026-12-07

---

| # | Evidência | Comando / Tela | Arquivo | Status |
|---|---|---|---|---|
| 01 | `docker compose ps` mostrando ambos os contêineres `Up` | `docker compose ps` | `01-docker-compose-ps.txt` | ✅ Concluído |
| 02 | Moodle acessível em `http://localhost:8080` com HTTP 200 | `curl -s -o /dev/null -w "%{http_code}" http://localhost:8080/` | `04-health-check-local.txt` | ✅ Concluído |
| 03 | `terraform validate` passando com sucesso | `terraform validate` em `terraform/` | `03-terraform-validate.txt` | ✅ Concluído |
| 04 | `terraform fmt -check` sem erros de formatação | `terraform fmt -check -recursive` | (saída vazia = OK) | ✅ Concluído |
| 05 | `git log --oneline` mostrando commits do projeto | `git log --oneline -10` | `02-git-log.txt` | ✅ Concluído |
| 06 | Print da tela do Moodle em `http://localhost:8080` | Captura de tela do navegador | `06-moodle-localhost.png` | ⏳ Pendente — você precisa capturar |
| 07 | `terraform plan` com credenciais do Learner Lab | `terraform plan` com `~/.aws/credentials` preenchido | `07-terraform-plan.txt` | ✅ Concluído (2026-12-07) |
| 08 | Print do GitHub Actions — `terraform-validate.yml` verde | Aba Actions do repositório no GitHub | `08-github-actions-validate.png` | ✅ Concluído (2026-12-07) |
| 09 | Print do GitHub Actions — `terraform-plan.yml` acionado via `workflow_dispatch` | Aba Actions → Terraform Plan → Run workflow | `09-github-actions-plan.png` | ⏳ Pendente — requer secrets configurados |
| 10 | `terraform apply` completo com recursos criados | `terraform apply` com `terraform.tfvars` real | `10-terraform-apply.txt` | ✅ Concluído (2026-12-07) |
| 11 | Moodle acessível na EC2 (`http://<EC2_DNS>`) | `./scripts/health-check.sh http://<EC2_DNS>` | `11-health-check-ec2.txt` | ✅ Concluído (2026-12-07) |
| 12 | Print da tela do Moodle na EC2 | Captura de tela do navegador com DNS da EC2 | `12-moodle-ec2.png` | ✅ Concluído (2026-12-07) — captura da página, sem a barra de endereço, de http://ec2-54-147-123-246.compute-1.amazonaws.com |
| 13 | `pytest tests/ -v` passando 64 testes | `python3 -m pytest tests/ -v` | (saída no terminal) | ✅ Concluído — 64 passed |
| 14 | `aws sts get-caller-identity` confirmando acesso ao Learn Lab | `aws sts get-caller-identity` | `14-aws-identity.txt` | ✅ Concluído (2026-12-07) |

---

## Instruções para evidências pendentes

### Como capturar prints (06, 08, 09, 12)
- Use `Win + Shift + S` (Windows) para capturar a área desejada.
- Salve o arquivo com o nome indicado na coluna "Arquivo" nesta pasta `docs/evidencias/`.

### Como obter evidências que requerem sessão AWS ativa

**Pré-requisito:** preencha `~/.aws/credentials` com as credenciais do portal AWS Academy.

```bash
# Validar acesso
aws sts get-caller-identity > docs/evidencias/14-aws-identity.txt

# Criar terraform.tfvars (nunca commitar)
cp terraform/terraform.tfvars.example terraform/terraform.tfvars
# Edite: ec2_public_key, ssh_allowed_cidr (seu IP), db_username, db_password, moodle_admin_pass

# Terraform plan
terraform -chdir=terraform plan 2>&1 | tee docs/evidencias/07-terraform-plan.txt

# Terraform apply
terraform -chdir=terraform apply -auto-approve 2>&1 | tee docs/evidencias/10-terraform-apply.txt

# Health check na EC2 (substitua pelo DNS real do output)
./scripts/health-check.sh http://$(terraform -chdir=terraform output -raw ec2_public_dns) \
  2>&1 | tee docs/evidencias/11-health-check-ec2.txt
```

### Secrets necessários no GitHub Actions
Configure em **Settings → Secrets and variables → Actions → New repository secret**:

| Secret | Valor |
|---|---|
| `AWS_ACCESS_KEY_ID` | Access Key ID do portal AWS Academy |
| `AWS_SECRET_ACCESS_KEY` | Secret Access Key do portal AWS Academy |
| `AWS_SESSION_TOKEN` | Session Token do portal AWS Academy |
| `TF_DB_PASSWORD` | Senha do banco de dados RDS |
| `TF_EC2_PUBLIC_KEY` | Conteúdo de `~/.ssh/id_rsa.pub` |
| `TF_MOODLE_ADMIN_PASS` | Senha do administrador do Moodle |

Após configurar os secrets, acione os workflows:
- `terraform-validate.yml` → push na branch `main`
- `terraform-plan.yml` → aba Actions → "Terraform Plan" → "Run workflow"
