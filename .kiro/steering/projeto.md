---
inclusion: always
---

# Projeto: Moodle Docker AWS Challenge (DevOps — ADS UniFAAT)

Regras fixas para todas as specs deste repositório. Referências oficiais (consulte só quando necessário):
`CHALLENGE.md`, `docs/evaluation-rubric.md`, `docs/terraform-guide.md`, `docs/security-practices.md`.

## 1. Forma de trabalho

- Escreva specs, documentação e comentários de código em **português (PT-BR)**.
- **Escopo fechado:** altere apenas os arquivos citados no prompt ou na spec.
- Em pedidos de ajuste, altere **só os trechos citados**; não reescreva documentos inteiros.
- Não grave saídas de comandos em arquivos dentro do repositório. Não faça commit nem push (o usuário faz).
- Uma tarefa que falhou **não pode** ser marcada `[x]`: registre a falha e o motivo na própria tarefa.
- Se um comando depender de serviço indisponível (Docker Desktop fechado, credenciais AWS expiradas), **pare e avise**; não contorne.
- Verificação final de toda spec: `pytest tests/`.

## 2. Ambientes e sintaxe de comandos

- O agente que gera o código (Kiro até a spec `terraform-rede-banco`; Claude Code a partir daí) executa comandos no terminal **WSL (bash)**, onde estão o Terraform (`/usr/bin/terraform`) e o AWS CLI. O agente roda apenas `terraform fmt`, `init`, `validate` e `pytest` (não precisam de credenciais). `terraform plan` e `apply` são executados **só pelo usuário**.
- GitHub Actions roda em `ubuntu-latest`: comandos em workflows e scripts `.sh` são **sempre bash**. Nunca use `Get-Content`, `Select-String` ou outra sintaxe PowerShell em workflows ou `.sh`.
- Arquivos `.sh` devem ter final de linha **LF**.

## 3. Testes do template — não quebrar

- Todo `.yml`, `.yaml`, `.tf` e `.sh` dentro de `docker/` e `terraform/` (exceto `terraform/versions.tf`) precisa de **ao menos um `# TODO:`**. Use TODOs de **melhoria futura** (ex.: `# TODO: em produção, habilitar Multi-AZ`); nunca deixe um recurso realmente pendente.
- Cada módulo `terraform/modules/{networking,compute,database}` contém `main.tf`, `variables.tf` e `outputs.tf`.
- O `docker/Dockerfile` mantém `pdo_pgsql` e as demais extensões de `MANDATORY_EXTENSIONS`.
- Todo step de workflow tem `name:` e um comentário explicativo acima.

## 4. Restrições do AWS Learn Lab (violar = `AccessDenied` no apply)

- **Proibido declarar:** `aws_iam_role`, `aws_iam_user`, `aws_iam_instance_profile`, `aws_iam_role_policy`, `aws_route53_*`, `aws_acm_*`, `aws_cloudfront_*`.
- IAM da EC2: `data "aws_iam_instance_profile"` com `name = "LabInstanceProfile"`.
- Região `us-east-1`. AZs: `us-east-1a` e `us-east-1b` (confirmadas na conta).
- Acesso só por HTTP (porta 80) no DNS público da EC2. Sem HTTPS, Route 53 ou CDN.
- Credenciais são temporárias (com `aws_session_token`) e **nunca** são escritas em arquivos do repositório.

## 5. Terraform

