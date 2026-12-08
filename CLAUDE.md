# Instruções para o Claude Code

Siga todas as regras de @.kiro/steering/projeto.md

## Processo

- Specs em `.kiro/specs/<nome>/{requirements,design,tasks}.md`.
- Trabalhe em fases: spec → aprovação do usuário → código → verificação. Marque as tarefas no `tasks.md` conforme forem concluídas.
- Nunca marque `[x]` em tarefa que falhou: registre a falha e o motivo na própria tarefa.

## Comunicação

- Responda em PT-BR. Este é um projeto de aprendizado: explique os termos técnicos e o porquê de cada decisão.

## Credenciais

- Só leia ou edite `terraform/terraform.tfvars` quando o usuário autorizar explicitamente.
- Nunca leia `docker/.env`, `~/.aws` ou `~/.ssh`.

## Git

- Não faça commit nem push sem o usuário pedir.
- Quando pedir: `git add` listando os arquivos (nunca `git add .`), Conventional Commits e a linha `Co-Authored-By`.

## Comandos

- `terraform plan` e `apply` são executados só pelo usuário.
- O Claude Code roda `terraform fmt`, `terraform init -backend=false`, `terraform validate` e `pytest tests/`.
