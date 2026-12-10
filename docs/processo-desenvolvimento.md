# Processo de desenvolvimento

O professor exigiu que o código fosse desenvolvido com o Kiro (IDE da AWS) em modo Spec, com o registro das specs em `.kiro/specs/`. Usei o Kiro até os créditos acabarem durante a spec `terraform-rede-banco`.
O restante foi feito com o Claude Code, mantendo o mesmo processo de specs (requisitos → design → tarefas) e o mesmo steering (`.kiro/steering/projeto.md`).

| Parte | Ferramenta | Registro |
|---|---|---|
| Correções do ambiente Docker | Kiro | `.kiro/specs/docker-local-fixes/` |
| Terraform: rede e banco (tarefas 1–9) | Kiro | `.kiro/specs/terraform-rede-banco/` |
| Terraform: verificação final (tarefa 10) e validação de `ssh_allowed_cidr` | Claude Code | `.kiro/specs/terraform-rede-banco/` (`tasks.md`, tarefa 10) |
| Terraform: compute, `user_data.sh` | Claude Code | `.kiro/specs/terraform-compute/` |
| CI/CD (`terraform-plan.yml`) e `docs/ci-cd.md` | Claude Code | `.kiro/specs/ci-terraform-plan/` |
| Documentação de arquitetura e diagrama | Claude Code | `.kiro/specs/docs-arquitetura/` |

A fronteira também aparece no histórico do Git: o commit `4be0e7d` é o último feito com o Kiro.
