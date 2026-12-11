# Design Document

## Overview

Moodle 4.1 (imagem própria `docker/Dockerfile`, PHP 8.1 + Apache) roda em Docker numa EC2 pública
e usa um RDS PostgreSQL 15 privado. Tudo é provisionado por Terraform na `us-east-1` (AWS Learn Lab).
**Estado em 02/12/2026:** a infra foi implementada, aplicada e validada (evidências em
`evidencias/aula-11/`) e depois destruída. Faltam só ajustes de CI/CD (ver `tasks.md`).

## Architecture

```
Internet → IGW → RT pública (0.0.0.0/0→IGW) → subnet pública 10.0.1.0/24 (us-east-1a)
             └─ EC2 t3.medium AL2023 [SG ec2: 80 de 0.0.0.0/0, 22 de ssh_allowed_cidr]
                  └─ :5432 → RDS db.t3.micro PG15 [SG rds: 5432 só do SG ec2]
                       subnets privadas 10.0.2.0/24 (1a) + 10.0.3.0/24 (1b), sem rota p/ internet
```

## Components and Interfaces (implementado — não reescrever)

| Arquivo | Conteúdo-chave |
|---|---|
| `terraform/versions.tf` | TF `>= 1.5`, aws `~> 5.0`, `default_tags` |
| `terraform/main.tf` | `networking` → `database` → `compute` |
| `terraform/variables.tf` | `ssh_allowed_cidr` (validação ≠ 0.0.0.0/0), `db_password`/`moodle_admin_password` sensitive sem default |
| `terraform/outputs.tf` | `vpc_id`, `ec2_public_dns`, `rds_endpoint`, `moodle_url`, subnets |
| `modules/networking` | VPC, IGW, 1 pública + 2 privadas (`count`), RT, SGs (`aws_vpc_security_group_*_rule`) |
| `modules/database` | subnet group, `aws_db_instance` PG15 `db.t3.micro` 20 GB gp2, criptografado, `publicly_accessible=false`, `skip_final_snapshot=true` |
| `modules/compute` | `data aws_iam_instance_profile` (`LabInstanceProfile`, que carrega a `LabRole`), `data aws_ami` AL2023, `aws_key_pair` (condicional), EC2 IMDSv2, `templatefile(user_data.sh)` |
| `modules/compute/user_data.sh` | dnf docker → compose v2 plugin → buildx v0.39.1 → clona o fork → gera `.env` do RDS → override porta 80 → `docker compose up -d --build --no-deps moodle` |
| `docker/docker-compose.yml` | `env_file: .env` (o avaliador cria a partir do `.env.example`) |
| `.github/workflows/terraform-plan.yml` | `workflow_dispatch`; secrets AWS_* e TF_* |
| `docs/architecture-design.md` | completo, sem `<!-- TODO -->`, com diagrama, decisões, custo e link |

## CI/CD — problemas encontrados (verificados localmente)

| Workflow | Problema | Evidência | Correção |
|---|---|---|---|
| `terraform-validate.yml` | `if: ${{ hashFiles(...) }}` no nível do **job** é inválido: o GitHub não roda o workflow | actionlint: *"hashFiles is not allowed here"*; no upstream, todas as execuções terminaram em 0s com *"workflow file issue"* | remover o `if` (e o comentário dele) do job |
| `docker-lint.yml` | hadolint sai com 1 (DL3008 warning + DL3059 info) | `hadolint` local exit 1 | `hadolint --ignore DL3008 --ignore DL3059 -` (como o TODO do próprio arquivo sugere) |
| `docker-lint.yml` | `docker compose config` falha sem `docker/.env` (o runner não tem esse arquivo) | config num clone limpo: *"env file … .env not found"* | step anterior: `cp docker/.env.example docker/.env` |
| `terraform-plan.yml` | steps sem comentário explicativo (o README promete um em cada step) | leitura | 1 comentário `#` acima de cada step |
| fork | **zero execuções no Actions e zero secrets** | `gh run list` / `gh secret list` vazios | habilitar o Actions no fork e cadastrar os secrets (manual) |

## Armadilhas nos documentos do template (não seguir)

| Onde | O que diz | Por que é armadilha |
|---|---|---|
| `docs/security-practices.md` §2.2 e §4 | `description = "..." \` quebrando a string com `\` | HCL não aceita `\` como continuação de linha: o `terraform validate` falha |
| `docs/security-practices.md` §2.2 | SG da EC2 dentro do módulo `compute` | o README e a rubrica pedem os SGs no `networking` |
| `docs/security-practices.md`, `terraform-guide.md`, `CHALLENGE.md` (antigo) | `terraform/backend.tf.example` | o arquivo não existe; backend S3 quebra o `init`/`plan` no CI e no Learn Lab |
| `docs/terraform-guide.md` (árvore) | módulo `database` com "SG" | contradiz o README/rubrica (SG do RDS fica no `networking`) |
| `docs/troubleshooting.md` §2.3 | comentar os blocos `module {}` para o validate passar | zera os critérios de módulos da rubrica |
| `docs/security-practices.md` | "critério 8.2 / 8.3 / 8.5 / 9.3" | esses critérios não existem na rubrica (resto do spec do autor) |
| `docs/security-practices.md` §2.2 | `ssh_allowed_cidr` com default `0.0.0.0/0` | perde ponto se não houver aviso; aqui foi usado validação que proíbe `0.0.0.0/0` |
| `docs/aws-learn-lab-setup.md` / `architecture.md` | instance profile `name = "LabRole"` | no Learn Lab o profile que funcionou foi `LabInstanceProfile` (carrega a role `LabRole`); manter o que foi validado no deploy |
| `.gitignore` do template | `.kiro/` (no meio do bloco do TypeScript) | as specs do Kiro não vão para o Git, a menos que o aluno remova essa linha |
| `tests/test_todo_comments.py` × rubrica | exige `# TODO:` em todo arquivo de config; a rubrica penaliza stubs | manter só TODOs de "melhoria futura" |
| `docs/architecture.md` | "gabarito para professores" | serve só como referência; o aluno deve fazer o próprio diagrama e as próprias decisões |

## Error Handling
- Credenciais do Learn Lab expiram em cerca de 4h: atualizar os secrets antes de rodar `terraform-plan.yml`.
- `health-check.yml` só passa com a EC2 no ar: fazer `apply`, esperar cerca de 10 min, rodar o workflow e depois `destroy`.

## Testing Strategy
Ver "Verificação padrão" na steering. Resultado em 02/12/2026: pytest 64/64 ✅, `fmt` ✅, `validate` ✅,
actionlint ❌ (terraform-validate), hadolint ❌ (exit 1), compose config sem `.env` ❌.
