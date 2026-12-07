# Histórico de conversa com o Kiro

Registro resumido das sessões de trabalho com o Kiro (IDE com agente de IA) neste projeto. Cada item traz o pedido da aluna, o que o Kiro fez e o resultado.

**Sobre este arquivo:**
- É um resumo, não a transcrição literal. O log bruto da sessão não foi copiado porque contém dados que não podem ser publicados: ID completo da conta AWS, identificador da sessão do Learner Lab com nome pessoal, e-mail, IP público e identificadores de chave.
- Contas AWS aparecem mascaradas (`********7041` e `********8531`).
- As fases 1 a 3 vêm do resumo automático que o Kiro gera quando a conversa fica longa. Por isso têm menos detalhe que as fases seguintes.
- O Kiro não executou `terraform apply` nem `terraform destroy`: o ambiente bloqueou esses comandos, e a aluna os executou no próprio terminal.

---

## Fase 1 — Revisão das evidências e da documentação (início de dezembro de 2026)

| # | Pedido | O que o Kiro fez | Resultado |
|---|---|---|---|
| 1 | Corrigir a tabela e a contagem de imagens em `docs/evidencias/README.md` | Reorganizou a tabela e corrigiu a contagem de PNGs | Índice consistente |
| 2 | Registrar a aprovação de `08-instance-profile.png` | Mudou a imagem de "não revisada" para "aprovada" | Contagem atualizada |
| 3 | Registrar as capturas de identidade mascaradas | Trocou as referências para `07-aws-identify-mascarada.png` e `aws-identity-mascarada-v2.png` | 4 imagens aprovadas |
| 4 | Corrigir a descrição de `08-key-pair-vockey.png` | Mudou para "aprovada com ressalva" | Texto coerente em todas as seções |
| 5 | Registrar a implantação real na AWS | Adicionou a seção "Validação da Implantação Real" em `docs/architecture-design.md` e atualizou o `README.md` | Documentação com EC2 em execução, Moodle acessível e correção do `wwwroot` |
| 6 | Analisar o que faltava com base no `CHALLENGE.md` | Criou `ANALISE-PENDENCIAS.md` com estimativa de nota e estratégias | Pendências: workflows, rotação da chave e `destroy` |
| 7 | Auditoria completa do projeto (somente leitura) | Classificou arquivos para publicação e conferiu o `.gitignore` | `terraform.tfstate`, `terraform.tfvars` e `docker/.env` protegidos |

## Fase 2 — Revisão visual das capturas

| # | Pedido | O que o Kiro fez | Resultado |
|---|---|---|---|
| 8 | Revisar 14 capturas para publicação | Abriu cada imagem e procurou credenciais e dados pessoais | Capturas de consultas AWS, Terraform e `pytest` sem dados sensíveis |
| 9 | Revisar `docker-build-image.png`, `docker-compose-up.png` e `moodle-local.png` | Inspeção visual | `moodle-local.png` mostra um nome pessoal; recomendou mantê-la fora do Git |
| 10 | Auditoria final das 26 PNGs e do `.gitignore` | Confirmou quais arquivos estavam ignorados | `ec2-key-pair.png`, `ebs-gp3-service-quota.png`, `moodle-local.png` e `16-terraform-estatica.txt` ignorados |

## Fase 3 — Incidente da chave SSH e auditoria da AWS

| # | Pedido | O que o Kiro fez | Resultado |
|---|---|---|---|
| 11 | Auditoria do incidente `vockey` e do estado da AWS (somente leitura) | Consultou identidade, Key Pairs, EC2, RDS, VPCs e Security Groups; leu o estado do Terraform | Os recursos do estado (conta `********7041`) não existiam na conta autenticada (`********8531`) |
| 12 | Corrigir conclusões sem prova | Reescreveu `docs/SECURITY-INCIDENT.md`: "não localizado" em vez de "destruído"; risco residual INDETERMINADO; datas corrigidas para 06/12/2026; contas mascaradas | Classificação: PARCIALMENTE MITIGADO |
| 13 | Alinhar `architecture-design.md`, `README.md`, índice e pendências | Separou risco potencial de fato comprovado e corrigiu a contagem de PNGs | Documentos coerentes entre si |
| 14 | Remover caminhos pessoais de `kiro-workflow.md` e avaliar a imagem antiga | Trocou os caminhos por `%USERPROFILE%` e `%APPDATA%`; inspecionou `07-aws-identify.png` | A imagem antiga mostrava os 4 últimos dígitos da conta e foi substituída pela versão mascarada |
| 15 | Atualizar as Specs (`tasks.md`, `requirements.md`, `design.md`) | Trocou as referências da imagem antiga e alinhou as contagens | Nenhuma referência ao nome antigo |

## Fase 4 — Correção de codificação e preparação do commit (06/12/2026)

