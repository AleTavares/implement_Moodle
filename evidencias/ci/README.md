# Evidências — CI/CD no GitHub Actions

Execuções no fork `MarcosSantt/implement_Moodle`, em 06/12/2026 e 10/12/2026. O Terraform Plan e o
Health Check rodaram com o AWS Learn Lab ativo. Depois das capturas, a infraestrutura foi destruída
com `terraform destroy` (16 recursos).

Como as credenciais do Learn Lab expiram e a EC2 não existe mais, uma nova execução manual do
`terraform-plan.yml` ou do `health-check.yml` vai falhar até que os secrets sejam atualizados e a
infraestrutura seja recriada. Os prints abaixo registram as execuções que passaram.

| # | Arquivo | O que comprova | Critério |
|---|---|---|---|
| 1 | [01-actions-lista.png](01-actions-lista.png) | Os 4 workflows com execução verde na aba Actions | — |
| 2 | [02-terraform-validate.png](02-terraform-validate.png) | `terraform-validate.yml` em push para `main`: `fmt -check` e `validate` passando | 5 pts |
| 3 | [03-docker-lint.png](03-docker-lint.png) | `docker-lint.yml` em push: hadolint sem erros e `docker compose config` válido | 4 pts |
| 4 | [04-terraform-plan.png](04-terraform-plan.png) | `terraform-plan.yml` via `workflow_dispatch`: `Plan: 16 to add, 0 to change, 0 to destroy.` | 4 pts |
| 4b | [04b-terraform-plan-resumo.png](04b-terraform-plan-resumo.png) | Resumo do plano publicado no *Job Summary* | — |
| 5 | [05-health-check.png](05-health-check.png) | `health-check.yml` via `workflow_dispatch` com `moodle_url` da EC2: script com exit 0 | 2 pts |
| 6 | [06-secrets.png](06-secrets.png) | Os 6 secrets cadastrados (só os nomes; o GitHub não exibe valores) | Segurança |
| 7 | [07-moodle-ec2.png](07-moodle-ec2.png) | Moodle respondendo no DNS público da EC2 (assistente de instalação) | — |

## Correções feitas nos workflows do template

1. `terraform-validate.yml`: o `if: hashFiles(...)` no nível do job deixava o workflow inválido
   (o GitHub recusava o arquivo). O `if` foi removido.
2. `docker-lint.yml`: o hadolint ignora DL3008 e DL3059, com a justificativa em comentário, e o
   `docker/.env` é criado a partir do `.env.example` antes do `docker compose config`.
3. Os dois workflows também disparam quando o próprio arquivo muda e aceitam `workflow_dispatch`.
4. `terraform-plan.yml`: cada step tem um comentário explicando o que faz.
