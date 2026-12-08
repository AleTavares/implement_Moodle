# Checklist de Entrega — Moodle Docker AWS Challenge
Data: 04/12/2026

Use este checklist antes de entregar o projeto ao professor.
Marque cada item após verificar pessoalmente.

---

## ⚠️ ELIMINATÓRIO (verificar primeiro)

- [x] `docs/architecture-design.md` existe e está completo (sem `<!-- TODO:`)
- [x] Nenhuma credencial real (senha, chave, token) em arquivos commitados

---

## Categoria 1 — Docker Local (20 pts)

- [x] `docker/docker-compose.yml` presente
- [x] `docker compose -f docker/docker-compose.yml config --quiet` → exit 0
- [x] `docker-db-1` Up e healthy
- [x] `docker-moodle-1` Up e respondendo
- [x] `curl http://localhost:8080` → HTTP 200 com interface Moodle
- [x] `curl http://localhost:8080/login/index.php` → HTTP 200
- [x] Volumes `docker_db_data`, `docker_moodle_data`, `docker_moodle_www` declarados
- [ ] **PENDENTE:** Executar `docker compose restart moodle` e confirmar persistência (captura C1/C2)

---

## Categoria 2 — Terraform (35 pts)

- [x] `terraform/modules/networking/` com main.tf, variables.tf, outputs.tf
- [x] `terraform/modules/compute/` com main.tf, variables.tf, outputs.tf, user_data.sh
- [x] `terraform/modules/database/` com main.tf, variables.tf, outputs.tf
- [x] `terraform fmt -check -recursive` → exit 0
- [x] `terraform validate` → Success!
- [x] VPC `10.0.0.0/16` criada
- [x] 1 subnet pública + 2 privadas em 2 AZs distintas
- [x] Internet Gateway e Route Table pública
- [x] SG EC2 (80 público, 22 restrito)
- [x] SG RDS (5432 somente do SG EC2)
- [x] EC2 `t3.medium`, Amazon Linux 2023, `i-00c02a315fdea5de2` running
- [x] user_data.sh instalou Docker e subiu Moodle
- [x] RDS PostgreSQL 15, `db.t3.micro`, `publicly_accessible=false`, available
- [x] DB subnet group com 2 AZs
- [x] outputs raiz: ec2_public_dns, rds_endpoint, vpc_id
- [ ] **PENDENTE:** Print C3 (EC2 running), C4 (RDS available), C13 (terraform output)

---

## Categoria 3 — CI/CD (15 pts)

- [x] `terraform-validate.yml` implementado (push/PR main)
- [x] `docker-lint.yml` implementado (push/PR main)
- [x] `terraform-plan.yml` implementado (workflow_dispatch, sem stub)
- [x] `health-check.yml` implementado (workflow_dispatch com moodle_url)
- [x] 5 secrets configurados no GitHub Settings (`AWS`, `MOODLE_KEY`, `IP`, `TF_VAR_DB_PASSWORD`, `TF_VAR_MOODLE_ADMIN_PASSWORD`) — existência conferida com `gh secret list` em 08/12/2026 (só os nomes; valores não verificados)
- [ ] **PENDENTE:** Verificar execuções automáticas na aba Actions (C8, C9)
- [ ] **PENDENTE:** Disparar terraform-plan.yml via workflow_dispatch (C10)
- [ ] **PENDENTE:** Disparar health-check.yml com URL da EC2 (C11)

---

## Categoria 4 — Arquitetura (20 pts — ELIMINATÓRIO)

- [x] `docs/architecture-design.md` presente
- [x] Sem `<!-- TODO:` no arquivo
- [x] Seção Visão Geral preenchida
- [x] Diagrama Mermaid com VPC, subnets, EC2, RDS, SGs, IGW, fluxo
- [x] Tabela Decisões de Design com 9 decisões justificadas
- [x] Seção Componentes com todos os recursos AWS
- [x] Seção Segurança preenchida
- [x] Seção Escalabilidade preenchida
- [x] Tabela Custo Estimado com valores
- [ ] **PENDENTE:** Gerar link real na AWS Pricing Calculator e atualizar o arquivo

---

## Categoria 5 — Segurança (10 pts)

- [x] `git ls-files` não rastreia .env, .tfvars, .tfstate, .pem, .key
- [x] `.gitignore` cobre: .env, *.tfvars, terraform.tfstate*, *.pem, *.key, id_rsa, .terraform/, tfplan
- [x] SG RDS: 5432 somente do SG EC2 (sem 0.0.0.0/0)
- [x] `ssh_allowed_cidr`: sem default 0.0.0.0/0, validação cidrhost()
- [x] RDS `publicly_accessible = false`
- [x] `db_password` e `moodle_admin_password` com `sensitive = true`
- [x] IMDSv2 `http_tokens = "required"` na EC2

---

## Documentação e evidências

- [x] `docs/architecture-design.md`
- [x] `docs/avaliacao-pela-rubrica.md`
- [x] `docs/checklist-entrega.md` (este arquivo)
- [ ] `docs/relatorio-final-auditoria.md` — criar
- [x] `evidencias/README.md`
- [x] `evidencias/CAPTURAS-PENDENTES.md`
- [x] `evidencias/01-docker/resultados.md`
- [x] `evidencias/02-terraform/resultados.md`
- [x] `evidencias/03-cicd/resultados.md`
- [x] `evidencias/04-arquitetura/resultados.md`
- [x] `evidencias/05-seguranca/resultados.md`
- [x] `evidencias/06-aws/resultados.md`
- [x] `evidencias/07-moodle/resultados.md`
- [ ] `evidencias/prints/` — adicionar as capturas (C1–C15)

---

## Antes de commitar e entregar

1. [ ] Executar `python -m pytest tests/ -v` → 66 passed
2. [ ] Executar `terraform fmt -check -recursive` → exit 0
3. [ ] Executar `terraform validate` → Success
4. [ ] Confirmar `git status` não inclui .env, .tfvars, .tfstate
5. [ ] Confirmar que a EC2 e o RDS continuam rodando
6. [ ] Capturar os prints listados em CAPTURAS-PENDENTES.md
7. [ ] Obter link real da Pricing Calculator
8. [ ] Executar os 4 workflows no GitHub Actions