| # | Pedido | O que o Kiro fez | Resultado |
|---|---|---|---|
| 16 | Remover referências a dois `.txt` corrompidos | Encontrou o índice inteiro com acentos corrompidos (por exemplo `nÃ£o`) e reverteu a conversão | Texto original recuperado, em UTF-8 sem BOM |
| 17 | Revisão corretiva completa | Corrigiu a codificação de 8 arquivos (incluindo saídas de terminal com `ÔÇª` e `├í`), removeu o BOM de 7 `.txt`, recuperou uma linha UTF-16 em `docker-local.txt`, trocou referências a arquivos inexistentes, corrigiu um link relativo e acrescentou notas datadas nas Specs | 55 documentos válidos; `git diff --check` sem erros |
| 18 | "O que falta para concluir?" | Listou: refazer o `git add`, aprovar as PNGs, commit/push, workflows, chave e recursos | Plano de 6 itens |
| 19 | Commit e push | Validou o stage (sem segredos, sem acentos corrompidos), fez o commit `063a4a4` e o push | Branch `feat/terraform-moodle-aws` publicada |

## Fase 5 — GitHub Actions (07/12/2026)

| # | Situação | O que o Kiro fez | Resultado |
|---|---|---|---|
| 20 | `terraform-validate.yml` inválido | Diagnosticou `hashFiles()` no `if` do job e removeu a condição (commit `605a150`) | Workflow aceito pelo GitHub |
| 21 | Secrets salvas em um Environment | Explicou que o job não declarava o Environment; a aluna moveu as secrets para Repository secrets | Secrets disponíveis |
| 22 | Workflows não disparavam | Acrescentou `workflow_dispatch` e o próprio arquivo aos filtros `paths` (commit `458e5b4`) | Terraform Validate #3 e #4 com sucesso |
| 23 | Terraform Plan | A aluna disparou manualmente; o Kiro conferiu os passos pela API do GitHub | Terraform Plan #2 com sucesso |
| 24 | Registro das execuções | Criou `ci-github-actions-2026-12-07.txt` e atualizou a documentação | Evidência de CI publicada |
| 25 | `docker-lint.yml` | Adicionou o disparo manual; rodou o `hadolint` localmente; ignorou a regra DL3008 e passou a falhar só em warning ou erro | Docker Lint #2 com sucesso |
| 26 | Docker Lint voltou a falhar na `main` | Descobriu que a tag `latest` do `hadolint` passou para a v2.16.1, com a regra nova SC2336; trocou `cp -r` por `cp -R` e fixou a versão (commit `c221372`) | Docker Lint #5, #6 e #7 com sucesso |

## Fase 6 — Reimplantação, health check e destroy (07/12/2026)

| # | Etapa | Quem fez | Resultado |
|---|---|---|---|
| 27 | Guardar o estado antigo (conta `********7041`) em `.bak` | Aluna | Estado novo começando vazio |
| 28 | Gerar chave nova ed25519 e importar como `moodle-new` | Aluna (a primeira tentativa falhou com `ExpiredToken`; o Kiro diagnosticou e orientou a renovar as credenciais) | Key Pair `moodle-new` criado |
| 29 | Trocar `key_name` no `terraform.tfvars` local, rodar `init` e `plan` | Kiro | `Plan: 21 to add, 0 to change, 0 to destroy` |
| 30 | `terraform apply` | Aluna (bloqueado para o Kiro) | 21 recursos criados |
| 31 | Testar o Moodle | Kiro | HTTP 200 na raiz e no login; `health-check.sh` com exit 0 |
| 32 | Moodle Health Check no GitHub | Aluna disparou; Kiro conferiu | Execução #2 com sucesso |
| 33 | `fmt -check`, `validate` e `plan` | Kiro conferiu | Os três sem erros |
| 34 | `terraform destroy` | Aluna (bloqueado para o Kiro) | 21 destruídos; o Kiro confirmou na AWS que não sobrou EC2 ativa, RDS nem VPC criada pelo projeto |
| 35 | Registro | Kiro criou `reimplantacao-aws-2026-12-07.txt`, revisou as 6 capturas novas e atualizou README, índice, pendências e incidente (commit `a18027c`) | Os quatro workflows com sucesso |

## Fase 7 — Material de entrega

| # | Pedido | O que o Kiro fez |
|---|---|---|
| 36 | Guia didático para a prova teórica | Criou `GUIA-DO-PROJETO.md`: conceitos, arquitetura, módulos, `user_data.sh`, linha do tempo, CI/CD e perguntas prováveis |
| 37 | Arquivo de entrega | Criou `entrega.md` com os links das evidências; nome, RA e hash final ficaram para a aluna preencher |
| 38 | Histórico de conversa | Criou este arquivo |

---

## Aprendizados registrados durante a conversa

- **Não afirmar sem prova:** "não localizado na conta atual" é diferente de "destruído".
- **Credenciais do Learner Lab expiram:** o erro `ExpiredToken` exige renovar o `~/.aws/credentials` e as secrets do GitHub.
- **Secrets de Environment** só ficam disponíveis para jobs que declaram `environment:`.
- **Filtros `paths`** podem impedir um workflow de rodar. O `workflow_dispatch` permite disparar manualmente.
- **Fixar versões no CI:** a tag `latest` de uma ferramenta pode quebrar o pipeline sem mudança no código.
- **Codificação de texto:** saídas do PowerShell gravadas com a página de código errada viram texto corrompido. O padrão do projeto é UTF-8 sem BOM.
- **Revisar imagens antes de publicar:** capturas podem mostrar nome, conta ou identificadores.