- Estrutura: `terraform/{versions.tf, main.tf, variables.tf, outputs.tf, terraform.tfvars.example}` + `terraform/modules/{networking,database,compute}/`.
- Provider `hashicorp/aws` `~> 5.0`; `required_version = "~> 1.9"` (local 1.16; o CI usa a versão mais recente).
- Rodar sempre `terraform fmt -recursive` e `terraform validate` antes de concluir.
- `.gitignore` deve cobrir, **antes do primeiro `terraform init`**: `.terraform/`, `*.tfstate`, `*.tfstate.*`, `tfplan`, `*.tfplan`, `crash.log`. O `.terraform.lock.hcl` **é versionado**.
- Arquitetura (referência: `docs/architecture.md`):
  - VPC `10.0.0.0/16`, `enable_dns_hostnames = true`.
  - Subnet pública `10.0.1.0/24` (`us-east-1a`, `map_public_ip_on_launch = true`); privadas `10.0.2.0/24` (`us-east-1a`) e `10.0.3.0/24` (`us-east-1b`).
  - Internet Gateway + route table pública (`0.0.0.0/0 → IGW`) associada à subnet pública.
  - Security groups no módulo `networking`. SG EC2: 80 de `0.0.0.0/0`, 22 de `var.ssh_allowed_cidr`, egress total. SG RDS: 5432 **somente a partir do SG da EC2** (referência por security group, nunca CIDR).
  - EC2 `t3.medium`, Amazon Linux 2023 (AMI via data source), `aws_key_pair` com `var.ec2_public_key`, IMDSv2 obrigatório (`metadata_options { http_tokens = "required" }`).
  - RDS PostgreSQL 15, `db.t3.micro`, 20 GB, `publicly_accessible = false`, `multi_az = false`, `skip_final_snapshot = true`, subnet group com as duas subnets privadas.
- Nomes obrigatórios:
  - Variáveis raiz: `aws_region`, `project_name`, `ec2_instance_type`, `ec2_public_key`, `ssh_allowed_cidr`, `db_username`, `db_password`, `db_name`, `moodle_admin_password`.
  - Outputs raiz: `ec2_public_dns`, `rds_endpoint`, `vpc_id`.
  - Outputs `networking`: `vpc_id`, `public_subnet_id`, `private_subnet_ids`, `ec2_security_group_id`, `rds_security_group_id`. `compute`: `ec2_public_dns`, `ec2_instance_id`. `database`: `rds_endpoint`, `rds_port`.
- Segredos: `db_username`, `db_password`, `ec2_public_key` e `moodle_admin_password` com `sensitive = true` e **sem `default`**. `ec2_public_key` é `string` com `description` dizendo "chave pública no formato OpenSSH".
- Atenção: o exemplo de `docs/security-practices.md` usa `\` para quebrar uma string — isso **não é HCL válido**; não copie.
- `terraform.tfvars` nunca é versionado; `terraform.tfvars.example` só tem nomes e placeholders.

## 6. Deploy do Moodle na EC2 (módulo compute)

- O repositório é **privado**: a EC2 **não clona** o repositório e nenhum token vai no `user_data`.
- `terraform/modules/compute/user_data.sh` é um template (`templatefile()`) que recebe o conteúdo de `docker/Dockerfile` e `docker/docker-compose.prod.yml` via `file()` e os grava em `/opt/moodle/`. No template, variáveis de shell usam `$${VAR}` para não serem interpretadas pelo Terraform.
- Limite do `user_data`: 16 KB. Se ultrapassar, usar `user_data_base64 = base64gzip(...)`.
- `docker/docker-compose.prod.yml`: apenas o serviço `moodle` (porta `80:80`, `env_file: .env`, volumes nomeados), **sem** serviço `db` (o banco é o RDS). O `docker-compose.yml` local não muda.
- O script: `set -euo pipefail`, log em `/var/log/user-data.log`; instala Docker via `dnf`; baixa os plugins **Compose v2** e **buildx** dos releases oficiais em `/usr/local/lib/docker/cli-plugins/`; cria `/opt/moodle/.env` apontando para o RDS; executa `docker compose up -d --build`.
- Instalação **automática** do Moodle: `php admin/cli/install.php --non-interactive --agree-license --lang=en` como `www-data` dentro do contêiner, **somente se `config.php` não existir** (idempotente). `wwwroot = http://<public-hostname>`, obtido via IMDSv2.
- Para o Moodle, o host do banco é `aws_db_instance.address` (sem porta).
- Documentar no `docs/architecture-design.md` que senhas no `user_data` são uma limitação do Lab (em produção: Secrets Manager ou SSM Parameter Store).

## 7. CI/CD

- `docker-lint.yml` e `terraform-validate.yml` devem continuar verdes.
- `terraform-plan.yml`: `workflow_dispatch`; `aws-actions/configure-aws-credentials@v4` com `aws-session-token`; variáveis do Terraform via secrets `TF_VAR_*` (o `terraform.tfvars` não existe no runner).
