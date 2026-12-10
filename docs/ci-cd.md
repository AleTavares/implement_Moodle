# CI/CD — GitHub Actions

Guia dos workflows em `.github/workflows/` e da configuração necessária no GitHub. Spec: `.kiro/specs/ci-terraform-plan/`.

## Os 4 workflows

| Workflow | Gatilho | O que valida |
|---|---|---|
| `docker-lint.yml` | push e pull request que alterem `docker/**` | Lint do `Dockerfile` com hadolint e sintaxe do `docker-compose.yml` (`docker compose config`) |
| `terraform-validate.yml` | push e pull request na `main` que alterem `terraform/**` | Formatação (`terraform fmt -check -recursive`) e sintaxe/tipos (`terraform validate`), sem acessar a AWS |
| `terraform-plan.yml` | manual (`workflow_dispatch`) | `terraform plan` contra a conta do Learn Lab; publica o plano no resumo da execução. Nunca faz `apply` |
| `health-check.yml` | manual (`workflow_dispatch`) | Executa `scripts/health-check.sh` contra a URL do Moodle informada |

Os dois primeiros rodam sozinhos e não precisam de nenhuma configuração. Os dois manuais dependem da AWS: o plan, das credenciais do Lab; o health check, da EC2 ligada.

## Secrets e variables

Cadastre em **Settings → Secrets and variables → Actions**:

- **Secret** (aba *Secrets*): valor cifrado. O GitHub mascara o valor nos logs (aparece `***`) e ninguém consegue lê-lo de volta pela interface, nem o dono do repositório. Use para senhas, chaves e credenciais.
- **Variable** (aba *Variables*): valor em texto puro, visível nos logs e para quem tem acesso ao repositório. Use para configuração não sigilosa.

### Secrets (8)

| Nome | Conteúdo | Exemplo de formato |
|---|---|---|
| `AWS_ACCESS_KEY_ID` | Access Key do Lab ("AWS Details") | `ASIA...` |
| `AWS_SECRET_ACCESS_KEY` | Secret Access Key do Lab | 40 caracteres |
| `AWS_SESSION_TOKEN` | Session Token do Lab (obrigatório no Lab) | `IQoJ...` (muito longo) |
| `TF_DB_USERNAME` | usuário master do RDS (`db_username`) | `moodleadmin` |
| `TF_DB_PASSWORD` | senha master do RDS (`db_password`) | 8 a 41 caracteres, sem `/`, `@`, `"`, `'` ou espaço |
| `TF_EC2_PUBLIC_KEY` | chave pública SSH no formato OpenSSH (`ec2_public_key`) | `ssh-ed25519 AAAA... usuario@maquina` |
| `TF_MOODLE_ADMIN_PASSWORD` | senha do admin do Moodle (`moodle_admin_password`) | 8+ caracteres com maiúscula, minúscula, número e especial, sem `'` |
| `TF_SSH_ALLOWED_CIDR` | seu IP público com `/32` (`ssh_allowed_cidr`) | `203.0.113.10/32` |

### Variables (2)

| Nome | Conteúdo | Exemplo |
|---|---|---|
| `TF_PROJECT_NAME` | prefixo dos recursos (`project_name`) | `moodle-ads` |
| `TF_DB_NAME` | nome do banco inicial (`db_name`) | `moodle` |

Use os mesmos valores do seu `terraform/terraform.tfvars` local, para o plan do CI corresponder ao seu `apply`. `aws_region` e `ec2_instance_type` não precisam ser cadastrados: o CI usa o `default` do projeto.

No workflow, cada valor vira uma variável de ambiente `TF_VAR_<nome>` (ex.: `TF_VAR_db_password`), que o Terraform lê automaticamente, sem arquivo `.tfvars` no runner.

> ⚠️ **As credenciais do Lab expiram em ~4 horas.** Antes de cada execução do `terraform-plan.yml`, inicie o Lab, abra **AWS Details** e atualize os 3 secrets AWS (`AWS_ACCESS_KEY_ID`, `AWS_SECRET_ACCESS_KEY`, `AWS_SESSION_TOKEN`). Com credenciais vencidas, o step "Configurar credenciais AWS" falha com `ExpiredToken`.

Se faltar algum secret ou variable, o primeiro step do plan falha e lista os nomes que faltam.

## Como disparar os workflows manuais

O botão **Run workflow** só aparece quando o arquivo do workflow existe na branch padrão (`main`). Em uma branch de feature, o workflow não aparece na aba Actions até o merge.

**`terraform-plan.yml`**

1. Atualize os 3 secrets AWS (ver aviso acima).
2. Aba **Actions** → **Terraform Plan** → **Run workflow** → branch `main` → **Run workflow**.
3. Ao terminar, abra a execução: o plano aparece no **Summary**. Senhas e chave pública aparecem como `(sensitive value)`, e o CIDR do SSH como `***`.

**`health-check.yml`**

1. Com a EC2 ligada, pegue a URL com `terraform output ec2_public_dns`.
2. Aba **Actions** → **Moodle Health Check** → **Run workflow** → preencha `moodle_url` com `http://<ec2_public_dns>` (HTTP, sem HTTPS) → **Run workflow**.

## Limitações conhecidas

- **State vazio no runner:** o projeto não tem backend remoto, e o state fica só na máquina do aluno. No runner o state começa vazio, então o plan sempre mostra a criação de todos os recursos (`Plan: 13 to add`), mesmo que a infraestrutura já exista. Em produção, um backend S3 com lock em DynamoDB resolveria isso.
- **O `tfplan` não é publicado como artifact:** o arquivo contém as senhas em texto puro, e qualquer pessoa com acesso de leitura ao repositório poderia baixá-lo. Ele existe só dentro do runner, que é destruído ao fim do job.
- **Chaves de acesso em secrets:** em produção, o ideal é OIDC (a AWS confia no GitHub e emite credenciais por execução, sem secrets), mas isso exige criar uma IAM role, o que o Learn Lab não permite.
