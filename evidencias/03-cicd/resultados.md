# Evidências — CI/CD (GitHub Actions)
Data: 04/12/2026

## terraform-validate.yml
Gatilho: push/PR em main (paths: terraform/**) + workflow_dispatch
Steps: checkout → setup-terraform → init -backend=false → fmt-check → validate
Status no código: IMPLEMENTADO e funcional
Execução no GitHub: ✅ APROVADO em 07/12/2026
- Run 47948414763 (workflow_dispatch, commit 1db108d): https://github.com/danleltavarez/implement_Moodle/actions/runs/47948414763
- Steps: Checkout ✅ → Setup Terraform ✅ → Terraform Init ✅ → Terraform Format Check ✅ → Terraform Validate ✅
- Execução anterior (run 47904668127) falhou com startup_failure por causa de
  `if: hashFiles(...)` no nível do job. A condição foi removida no commit 93d68ee.
- Aviso não bloqueante: `hashicorp/setup-terraform@v3` usa Node.js 20 (descontinuado
  no GitHub Actions) e foi executado em Node.js 24.

## docker-lint.yml
Gatilho: push/PR em qualquer branch (paths: docker/**) + workflow_dispatch
Steps: checkout → hadolint → criar .env a partir do .env.example → docker compose config
Status no código: IMPLEMENTADO e funcional
Execução no GitHub: ✅ APROVADO em 07/12/2026
- Run 47946214680 (push do commit 93d68ee): https://github.com/danleltavarez/implement_Moodle/actions/runs/47946214680
- Steps: Checkout ✅ → Lint do Dockerfile com hadolint ✅ → Preparar .env de validacao ✅ → Validar docker-compose.yml ✅
- Execução anterior (run 47904617130, commit 2904f01) falhou no step do hadolint, que
  reportou DL3008, DL3059 (2x) e SC2336. O step do compose foi pulado. A ausência do
  docker/.env no runner foi reproduzida localmente (`env file ... .env not found`).
  As duas causas foram corrigidas no commit 93d68ee.

## Capturas de tela

### C8 — Terraform Validate aprovado
![Terraform Validate #2 com status Success](../prints/C8-github-actions-validate.png)

Run #2, disparado manualmente (`workflow_dispatch`) no commit `1db108d`.
Status: Success, job "Validate Terraform" em 13s.

### C9 — Docker Lint aprovado
![Docker Lint #2 com status Success](../prints/C9-github-actions-docker-lint.png)

Run #2, disparado por push do commit `93d68ee` na branch main.
Status: Success, job "docker-lint" em 5s.

### C9b — `gh run list` no terminal (complementar)
![Lista de execuções no terminal](../prints/C9b-gh-run-list-terminal.png)

Mostra o Docker Lint aprovado (✓) e o Terraform Validate ainda em execução (*), no
momento em que foi disparado. O resultado final dele está na captura C8.

## terraform-plan.yml
Gatilho: workflow_dispatch (input: terraform_dir)
Steps: checkout → credenciais AWS (arquivo 600, validação + sts) → setup-terraform → init → fmt-check
       → validate → validação da chave SSH e do IP + plan → resumo (só recursos e ações)
Secrets necessários: AWS, MOODLE_KEY, IP, TF_VAR_DB_PASSWORD, TF_VAR_MOODLE_ADMIN_PASSWORD
Status no código: IMPLEMENTADO (não é stub — sem on:{} nem if:false); sem apply/destroy
Observação: o CI roda com -backend=false e sem o tfstate local, então o plano lista
            os recursos como "create". Ele comprova a configuração e a autenticação,
            não a diferença em relação à infraestrutura já existente.
Execução no GitHub: PENDENTE — requer execução manual via workflow_dispatch com secrets configurados

## health-check.yml
Gatilho: workflow_dispatch (input: moodle_url)
Steps: checkout → chmod +x → executa health-check.sh com a URL de input
Status no código: IMPLEMENTADO e funcional
Execução no GitHub: PENDENTE — requer URL do Moodle como input

## Secrets necessários no GitHub (não revelados)
- AWS (bloco do Learner Lab: aws_access_key_id, aws_secret_access_key, aws_session_token)
- MOODLE_KEY (chave pública SSH → TF_VAR_ec2_public_key)
- IP (IP público IPv4 → TF_VAR_ssh_allowed_cidr, com /32)
- TF_VAR_DB_PASSWORD (→ TF_VAR_db_password)
- TF_VAR_MOODLE_ADMIN_PASSWORD (→ TF_VAR_moodle_admin_password)
