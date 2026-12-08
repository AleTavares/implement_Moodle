# Capturas de Tela Pendentes
Data: 04/12/2026

Este arquivo lista APENAS as capturas que você precisa fazer manualmente.
Salve cada imagem na pasta `evidencias/prints/` com o nome indicado.

## Status das capturas (atualizado em 08/12/2026)

| ID | Situação | Arquivo |
|---|---|---|
| C1 | ✅ Feita (painel logado, não a página inicial) | `prints/C1-moodle-local-dashboard.png` |
| C1b | ✅ Complementar: instalador web local | `prints/C1b-moodle-local-instalador.png` |
| C1c | ✅ Complementar: containers no Docker Desktop | `prints/C1c-docker-desktop-containers.png` |
| C2 | ⚠️ Parcial (painel logado; falta o formulário de login) | `prints/C2-moodle-local-painel-logado.png` |
| C2b | ✅ Complementar: containers + HTTP 200 da página de login | `prints/C2b-moodle-local-http-login.png` |
| C3 | ✅ Feita (AWS CLI, 08/12/2026) | `prints/C3-ec2-running.png` |
| C4 | ✅ Feita (AWS CLI, 08/12/2026) | `prints/C4-rds-available.png` |
| C5 | ✅ Feita | `prints/C5-moodle-ec2-homepage.png` |
| C6 | ⏳ Pendente | — |
| C7 | ✅ Feita (implantação anterior, DNS `ec2-44-211-57-122`) | `prints/C7-moodle-ec2-admin.png` |
| C8 | ✅ Feita (Terraform Validate #2, Success) | `prints/C8-github-actions-validate.png` |
| C9 | ✅ Feita (Docker Lint #2, Success) | `prints/C9-github-actions-docker-lint.png` |
| C9b | ✅ Complementar: `gh run list` no terminal (Docker Lint ✓) | `prints/C9b-gh-run-list-terminal.png` |
| C10 | ⏳ Pendente (5 secrets configurados e workflow adaptado; falta disparar) | — |
| C11 | ⏳ Pendente (o `wwwroot` do Moodle na EC2 aponta para um DNS antigo) | — |
| C12 | ✅ Substituto: `terraform state list` (a saída original do apply não foi guardada) | `prints/C12-terraform-state-list.png` |
| C13 | ✅ Feita (valores do estado de 29/11/2026) | `prints/C13-terraform-output.png` |
| C14 | ✅ Feita (AWS CLI, 08/12/2026) | `prints/C14-vpc-subnets.png` |
| C15 | ✅ Feita (AWS CLI, 08/12/2026, IP do SSH mascarado) | `prints/C15-security-groups.png` |

As capturas feitas estão descritas em `01-docker/`, `02-terraform/`, `03-cicd/`,
`06-aws/` e `07-moodle/` (arquivos `resultados.md`).

---

## CRÍTICAS (rubrica)

### C1 — Moodle local (localhost:8080)
**Onde:** Abra o navegador em `http://localhost:8080`
**O que mostrar:** Página inicial do Moodle com o nome do site visível
**Nome:** `evidencias/prints/C1-moodle-local-homepage.png`

### C2 — Login no Moodle local
**Onde:** `http://localhost:8080/login/index.php`
**O que mostrar:** Formulário de login do Moodle
**Nome:** `evidencias/prints/C2-moodle-local-login.png`

### C3 — EC2 running no console AWS
**Onde:** Console AWS → EC2 → Instances
**O que mostrar:** Instância `i-00c02a315fdea5de2` com Status = Running, DNS público visível
**Nome:** `evidencias/prints/C3-ec2-running.png`

### C4 — RDS available no console AWS
**Onde:** Console AWS → RDS → Databases
**O que mostrar:** `moodle-challenge-db` com Status = Available
**Nome:** `evidencias/prints/C4-rds-available.png`

### C5 — Moodle na EC2 (navegador)
**Onde:** Abra `http://ec2-44-203-244-81.compute-1.amazonaws.com`
**O que mostrar:** Página inicial do Moodle na URL da EC2
**Nome:** `evidencias/prints/C5-moodle-ec2-homepage.png`

### C6 — Login no Moodle na EC2
**Onde:** `http://ec2-44-203-244-81.compute-1.amazonaws.com/login/index.php`
**O que mostrar:** Formulário de login (não é preciso fazer login)
**Nome:** `evidencias/prints/C6-moodle-ec2-login.png`

### C7 — Painel administrativo do Moodle (EC2)
**Onde:** Faça login como admin no Moodle da EC2
**O que mostrar:** Dashboard do admin logado (oculte a senha antes de capturar)
**Nome:** `evidencias/prints/C7-moodle-ec2-admin.png`

---

## IMPORTANTES (pontuação CI/CD)

### C8 — GitHub Actions: terraform-validate.yml aprovado
**Onde:** `https://github.com/danleltavarez/implement_Moodle/actions`
**O que mostrar:** Execução verde do workflow `Terraform Validate`
**Nome:** `evidencias/prints/C8-github-actions-validate.png`

### C9 — GitHub Actions: docker-lint.yml aprovado
**Onde:** Mesma aba Actions
**O que mostrar:** Execução verde do workflow `Docker Lint`
**Nome:** `evidencias/prints/C9-github-actions-docker-lint.png`

### C10 — GitHub Actions: terraform-plan.yml executado
**Como disparar:**
1. Acesse `https://github.com/danleltavarez/implement_Moodle/actions`
2. Clique em `Terraform Plan`
3. Clique em `Run workflow`
4. Aguarde a execução
**Pré-requisito:** 5 secrets configurados em Settings → Secrets and variables → Actions (`AWS`, `MOODLE_KEY`, `IP`, `TF_VAR_DB_PASSWORD`, `TF_VAR_MOODLE_ADMIN_PASSWORD`); atualize o `AWS` antes, pois as credenciais do Lab expiram
**O que mostrar:** Execução completa (verde ou com erro de credencial expirada)
**Nome:** `evidencias/prints/C10-github-actions-plan.png`

### C11 — GitHub Actions: health-check.yml executado
**Como disparar:**
1. Acesse a aba Actions
2. Clique em `Moodle Health Check`
3. Clique em `Run workflow`
4. Informe a URL: `http://ec2-44-203-244-81.compute-1.amazonaws.com`
**O que mostrar:** Execução verde com saída do health-check.sh
**Nome:** `evidencias/prints/C11-github-actions-health-check.png`

---

## COMPLEMENTARES

### C12 — terraform apply (histórico)
**Onde:** Se você ainda tiver o terminal WSL aberto na época do apply
**O que mostrar:** Saída final com "Apply complete! Resources: 14 added, 0 changed, 0 destroyed."
**Nome:** `evidencias/prints/C12-terraform-apply.png`
**NOTA:** Se não tiver mais, registre que o tfstate comprova a execução.

### C13 — terraform output
**Como obter:** No WSL, `cd terraform && terraform output`
**O que mostrar:** ec2_public_dns, rds_endpoint, vpc_id, moodle_url, ssh_command
**Nome:** `evidencias/prints/C13-terraform-output.png`

### C14 — VPC e subnets no console AWS
**Onde:** Console AWS → VPC → Your VPCs / Subnets
**O que mostrar:** VPC moodle-challenge-vpc com CIDR 10.0.0.0/16, 3 subnets
**Nome:** `evidencias/prints/C14-vpc-subnets.png`

### C15 — Security Groups no console AWS
**Onde:** Console AWS → EC2 → Security Groups
**O que mostrar:** moodle-challenge-sg-ec2 e moodle-challenge-sg-rds com regras visíveis
**Nome:** `evidencias/prints/C15-security-groups.png`
