# Evidências — Aula 11 (deploy no AWS Learn Lab)

Deploy feito em 27/11/2026 com `terraform apply` a partir de `terraform/`. Depois das capturas, a infraestrutura foi destruída com `terraform destroy`.

| # | Arquivo | O que comprova |
|---|---|---|
| 1 | [01-moodle-instalacao.png](01-moodle-instalacao.png) | Moodle 4.1 respondendo no DNS público da EC2 (assistente de instalação) |
| 2 | [02-terraform-output.png](02-terraform-output.png) | Outputs do Terraform: `moodle_url`, `rds_endpoint`, VPC e subnets |
| 3 | [03-health-check.png](03-health-check.png) | `scripts/health-check.sh` passando contra a EC2 |
| 4 | [04-ec2-running.png](04-ec2-running.png) | EC2 `t3.medium` em execução, 3/3 verificações e IAM `LabRole` via instance profile |
| 5 | [05-rds-disponivel.png](05-rds-disponivel.png) | RDS PostgreSQL `db.t3.micro` disponível |
| 6 | [06-rds-sg-menor-privilegio.png](06-rds-sg-menor-privilegio.png) | SG do RDS com uma única regra de entrada, origem = SG da EC2 (menor privilégio) |
| 7 | [07-rds-nao-publico.png](07-rds-nao-publico.png) | `PubliclyAccessible: False` na VPC do projeto (CloudShell) |

## Problemas encontrados no boot da EC2

1. `compose build requires buildx 0.17.0 or later`: o Docker do Amazon Linux 2023 não traz o plugin buildx. Corrigido instalando o plugin no `user_data.sh` (commit 78563b7).
2. Buscar a versão "latest" do buildx com `curl | grep -m1` derrubava o script por causa do `set -o pipefail` (SIGPIPE no curl). Corrigido fixando a versão `v0.39.1` (commit 754b9fc).

Na print 4 aparece a instância da tentativa anterior como *Encerrado*: o Terraform a substituiu porque o `user_data` mudou (`user_data_replace_on_change = true`).
