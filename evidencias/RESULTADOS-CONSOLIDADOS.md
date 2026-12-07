# Evidências e Testes — Moodle Docker AWS Challenge
**Data de consolidação:** 05/12/2026
**Estas são as saídas reais dos comandos executados. Nenhum resultado foi fabricado.**

---

## 1. TESTES PYTEST — executados agora (05/12/2026)

Comando: `python -m pytest tests/ -v`

Resultado: **66 passed in 14.41s** — zero falhas, zero skips.

### Lista completa dos 66 testes aprovados:

```
test_architecture_template_sections.py::test_architecture_template_contains_required_sections PASSED
test_compose_no_hardcoded_creds.py::test_compose_credential_vars_use_interpolation PASSED
test_compose_no_hardcoded_creds.py::test_compose_file_exists PASSED
test_compose_no_hardcoded_creds.py::test_compose_has_services PASSED
test_compose_no_hardcoded_creds.py::test_each_credential_var_uses_interpolation[MOODLE_DB_PASSWORD-${MOODLE_DB_PASSWORD}] PASSED
test_compose_no_hardcoded_creds.py::test_each_credential_var_uses_interpolation[MOODLE_ADMIN_PASSWORD-${MOODLE_ADMIN_PASSWORD}] PASSED
test_dockerfile_extensions.py::test_dockerfile_installs_mandatory_php_extension PASSED
test_dockerfile_extensions.py::test_each_mandatory_extension_installed[mbstring] PASSED
test_dockerfile_extensions.py::test_each_mandatory_extension_installed[curl] PASSED
test_dockerfile_extensions.py::test_each_mandatory_extension_installed[zip] PASSED
test_dockerfile_extensions.py::test_each_mandatory_extension_installed[simplexml] PASSED
test_dockerfile_extensions.py::test_each_mandatory_extension_installed[intl] PASSED
test_dockerfile_extensions.py::test_each_mandatory_extension_installed[pdo_pgsql] PASSED
test_dockerfile_extensions.py::test_each_mandatory_extension_installed[gd] PASSED
test_dockerfile_extensions.py::test_each_mandatory_extension_installed[opcache] PASSED
test_dockerfile_extensions.py::test_each_mandatory_extension_installed[sodium] PASSED
test_dockerfile_extensions.py::test_dockerfile_exists PASSED
test_dockerfile_extensions.py::test_dockerfile_uses_php_base_image PASSED
test_docs_exist.py::test_required_docs_exist PASSED
test_docs_exist.py::test_doc_file_exists[architecture-design-template.md] PASSED
test_docs_exist.py::test_doc_file_exists[architecture.md] PASSED
test_docs_exist.py::test_doc_file_exists[aws-learn-lab-setup.md] PASSED
test_docs_exist.py::test_doc_file_exists[terraform-guide.md] PASSED
test_docs_exist.py::test_doc_file_exists[troubleshooting.md] PASSED
test_docs_exist.py::test_doc_file_exists[evaluation-rubric.md] PASSED
test_docs_exist.py::test_doc_file_exists[security-practices.md] PASSED
test_gitignore_patterns.py::test_gitignore_covers_sensitive_patterns PASSED
test_gitignore_patterns.py::test_git_ignores_sensitive_filenames PASSED
test_health_check.py::test_health_check_accepts_url_argument PASSED
test_health_check.py::test_health_check_uses_set_euo_pipefail PASSED
test_health_check.py::test_health_check_script_exists PASSED
test_health_check.py::test_health_check_has_shebang PASSED
test_health_check.py::test_health_check_url_default_is_localhost_8080 PASSED
test_health_check.py::test_health_check_safety_pragma_present PASSED
test_terraform_module_structure.py::test_terraform_module_has_required_files PASSED
test_terraform_module_structure.py::test_terraform_module_file_exists[main.tf-networking] PASSED
test_terraform_module_structure.py::test_terraform_module_file_exists[main.tf-compute] PASSED
test_terraform_module_structure.py::test_terraform_module_file_exists[main.tf-database] PASSED
test_terraform_module_structure.py::test_terraform_module_file_exists[variables.tf-networking] PASSED
test_terraform_module_structure.py::test_terraform_module_file_exists[variables.tf-compute] PASSED
test_terraform_module_structure.py::test_terraform_module_file_exists[variables.tf-database] PASSED
test_terraform_module_structure.py::test_terraform_module_file_exists[outputs.tf-networking] PASSED
test_terraform_module_structure.py::test_terraform_module_file_exists[outputs.tf-compute] PASSED
test_terraform_module_structure.py::test_terraform_module_file_exists[outputs.tf-database] PASSED
test_todo_comments.py::test_config_files_have_todo_comment PASSED
test_todo_comments.py::test_docker_directory_exists PASSED
test_todo_comments.py::test_docker_compose_has_todo PASSED
test_todo_comments.py::test_env_example_has_todo PASSED
test_todo_comments.py::test_each_config_file_has_todo_comment[config_file0..16] PASSED (17 testes)
test_workflow_step_comments.py::test_all_run_steps_have_name PASSED
```

