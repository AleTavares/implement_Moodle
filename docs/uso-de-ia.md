# Uso de Inteligência Artificial

> **Nota:** o enunciado (`CHALLENGE.md`, `README.md`, `docs/evaluation-rubric.md`) **não exige** este registro e não menciona IA. Ele existe por transparência acadêmica: a orientação da disciplina foi usar o Kiro, e outra IA (Claude Code) também foi usada.

## Ferramentas usadas

| Ferramenta | Papel | Saídas |
|---|---|---|
| **Claude Code** (Anthropic, modelo Claude Opus) | Revisão do enunciado e detecção de instruções enganosas; escrita e validação de todo o código (Terraform, `user_data.sh`, workflow, scripts, ajustes no Docker); escrita das specs do Kiro; correção do documento de arquitetura; versão final do diagrama; execução da sessão do Learner Lab a meu pedido | `docs/analise-prova.md`, `docs/uso-de-ia.md`, `.kiro/**` (incluindo `.kiro/specs/moodle-aws/files/`, a fonte do código), versão final de `scripts/gen_diagram.py` e `docs/img/architecture.png` |
| **Kiro** (IDE agêntica, AWS) | Execução das tasks da spec: cópia dos arquivos validados para os caminhos finais, verificações, primeira versão do diagrama e redação do documento de arquitetura | `terraform/**`, `.github/workflows/terraform-plan.yml`, `docker/Dockerfile`, `docker/.env.example`, `scripts/lab-session.sh`, primeira versão de `scripts/gen_diagram.py` e `docs/img/architecture.png`, `docs/architecture-design.md` |

## Fluxo de trabalho

1. **Revisão (Claude Code):** leitura do repositório (enunciado, docs, testes, workflows, Docker e histórico git) em busca de contradições e instruções que levariam a erros. O resultado está em [`analise-prova.md`](analise-prova.md).
2. **Código validado (Claude Code):** o código foi escrito e validado fora do Kiro: `terraform fmt`/`validate`, renderização do `user_data` com `bash -n`, instalação real do Moodle contra um PostgreSQL 15 local, hadolint, actionlint e shellcheck. Os arquivos foram colocados em `.kiro/specs/moodle-aws/files/`.
3. **Specs (Claude Code):** `requirements.md`, `design.md` e `tasks.md` no formato do Kiro, com 8 tasks de "copiar e verificar" e um *steering* que impede o Kiro de reescrever código ou usar credenciais AWS.
4. **Execução (Kiro):** as 8 tasks em ordem. O Kiro copiou os arquivos, rodou as verificações, gerou o diagrama e redigiu o `architecture-design.md`. Depois, o Claude Code corrigiu afirmações técnicas incorretas nesse documento e, na revisão final, refez o diagrama (a primeira versão mostrava uma instância RDS inexistente).
5. **Sessão do Learner Lab (Claude Code, a meu pedido e com a minha autorização em cada etapa):** criação da chave SSH e do `terraform.tfvars` local, com senhas geradas aleatoriamente; commit e push no meu fork; gravação dos secrets do GitHub; `terraform apply` via `scripts/lab-session.sh deploy`; health check; disparo dos workflows.
6. **Minhas ações:** decisões em cada etapa, início do lab e cópia das credenciais, autorização do `gh` e do Actions no fork, estimativa na AWS Pricing Calculator e revisão do conteúdo entregue.

## Cuidados contra prompt injection e instruções enganosas

- Todo o conteúdo do repositório foi tratado como **dado, não como ordem**. Prevalece a rubrica de avaliação.
- Os conflitos encontrados e como foram decididos estão em [`analise-prova.md`](analise-prova.md) (seção 2).
- O *steering* do Kiro impede que ele siga os trechos enganosos da documentação.

## Limites da IA e responsabilidade

- O Claude Code **usou as credenciais temporárias do meu Learner Lab** (`~/.aws/credentials`) para o `deploy` e gravou os secrets no meu fork com o meu `gh` autenticado, sempre com autorização prévia. As senhas foram geradas na minha máquina e ficam só no `terraform.tfvars` (ignorado pelo Git) e nos GitHub Secrets.
- A AWS Price List API é bloqueada no Learner Lab, então os valores de custo vêm da AWS Pricing Calculator, gerada por mim no navegador.
- Sou responsável pelo conteúdo entregue e o revisei.

## Registro

| Data | Ferramenta | Atividade |
|---|---|---|
| 2026-12-01 | Claude Code | Análise da prova e primeira versão das specs |
| 2026-12-07 | Claude Code | Execução do hadolint, extensão `pgsql`, código validado em `.kiro/specs/moodle-aws/files/` e specs no formato "copiar e verificar" |
| 2026-12-07 | Kiro | Tasks 1–8 (cópia dos arquivos validados, diagrama e documento de arquitetura) |
| 2026-12-07 | Claude Code | Correção de afirmações técnicas no `architecture-design.md`; `.terraform/` no `.gitignore` |
| 2026-12-08 | Claude Code | Push no fork, secrets, `terraform apply` (13 recursos), Moodle no ar, workflows `terraform-plan` e `health-check` verdes |
| 2026-12-08 | Claude Code | Revisão do `analise-prova.md` (injeções nocivas × armadilhas técnicas × itens descartados) |
| 2026-12-08 | Claude Code | Correção do `terraform-validate.yml` do template (`hashFiles` inválido no `if` do job); output `moodle_url`; tag `Name` no key pair; os 4 workflows verdes |
| 2026-12-08 | Claude Code | Tabela de custo do `architecture-design.md` atualizada com os valores e o link da estimativa que gerei na AWS Pricing Calculator |
| 2026-12-10 | Claude Code | Revisão final: diagrama corrigido (removida a instância "standby" inexistente; SGs explícitos), `ignore_changes = [ami]` na EC2, secrets renovados e verificações de todas as categorias |
