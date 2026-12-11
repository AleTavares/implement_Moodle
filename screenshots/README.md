# Evidências da prova

| # | Evidência | Arquivo |
|---|---|---|
| 1 | Moodle local em `http://localhost:8080` | [01-moodle-localhost.png](01-moodle-localhost.png) |
| 1 | `docker compose ps` + `.env` ignorado pelo Git | [01-docker-compose-ps.png](01-docker-compose-ps.png) |
| 2 | `terraform fmt -check -recursive` e `terraform validate` | [02-terraform-fmt-validate.png](02-terraform-fmt-validate.png) |
| 2 | `terraform plan` sem erros e `terraform output` (após o apply da topologia final) | [03-terraform-plan.png](03-terraform-plan.png) |
| 4 | `terraform-plan.yml` executado em Pull Request (Actions) | [04-actions-terraform-plan-pr.png](04-actions-terraform-plan-pr.png) |
| 4 | Plano publicado como comentário na PR #2 (também na PR #1) | [05-pr-plan-comment.png](05-pr-plan-comment.png) |
| 6 | `pytest -v` (50 passed; as 14 falhas são de `test_todo_comments.py`, ver `docs/analise-prova.md` item I6) | [06-pytest.png](06-pytest.png) |
| 2 | Moodle na AWS: health check, EC2 `t3.micro` com `LabInstanceProfile` e as 4 subnets | [07-moodle-aws.png](07-moodle-aws.png) |