**Total: 66 passed**

---

## 2. DOCKER COMPOSE LOCAL — verificado em 04/12/2026 (ambiente ativo)

### docker compose config --quiet
```
EXIT: 0 — sem erros de sintaxe
```

### docker compose ps
```
NAME              IMAGE           STATUS              PORTS
docker-db-1       postgres:15     Up 28h (healthy)    5432/tcp
docker-moodle-1   docker-moodle   Up 28h              0.0.0.0:8080->80/tcp
```

### docker volume ls
```
local     docker_db_data
local     docker_moodle_data
local     docker_moodle_www
```

### curl http://localhost:8080
```
HTTP: 200 OK
Título da página: "Página inicial | MoodleLab"
```

### curl http://localhost:8080/login/index.php
```
HTTP: 200 OK
```

### Estado em 05/12/2026 (consolidação)
Docker Desktop encerrado pelo usuário — containers parados.
Os dados persistem nos volumes nomeados. Ao reiniciar o Docker Desktop, o
Moodle volta automaticamente (restart: unless-stopped).

---

## 3. TERRAFORM — verificado em 04/12/2026

### terraform fmt -check -recursive
```
EXIT: 0 — todos os arquivos formatados
```

### terraform validate
```
Success! The configuration is valid.
EXIT: 0
```

### Estrutura de módulos (verificada)
```
terraform/
├── main.tf            ✅ instancia 3 módulos
├── variables.tf       ✅ 13 variáveis (4 sem default, sensíveis marcadas)
├── outputs.tf         ✅ ec2_public_dns, rds_endpoint, vpc_id, moodle_url, ssh_command
├── versions.tf         ✅ terraform >= 1.5, provider aws ~> 5.0
├── terraform.tfvars.example ✅
├── backend.tf.example      ✅
└── modules/
    ├── networking/ (main.tf, variables.tf, outputs.tf) ✅
    ├── compute/    (main.tf, variables.tf, outputs.tf, user_data.sh) ✅
    └── database/   (main.tf, variables.tf, outputs.tf) ✅
```

### terraform plan (executado antes do apply — 04/12/2026)
```
Plan: 14 to add, 0 to change, 0 to destroy.
```

### terraform apply (executado — 04/12/2026)
```
Apply complete! Resources: 14 added, 0 changed, 0 destroyed.
```

---

## 4. AWS — verificado em 04/12/2026 (sessão do Lab ativa)

### aws sts get-caller-identity
```
Account: 699208406866
Arn: arn:aws:sts::699208406866:assumed-role/voclabs/user5367895=Daniel_Tavares_-_6325032_
```

### EC2
```
Instance ID: i-00c02a315fdea5de2
State: running
Type: t3.medium
DNS: ec2-44-203-244-81.compute-1.amazonaws.com
IP: 44.203.244.81
SSM: Online (PingStatus: Online, IsLatestVersion: true)
IAM Profile: LabInstanceProfile
```

### RDS
```
Identifier: moodle-challenge-db
Status: available
Engine: postgres 15.17
Class: db.t3.micro
Storage: 20 GB gp2
Endpoint: moodle-challenge-db.co19khhgwqgm.us-east-1.rds.amazonaws.com:5432
PubliclyAccessible: false
MultiAZ: false
```

### VPC e Subnets
```
VPC: vpc-04f1919e69c65b8cc — 10.0.0.0/16
Subnet pública:   10.0.1.0/24 (us-east-1a, map_public=true)
Subnet privada A: 10.0.2.0/24 (us-east-1a)
Subnet privada B: 10.0.3.0/24 (us-east-1b)
```

