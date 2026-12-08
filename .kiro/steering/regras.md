---
inclusion: always
---
# Regras do projeto (curtas de propósito para economizar tokens)

- Fonte da verdade: `.kiro/specs/moodle-aws/design.md` e os arquivos em `.kiro/specs/moodle-aws/files/` (já validados).
- **Não gere nem reescreva código.** Copie os arquivos de `files/` com `cp` exatamente como as tasks mandam. Não abra os arquivos de `files/` para lê-los, a menos que uma verificação falhe.
- Não leia `docs/*.md` (exceto `docs/architecture-design-template.md`, na task 7), `tests/*`, `README.md` nem `CHALLENGE.md`.
- Não altere `docker/docker-compose.yml`, `tests/`, `README.md`, `CHALLENGE.md`, `scripts/health-check.sh` nem os workflows `terraform-validate.yml`, `docker-lint.yml` e `health-check.yml`.
- Nenhuma task usa credenciais AWS: não rode `terraform plan/apply`, `aws` nem `scripts/lab-session.sh` com subcomando.
- Não faça commit nem push.
- Se uma verificação falhar: pare e reporte o erro em até 5 linhas. Não tente outra abordagem por conta própria.
- Respostas curtas: não resuma o que copiou nem o que escreveu.
