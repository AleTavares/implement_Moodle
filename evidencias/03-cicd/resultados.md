# Evidências — CI/CD (GitHub Actions)
Data: 04/12/2026

## terraform-validate.yml
Gatilho: push/PR em main (paths: terraform/**)
Steps: checkout → setup-terraform → init -backend=false → fmt-check → validate
Status no código: IMPLEMENTADO e funcional
Execução no GitHub: VERIFICAR na aba Actions (disparou em commits que tocaram terraform/)

## docker-lint.yml
Gatilho: push/PR em main (paths: docker/**)
Steps: checkout → hadolint → docker compose config
Status no código: IMPLEMENTADO e funcional
Execução no GitHub: VERIFICAR na aba Actions

## terraform-plan.yml
Gatilho: workflow_dispatch (input: terraform_dir)
Steps: checkout → configure-aws-credentials → setup-terraform → init → fmt-check → validate → plan → show
Secrets necessários: AWS_ACCESS_KEY_ID, AWS_SECRET_ACCESS_KEY, AWS_SESSION_TOKEN,
                    TF_VAR_ec2_public_key, TF_VAR_db_password, TF_VAR_moodle_admin_password
Status no código: IMPLEMENTADO (não é stub — sem on:{} nem if:false)
Execução no GitHub: PENDENTE — requer execução manual via workflow_dispatch com secrets configurados

## health-check.yml
Gatilho: workflow_dispatch (input: moodle_url)
Steps: checkout → chmod +x → executa health-check.sh com a URL de input
Status no código: IMPLEMENTADO e funcional
Execução no GitHub: PENDENTE — requer URL do Moodle como input

## Secrets necessários no GitHub (não revelados)
- AWS_ACCESS_KEY_ID
- AWS_SECRET_ACCESS_KEY
- AWS_SESSION_TOKEN
- TF_VAR_ec2_public_key
- TF_VAR_db_password
- TF_VAR_moodle_admin_password