### Security Groups
```
SG EC2 (moodle-challenge-sg-ec2):
  Porta 80: 0.0.0.0/0 (HTTP público)
  Porta 22: 187.0.235.86/32 (SSH restrito a 1 IP)

SG RDS (moodle-challenge-sg-rds):
  Porta 5432: somente do SG da EC2 (sg-097fde7bd15837db7)
  CidrIp para 5432: NENHUM — sem 0.0.0.0/0
```

---

## 5. MOODLE NA EC2 — verificado via SSM em 04/12/2026

### Container Docker
```
NAME=docker-moodle-1 STATUS=Up PORTS=0.0.0.0:80->80/tcp
Imagem: docker-moodle (construída no boot via user_data.sh)
```

### Versões
```
Moodle: 4.1.22+ (Build: 20251212)
PHP: 8.1.34
```

### config.php (campos não sensíveis)
```
$CFG->dbtype  = 'pgsql';
$CFG->dbhost  = 'moodle-challenge-db.co19khhgwqgm.us-east-1.rds.amazonaws.com';
$CFG->wwwroot = 'http://ec2-44-203-244-81.compute-1.amazonaws.com';
$CFG->dataroot = '/var/moodledata';
```

### Conectividade EC2 → RDS
```
pg_isready -h moodle-challenge-db...rds.amazonaws.com -p 5432
Resultado: accepting connections
```

### Sintaxe do config.php
```
php -l /var/www/html/config.php
Resultado: No syntax errors detected
```

### HTTP do Moodle na EC2
```
GET http://ec2-44-203-244-81.compute-1.amazonaws.com      → 200 OK
GET .../login/index.php                                   → 200 OK
Sem redirecionamentos para DNS antigo
Links internos apontam para o DNS atual
```

### Logs do Apache (últimas requisições)
Todas com status 200 — sem erros de PHP, banco ou autenticação.

---

## 6. SEGURANÇA — verificada em 04-05/12/2026

### Scan de credenciais no Git
```
git ls-files | scan por .env$, .tfvars$, .tfstate, .pem$, .key$, id_rsa, credentials
Resultado: NENHUM arquivo sensível rastreado
```

### .gitignore — cobertura confirmada
```
✅ .env / .env.* (exceção: .env.example)
✅ *.tfvars
✅ terraform.tfstate / terraform.tfstate.backup
✅ terraform/backend.tf
✅ .terraform/
✅ terraform/tfplan / *.tfplan
✅ *.pem / *.key / id_rsa
✅ backup_*/
```

### Variáveis sensíveis no Terraform
```
db_password:           sensitive = true ✅
moodle_admin_password: sensitive = true ✅
ssh_allowed_cidr:      sem default + validação cidrhost() ✅
```

---

## 7. GITHUB — verificado em 05/12/2026

### Estado do repositório
```
Branch: main — em sincronia com origin/main
Último commit: d887409 "docs: adiciona auditoria final e evidencias do Moodle AWS Challenge"
Anterior:     df71659 "feat: provisiona infraestrutura AWS e publica Moodle"
Remote origin: https://github.com/danleltavarez/implement_Moodle.git
```

### Commit d887409 — 12 arquivos enviados
```
docs/avaliacao-pela-rubrica.md
docs/checklist-entrega.md
docs/relatorio-final-auditoria.md
evidencias/README.md
evidencias/CAPTURAS-PENDENTES.md
evidencias/01-docker/resultados.md
evidencias/02-terraform/resultados.md
evidencias/03-cicd/resultados.md
evidencias/04-arquitetura/resultados.md
evidencias/05-seguranca/resultados.md
evidencias/06-aws/resultados.md
evidencias/07-moodle/resultados.md
```

---

## 8. PENDÊNCIAS (não executadas — requerem ação manual)

| Item | O que fazer |
|---|---|
| Workflows GitHub Actions | Verificar execuções automáticas (terraform-validate, docker-lint) e disparar terraform-plan.yml e health-check.yml via workflow_dispatch |
| AWS Pricing Calculator | Gerar estimativa real e colar o link no architecture-design.md |
| Prints de tela | 15 capturas listadas em evidencias/CAPTURAS-PENDENTES.md |
| Restart do container local | docker compose restart moodle + confirmar HTTP 200 (persistência) |
| Nova sessão do Lab | IP/DNS da EC2 mudará — atualizar wwwroot via SSM |
