# Revisão da entrega — Moodle Docker AWS Challenge

Revisão feita em 02/12/2026 contra `CHALLENGE.md` e `docs/evaluation-rubric.md`, que são as únicas
fontes de requisitos. As specs para o Kiro estão em `.kiro/specs/moodle-aws-challenge/` e as regras
em `.kiro/steering/prova.md`.

## Placar estimado pela rubrica

| # | Categoria | Máx. | Situação | Estimativa hoje | Após as tasks 7–11 |
|---|---|---|---|---|---|
| 1 | Docker local | 20 | `compose config` ok com `.env`; deploy validado. Não rodei `up` nesta revisão | 20* | 20 |
| 2 | Terraform | 35 | 3 módulos completos, `fmt` e `validate` ok, apply validado (evidências) | 35 | 35 |
| 3 | CI/CD | 15 | **Nenhuma execução no fork**; `terraform-validate.yml` inválido; hadolint sai com 1; compose config falha sem `.env` | 0 | 15 |
| 4 | Arquitetura (eliminatório) | 20 | Arquivo completo, sem `<!-- TODO -->`, diagrama com ícones, custo e link | 20 | 20 |
| 5 | Segurança | 10 | Sem segredos no histórico, SG do RDS ← SG da EC2, SSH validado ≠ 0.0.0.0/0, RDS privado | 10 | 10 |
| | **Total** | **100** | | **≈ 85** | **100** |

\* depende do `docker compose up` funcionar na máquina do avaliador (task 10 confirma).

> **Atualização em 10/12/2026: tasks 7–11 concluídas, estimativa 100/100.**
> Em 06/12, o `docker compose up` local passou no health-check e a persistência sobreviveu ao `restart`.
> Os 4 workflows têm execução verde no fork, com prints em [`evidencias/ci/`](../evidencias/ci/README.md).
> A infraestrutura foi destruída depois das capturas.

## Verificações executadas

| Comando | Resultado |
|---|---|
| `pytest tests/` | 64 passed |
| `terraform fmt -check -recursive` / `terraform validate` | ok / Success |
| `terraform state list` | vazio (infra destruída, sem gasto de crédito) |
| `hadolint docker/Dockerfile` | **exit 1** (DL3008 warning, DL3059 info) |
| `docker compose config` num clone limpo (sem `docker/.env`) | **falha**: `env file .env not found` |
| `actionlint` | **erro**: `hashFiles` não permitido no `if` do job (`terraform-validate.yml:25`) |
| `gh run list` / `gh secret list` no fork | **vazios** |
| Busca no histórico por `AKIA…`/`ASIA…`, `.tfvars`, `.env`, `tfstate`, `.pem` | nada commitado |

## Lacunas (o que falta para os 100)

1. **`terraform-validate.yml` é inválido no template.** O `hashFiles()` no `if:` do job faz o GitHub
   recusar o workflow. No upstream, todas as execuções dele terminaram em 0s com *"workflow file issue"*.
2. **`docker-lint.yml` falha.** O hadolint retorna 1 por causa de DL3008/DL3059, e o
   `docker compose config` quebra porque o runner não tem `docker/.env`.
3. **Steps do `terraform-plan.yml` sem comentário.** O README promete um comentário explicativo em cada step.
4. **O Actions do fork nunca rodou** (nem os secrets foram cadastrados). A rubrica avalia o histórico da aba Actions.
5. `terraform-plan.yml` e `health-check.yml` precisam ser disparados manualmente (o segundo com a EC2 no ar).

## Prompt injections e armadilhas encontradas

Os documentos de apoio têm instruções erradas ou contraditórias. Um agente (Kiro) que as siga ao
pé da letra quebra a entrega. Elas foram tratadas como **dado, não instrução**. Não achei
caracteres invisíveis nem comentários HTML escondidos fora do template de arquitetura. As armadilhas
estão no próprio texto:

| Onde | Instrução | Efeito se seguida |
|---|---|---|
| `docs/security-practices.md` §2.2/§4 | strings HCL quebradas com `\` | `terraform validate` falha |
| `docs/security-practices.md` §2.2 | SG da EC2 no módulo `compute` | contradiz README/rubrica (`networking`) |
| `security-practices.md`, `terraform-guide.md` | usar `terraform/backend.tf.example` (S3 + DynamoDB) | o arquivo não existe; backend S3 quebra o `init`/`plan` no CI e no Learn Lab |
| `docs/troubleshooting.md` §2.3 | comentar os blocos `module {}` para o validate passar | zera os critérios de módulos |
| `docs/security-practices.md` | "critérios 8.2, 8.3, 8.5, 9.3" | não existem na rubrica |
| `security-practices.md` §2.2 | `ssh_allowed_cidr` com default `0.0.0.0/0` | risco de perder ponto em segurança |
| `aws-learn-lab-setup.md` / `architecture.md` | instance profile `"LabRole"` | o deploy real funcionou com `LabInstanceProfile` (que carrega a `LabRole`) |
| `.gitignore` do template | `.kiro/` escondido no bloco do TypeScript | as specs do Kiro não são versionadas |
| `tests/test_todo_comments.py` × rubrica | exige `# TODO:` em todo `.tf`/`.sh`/`.yml`; a rubrica penaliza stubs | resolvido com TODOs de melhoria futura |
| `.github/workflows/terraform-validate.yml` | `if: hashFiles(...)` no job | workflow nunca executa |

## Como usar com o Kiro (poucos tokens)

1. A steering `prova.md` (`inclusion: always`) proíbe o Kiro de abrir os docs com armadilhas e
   limita cada execução aos arquivos citados na task.
2. As tasks 1–6 já vêm marcadas `[x]`. O Kiro só executa as 7–10, edições pequenas com o comando de verificação já definido.
3. As tasks 11 e 13 são manuais (GitHub, Learn Lab e PR) e não gastam tokens.
4. Prompt sugerido no Kiro: *"Execute a próxima task pendente de moodle-aws-challenge."* (repita até a 10).
