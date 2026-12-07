# Tarefas: Moodle Docker AWS Challenge

Este checklist orienta a execução até a entrega da prova. Ele só registra como concluído o que foi **executado e comprovado**. A Spec foi aprovada pela aluna em 25/11/2026.

## Legenda

- `[ ]` não concluída. `[x]` só quando a tarefa foi executada **e** a evidência existe em arquivo. Arquivo criado ou plano proposto não conta.
- **Situação** (vocabulário usado em todas as tarefas):
  - **EXECUTADO E COMPROVADO**: executado, com evidência salva e conferida.
  - **EXECUTADO, SEM EVIDÊNCIA SALVA**: foi feito, mas não há arquivo que o comprove.
  - **PARCIALMENTE CONCLUÍDO**: parte feita e comprovada, parte pendente.
  - **PENDENTE**: nada foi feito.
  - **AGUARDANDO DECISÃO DA ALUNA** e **AGUARDANDO RESPOSTA DO PROFESSOR**.
  - **DEPENDENTE DE AUTORIZAÇÃO EXPLÍCITA** e **DEPENDENTE DO LEARNER LAB**.
- **Req.**: requisitos de `requirements.md` atendidos. **Evidências E1 a E16**: ver "Pendências de entrega ao professor".

## Resumo da situação

| Situação | Tarefas | Total |
|---|---|---|
| CONCLUÍDA (`[x]`, EXECUTADO E COMPROVADO) | 1 a 9, 11, 12, 13, 15, 20, 35 | 15 |
| PARCIALMENTE CONCLUÍDA (`[~]`) | 10, 14, 16, 18, 21, 23 | 6 |
| PENDENTE (`[~]`) | 17, 19, 22, 24 a 34 | 14 |
| **Total** | | **35** |

Marcadores reais no arquivo (contados): 15 `[x]` (1 a 9, 11, 12, 13, 15, 20 e 35), 0 `[-]`, 0 `[ ]` e 20 `[~]` (10, 14, 16, 17, 18, 19, 21, 22, 23 e 24 a 34). Concluídas: 15; não concluídas: 20. A tarefa 9 foi concluída com as quatro evidências aprovadas pela aluna, mantidas as ressalvas registradas nela. A tarefa 2 foi decidida pela aluna (manter o teste e usar TODOs reais); a resposta do professor ainda não foi recebida e **não é bloqueadora**. A tarefa 6 foi concluída e validada conforme as verificações autorizadas (build com cache, sem build sem cache). A tarefa 8 está `[x]` com evidência comprovada, mantida a ressalva do `PassRole`/data source IAM (L3).

"Concluída" nas tarefas 11 a 15 e 20 significa implementada e validada **estaticamente** (`fmt`, `init -backend=false`, `validate`) ou escrita. Nada foi provisionado, planejado (`plan`) nem executado na AWS até a redação deste parágrafo. fica parcial até as evidências estáticas serem recapturadas depois da reversão da EC2 para `t3.micro`. Das evidências de consultas AWS (E16), identidade (`07-aws-identify-mascarada.png`), instance profile (`08-instance-profile.png`), `vockey` (`08-key-pair-vockey.png`) e volume raiz da AMI (`09-ami.txt`) estão comprovados; E16 segue parcial apenas pela validação posterior de `iam:PassRole` e do data source IAM (`iam:GetInstanceProfile`) no `plan`/`apply`.

As tarefas 29 a 32 são condicionais (ver Regras gerais).

## Regras gerais

- Nenhum `terraform apply` ou `destroy` sem ordem explícita. Nenhum `git add`, commit, push ou merge sem pedido. Nenhuma credencial em arquivos. Evidências somente de comandos realmente executados.
- Nenhuma tarefa é marcada `[x]` por depender de arquivo criado, de proposta, de decisão pendente, de aprovação da aluna, de resposta do professor, de autorização ou de provisionamento AWS ainda não feito.
- Tarefas marcadas **LAB** dependem de credenciais e de confirmação no Learner Lab.
- As tarefas 29 a 32 (apply, health check, evidências e destroy) são opcionais pela prova e condicionais à autorização e ao orçamento do Learner Lab. Se não forem realizadas, ficam registradas como não realizadas, e a tarefa 33 passa a depender da 28.
- Política de execução do Terraform: (a) terraform fmt -check, init -backend=false e validate podem ser executados automaticamente pelo Kiro quando a tarefa pedir, pois não acessam a AWS; (b) terraform plan, apply e destroy são executados SEMPRE pela aluna, no próprio terminal; o Kiro não os executa; (c) antes de cada um desses comandos, o Kiro avisa o momento e entrega: por que agora (tarefa e dependência cumprida), pré-requisitos (credenciais do Lab recém-geradas, TF_VAR_* definidas, diretório correto), o comando exato em PowerShell, o que esperar na saída e como interpretá-la, o que a aluna deve devolver (saída sem segredos) e o que não fazer; (d) apply e destroy exigem autorização explícita da aluna, nunca por inferência; (e) senhas e credenciais nunca são gravadas em arquivos, apenas definidas em variáveis de ambiente (TF_VAR_*) no terminal da aluna; (f) se qualquer comando falhar, o Kiro para, pede a saída sem segredos e aguarda instruções.

### Regra de acompanhamento: comunicação e registros para o professor (Req. R23)

- Sempre que uma etapa exigir registrar, documentar, comprovar ou apresentar algo ao professor, isso é **sinalizado explicitamente antes de avançar**.
- O aviso informa **o que** registrar (evidência, captura de tela, relatório, explicação, link ou registro de execução; o `entrega.md` é criado só na tarefa 34, no repositório da disciplina), **em qual arquivo ou local** e **em qual momento**.
- Uma etapa **não é concluída** enquanto houver evidência obrigatória da prova pendente.
- Havendo dúvida sobre o que o professor exige, a dúvida é sinalizada e a confirmação é pedida **antes** de assumir uma interpretação.
- Não se inventa evidência nem se declara execução sem confirmação. Não se envia mensagem ao professor em nome da aluna (apenas rascunhos, enviados por ela). Os critérios originais da prova não são alterados.
- A lista de pendências de entrega fica na seção "Pendências de entrega ao professor" e é atualizada a cada etapa.

## Ordem de execução e dependências (Req. R24)

Ordem obrigatória de publicação e implantação: implementação, validações, revisão de segurança, consolidação das evidências, **autorização**, commit e push, PR e workflows, **autorização**, merge e conferência do publicado, **autorização explícita**, `apply`, health check, registro das evidências, **autorização explícita**, `destroy`, conferência final.

| Tarefa | Depende de |
|---|---|
| 2 | Decisão da aluna (tomada). A resposta do professor ainda não foi recebida e **não é bloqueadora** (complementar) |
| 6 | 4 e 5, decisão da aluna sobre autoria e estética (tomada). A tarefa 2 já foi decidida; o `pytest` roda na tarefa 23 |
| 10 | Decisão da aluna (proposta em `design.md` 7.1) |
| 11 | **2** (a decisão precede os arquivos afetados) |
| 12 | 11, 9 (AZs consultadas) |
| 13 | 12, 9 (RDS consultado) |
| 14 | 7, 8, 9, 10, 12, 13 |
| 15 | 12, 13, 14 |
| 16 | 11 a 15 |
| 17 | 16, 7 (credenciais novas), autorização |
| 18 | 11 a 16 |
| 19 | Ação da aluna, antes da 27 |
| 20 | 12 a 15 (implementação real), resultados de 16 e 17 |
| 21 | 20, autorização |
| 22 | 3, 16, autorização |
| 23 | 2, 11 a 18, 22, e 21 se os documentos do template forem alterados |
| 24 | 20, 22, 23 (arquivos finais), e 21 se os documentos do template forem alterados. Toda alteração autorizada passa por esta revisão antes da publicação |
| 25 | 24 |
| 26 | 1 (aprovada), 25, 35, autorização |
| 27 | 26, 18, 19 |
| 28 | 27, autorização |
| 29 | 28, 17, 7 (credenciais novas), autorização explícita |
| 30 | 29 |
| 31 | 30 |
| 32 | 31, autorização explícita |
| 33 | 28 (ou 32, se o deploy for realizado), autorização para o commit final |
| 34 | 33, autorização explícita |
| 35 | 12, 16, autorização explícita |

Conferência da tabela contra a descrição de cada tarefa: as dependências das tarefas 22 (`3` e `16`) e 23 (`2`, `11 a 18` e `22`) conferem com os respectivos textos, e nenhuma tarefa depende de si mesma nem de uma tarefa posterior. Os critérios de busca de segredos usados pela tarefa 22 são **definidos** na tarefa 24, mas a **execução** da tarefa 24 vem depois da 22. Não há dependência circular. As evidências geradas depois da publicação (tarefas 27 a 32) exigem um commit adicional na tarefa 33.

---

## Fase 0: Base

- [x] **1. Criar e aprovar a Spec** (Req. R20.1, R14.4)
  - **Objetivo:** ter `requirements.md`, `design.md` e `tasks.md` consistentes e aprovados pela aluna.
  - **Depende de:** nada.
  - **Ações previstas:** os 3 arquivos estão criados e foram revisados por completo. O `.gitignore` foi ajustado (`.kiro/settings/` ignorada, `.kiro/specs/` versionável). A aluna revisou e aprovou a Spec em 25/11/2026.
  - **Validação:** `git status` mostra `.kiro/specs/moodle-aws/` como não rastreado e `git check-ignore` não o ignora (verificado).
  - **Evidência esperada:** aprovação registrada pela aluna.
  - **Autorização:** a aprovação é **da aluna**. O assistente não aprova a Spec.
  - **Situação: EXECUTADO E COMPROVADO: Spec aprovada pela aluna em 25/11/2026.** Arquivos criados e revisados; ainda não commitada (commit é a tarefa 26).

- [x] **2. Resolver o conflito de `test_todo_comments.py`** (Req. R22, P6)
  - **Objetivo:** decidir como o teste convive com código Terraform final, sem TODO artificial.
  - **Depende de:** decisão da aluna (tomada). A resposta do professor ainda não foi recebida e **não é bloqueadora**.
  - **Ações previstas:** a aluna envia a pergunta ao professor (o assistente só redige o rascunho). Alternativas analisadas: manter o teste e usar TODOs reais; restringir o teste a `docker/`; esclarecer antes de alterar.
  - **Validação:** decisão registrada em `requirements.md` (P6) e `design.md` (seção 13).
  - **Evidência esperada:** decisão da aluna registrada em E8 (a resposta do professor, se chegar, é complementar).
  - **Autorização:** qualquer mudança em `tests/` exige autorização explícita.
  - **Situação: CONCLUÍDA com a decisão da aluna.** Decisão: manter `tests/test_todo_comments.py` sem alteração e usar TODOs reais. Conferência estática (leitura, sem executar o `pytest`): todos os `.tf` e `.sh` de `terraform/` têm `# TODO:` descrevendo limitação real, exceto `versions.tf`, que o teste exclui. Nenhum teste alterado (`tests/` intacto) e nenhum TODO artificial. A resposta do professor ainda não foi recebida (registro mantido) e **não é bloqueadora**: a decisão da aluna vale e a resposta é complementar. Se chegar e for diferente da decisão, motivaria apenas uma revisão opcional. Evidência do `pytest` em E8 segue na tarefa 23.

## Fase 1: Docker local

- [x] **3. Validar o compose** (Req. R11.3)
  - **Objetivo:** confirmar que `docker/docker-compose.yml` é válido.
  - **Depende de:** nada.
  - **Ações previstas:** `docker compose -f docker/docker-compose.yml config --quiet`, a partir da raiz.
  - **Validação:** exit 0, sem avisos.
  - **Evidência esperada e encontrada:** `docs/evidencias/docker-local.txt`, seção `=== DOCKER COMPOSE CONFIG ===`, com `Exit code: 0`.
  - **Autorização:** n/a.
  - **Situação: EXECUTADO E COMPROVADO** (E1). Ressalvas: o arquivo registra só o título da seção e o código de saída, sem o texto do comando nem confirmação de captura de erros. A saída esperada com `--quiet` é vazia. Se o professor exigir o comando literal, acrescentar a linha ao arquivo.

- [x] **4. Construir a imagem e subir o ambiente local** (Req. R11.1, R11.2, R13)
  - **Objetivo:** subir Moodle e PostgreSQL 15 localmente em `http://localhost:8080`.
  - **Depende de:** 3.
  - **Ações previstas (da raiz do repositório, com `-f docker/docker-compose.yml`):** `build`, `up -d`, `ps`. O diretório do projeto Compose passa a ser `docker/`, onde o Compose procura o `docker/.env` usado na interpolação.
  - **Validação:** exit 0 em cada comando, contêineres no ar e Moodle respondendo.
  - **Evidência esperada e encontrada:**
    - `docker-local.txt`, seção `ps`: `docker-db-1` (`postgres:15`, `healthy`) e `docker-moodle-1` (porta `0.0.0.0:8080->80/tcp`), `Exit code: 0`.
    - `docker-build-image.png`: `build` de 25/11/2026 (11:39:39 segundo o log textual, depois descartado por corrupção de codificação), concluído com "Image docker-moodle Built". A extensão `pgsql` é verificável em `docker/Dockerfile`.
    - `docker-compose-up.png`: `up -d` de 25/11/2026 (11:43:52 segundo o log textual descartado), contêineres iniciados.
    - `moodle-local.png`: Moodle em `localhost:8080/my/`. Mantida só localmente e ignorada pelo Git, por exibir um nome pessoal.
  - **Autorização:** n/a. Nenhum comando altera `Dockerfile`, `docker-compose.yml` ou `.env.example`. O `docker/.env` local é ignorado pelo git.
  - **Situação: EXECUTADO E COMPROVADO** (E1). Ressalvas: o `build` de 25/11 **usou cache** e é uma nova execução (o build original não foi capturado), portanto não prova um build do zero; o `up -d` **recriou** o contêiner `moodle`; as linhas `NativeCommandError` nos `.txt` são ruído do PowerShell com `2>&1`, não falha (exit 0); os `.txt` têm codificação mista UTF-8/UTF-16 (regravar em UTF-8 é alteração fora da Spec e depende de autorização). Restante de R13: `hadolint` não verificado (tarefa 27).

- [x] **5. Rodar o health check local** (Req. R11.1)
  - **Objetivo:** confirmar que o Moodle local responde.
  - **Depende de:** 4 e do `scripts/health-check.sh` em LF (P9).
  - **Ações previstas:** `bash scripts/health-check.sh http://localhost:8080`.
  - **Validação:** as 3 verificações do script passam (HTTP 200 na raiz e em `/login/index.php`, e "Moodle" no corpo) e o exit code é 0.
  - **Evidência esperada e encontrada:** `health-check.png` (comando, `Tentativa 1/3`, `[✓] Moodle está respondendo em http://localhost:8080`) e `docker-local.txt` (`Health check exit code: 0`). A captura não mostra data nem hora.
  - **Autorização:** n/a.
  - **Situação: EXECUTADO E COMPROVADO** (E13), em **24/11/2026**, executado pela aluna, sem solução provisória. **Essa execução é anterior à recriação do contêiner `moodle` de 25/11/2026.** Nova execução em **03/12/2026, depois da recriação do contêiner** (reconstrução de 03/12 com `up -d --build`: `docker-moodle-1` recriado às 15:02:17 -03:00, 18:02:17 UTC, iniciado às 15:02:20): `docs/evidencias/06-rebuild-health.txt` registra início 2026-12-03 15:02:47 -03:00, comando `bash scripts/health-check.sh http://localhost:8080`, "Tentativa 1/3", Moodle respondendo, fim 15:02:49 e **Exit code: 0**. A recriação consta em `06-rebuild-up.txt` (Recreate/Recreated, exit 0) e em `06-rebuild-verificacoes.txt`. Isso comprova a sequência atual (E15). `06-health-check.txt` (03/12/2026 14:58:45, exit 0) e `06-docker-up-health.txt` (14:58:36) são **anteriores** à reconstrução de 03/12 (contêiner com 8 dias, imagem `91d8669563ad`) e não valem como execução pós-recriação. A execução da análise anterior, que passou só com remoção do `\r` em memória, não é evidência da tarefa.

- [x] **6. Corrigir o Docker somente se houver falha reproduzida** (Req. R12)
  - **Objetivo:** manter só as alterações necessárias nos arquivos Docker.
  - **Depende de:** 4 e 5 (falha reproduzida). A tarefa 2 já foi decidida pela aluna; o `pytest` será rodado na tarefa 23.
  - **Ações previstas:** preservar a inclusão de `pgsql` no `docker/Dockerfile`; a aluna confirma a autoria e decide se as alterações estéticas ficam ou voltam ao original. Nenhuma alteração adicional sem autorização.
  - **Validação:** `build` e `up -d` da tarefa 4 com o Dockerfile atual (feitos em 25/11/2026) e a verificação de 03/12/2026 descrita abaixo. A tarefa 2 já foi decidida pela aluna; o `pytest` será rodado na tarefa 23.
  - **Evidência esperada:** E2 (justificativa do `pgsql`).
  - **Autorização:** **explícita** para qualquer alteração em `Dockerfile`, `docker-compose.yml` ou `.env.example`.
  - **Situação: EXECUTADO E COMPROVADO** (E1, E2 opcional), conforme as verificações autorizadas.
    - Decisão da aluna: confirmou ser a autora funcional da inclusão de `pgsql` (preservada, R12.4) e autorizou reverter ao original apenas as mudanças estéticas de comentários e espaçamento no `docker/Dockerfile` (R12.5). Feito: `docker/Dockerfile` restaurado ao HEAD e reaplicada só a inclusão de `pgsql` (2 linhas: comentário e `pgsql \`). Só o `Dockerfile` foi alterado; `docker-compose.yml`, `.env.example` e `tests/` não foram alterados. `git diff -- docker/Dockerfile` mostra apenas as 2 linhas de `pgsql`. A cópia de trabalho estava em CRLF e o HEAD está em LF; o arquivo atual segue a normalização do git.
    - Verificação de 03/12/2026 15:02 (-03:00) com `docker compose -f docker/docker-compose.yml up -d --build` (autorizado), com o Dockerfile revertido: exit 0. O contêiner `docker-moodle-1` foi recriado (18:02:17 UTC) e o `docker-db-1` ficou intacto (healthy, não tocado). O ID da imagem mudou de `91d8669563ad` para `3e038eaf1c40`. O build **usou cache em todas as camadas**, porque as instruções não mudaram; **não** foi executado build sem cache, e a data de criação da imagem continua 24/11/2026 20:57 UTC.
    - `ps`: `docker-db-1` healthy e `docker-moodle-1` Up (8080->80), OK. `php -m` no contêiner novo lista `pdo_pgsql` e `pgsql`. `bash scripts/health-check.sh http://localhost:8080`: Tentativa 1/3, Moodle respondendo, exit 0. Sem `down -v` e sem remoção de volumes.
    - Evidências: `06-docker-up-health.txt`, `06-health-check.txt`, `06-rebuild-up.txt`, `06-rebuild-verificacoes.txt`, `06-rebuild-health.txt` e `06-rebuild-observacoes.txt`, em `docs/evidencias/`.
    - Fora do escopo desta tarefa: `pytest` e `hadolint` não foram executados aqui, pois não faziam parte das verificações autorizadas. A rodada de testes fica na tarefa 23 e a publicação na tarefa 26.

## Fase 2: Confirmações no Learner Lab

- [x] **7. Obter credenciais do Lab e validar identidade** (Req. R1.1, R14.12, R21) **LAB**
  - **Objetivo:** confirmar a CLI configurada em `us-east-1` e a identidade STS.
  - **Depende de:** Lab iniciado (ação da aluna).
  - **Ações previstas:** `aws configure list` e `aws sts get-caller-identity`, só leitura, com credenciais por variáveis de ambiente.
  - **Validação:** região `us-east-1` e role `voclabs` autenticada.
  - **Evidência esperada:** captura **sem** token e **sem** Account ID. A captura aprovada é `docs/evidencias/07-aws-identify-mascarada.png` (o nome real do arquivo usa "identify").
  - **Autorização:** n/a (consulta somente leitura).
  - **Situação: EXECUTADO E COMPROVADO.** Comandos executados, com evidência textual mascarada e captura de tela limpa e aprovada na revisão. A captura anterior `aws-cli-identity.png` mostrava Account ID, nome da aluna e um fragmento que parecia parte de um valor longo (possivelmente o token). **Não deve ser commitada** (R14.12). Ela e a captura seguinte, que ainda exibia o nome de sessão, foram substituídas pela captura limpa (E16).
  - **Revalidação em 2026-12-03 15:14 (-03:00):** `aws configure list` e `aws sts get-caller-identity` retornaram código 0. Região `us-east-1` (origem: variáveis de ambiente) e role `voclabs` (assumed-role) confirmadas. AWS CLI 2.35.4. Registro textual mascarado (Account ID, UserId, chaves e token omitidos) em `docs/evidencias/07-aws-identity-validacao.txt`. **Captura de tela:** `docs/evidencias/07-aws-identify-mascarada.png` mostra o cabeçalho "VALIDACAO AWS LEARNER LAB", aws-cli/2.35.4, Account coberto por tarja (sem dígitos visíveis), role `assumed-role/voclabs` e "autenticacao realizada com sucesso". Não contém credenciais, Account ID completo, ARN, nome de sessão nem dados pessoais. Aprovada na revisão. `aws-cli-identity.png` não existe mais no workspace e não deve voltar a ser commitada.

- [x] **8. Confirmar o instance profile e a chave** (Req. R4.2, R4.3) **LAB**
  - **Objetivo:** confirmar `LabInstanceProfile` (associado ao `LabRole`) e o key pair `vockey`.
  - **Depende de:** 7.
  - **Ações previstas:** consultas somente leitura, por exemplo `aws iam get-instance-profile` e `aws ec2 describe-key-pairs`, em `us-east-1`.
  - **Validação:** nomes exatos. Se a leitura do instance profile for negada, parar e consultar a aluna.
  - **Evidência esperada:** uma captura por consulta, em `docs/evidencias/`.
  - **Autorização:** n/a.
  - **Situação: EXECUTADO E COMPROVADO.** Evidências aprovadas na revisão visual: (1) `docs/evidencias/08-instance-profile.png` (comando `aws iam get-instance-profile` com `--query`; saída Name=`LabInstanceProfile`, Roles=[`LabRole`]); (2) `docs/evidencias/08-key-pair-vockey.png` (comando `aws ec2 describe-key-pairs --key-names vockey --query "KeyPairs[*].[KeyName,KeyType]" --output table`; saída `vockey`/`rsa`); (3) `docs/evidencias/08-instance-profile-vockey.txt` (registro textual consistente e mascarado). As duas capturas não exibem KeyPairId, Account ID, ARN, credenciais nem dados pessoais. A captura anterior `docs/evidencias/ec2-key-pair.png` **NÃO está aprovada** (exibe o KeyPairId completo): foi **substituída** por `08-key-pair-vockey.png` e **não deve ser commitada** (o arquivo não foi apagado nem renomeado). **Ressalva mantida:** a permissão do data source IAM (`iam:GetInstanceProfile`) e o `iam:PassRole` **NÃO foram comprovados** por essas consultas e dependem de validação posterior no `terraform plan`/`apply` (Learner Lab, L3).
  - **Consulta em 2026-12-03 16:24 (-03:00):** `aws iam get-instance-profile --instance-profile-name LabInstanceProfile` e `aws ec2 describe-key-pairs --key-names vockey`, ambos em `us-east-1`, retornaram código 0. `LabInstanceProfile` existe e contém a role `LabRole` (confiança em `ec2.amazonaws.com`). `vockey` existe, tipo `rsa`. Registro textual mascarado (Account ID, IDs e fingerprint omitidos) em `docs/evidencias/08-instance-profile-vockey.txt`. A captura do `vockey` sem KeyPairId está em `08-key-pair-vockey.png` (aprovada), o que fecha a pendência da tarefa. A ressalva do `PassRole` e do data source IAM permanece (confirmada só no `plan`/`apply`).

- [x] **9. Confirmar disponibilidade de AMI, AZs, classes e versão do RDS** (Req. R4.1, R4.4, R4.6, R5) **LAB**
  - **Objetivo:** confirmar por consulta o que o design assume.
  - **Depende de:** 7.
  - **Ações previstas:** apenas `describe-*`/`get-*`.
  - **Validação e evidência esperada:** ver abaixo.
  - **Autorização:** n/a.
  - **Situação: EXECUTADO E COMPROVADO** (consultas somente leitura; as quatro evidências de 03/12/2026 foram revisadas e aprovadas pela aluna). Os itens que estavam pendentes (volume raiz da AMI e oferta da `t3.micro` por AZ) estão resolvidos. Restam apenas as ressalvas abaixo, que não impedem a conclusão da tarefa.
    - **Comprovado por captura** (disponibilidade consultada, não provisionamento): AMI `ami-062caee4b7b602eb0`, AL2023 kernel 6.1, x86_64, `available` (`ec2-available-amis.png`, `ec2-ami-details.png`); `t3.micro` em `us-east-1`, 2 vCPU, 1024 MiB (tipo final da EC2; `ec2-instance-type.png`, `ec2-instance-specifications.png`); suporte EBS e criptografia (`ec2-ebs-support.png`); PostgreSQL 15.13 a 15.19 (`rds-postgres15-versions.png`); `db.t3.micro` com gp3 (`rds-orderable-options.png`); gp3 do RDS de 20 a 6144 GiB (`rds-gp3-storage-limits.png`); 6 AZs (`ec2-availability-zones.png`); VPC padrão, subnets, IGW e rota (`ec2-default-vpc-subnets.png`, `ec2-default-vpc-route-table.png`).
    - **Itens que estavam pendentes:** (1) tamanho do volume raiz padrão da AMI: **resolvido** (8 GiB gp3, `09-ami.txt`); (2) aceitação de gp3 de 20 GB para a EC2 pelo Lab: segue **dependente de validação posterior** (`ebs-gp3-service-quota.png` está truncada e não é conclusiva; a confirmação real só vem no `plan`/`apply`, L2); (3) oferta da `t3.micro` por AZ: **resolvida** (`09-t3micro-azs.txt`); (4) o design fixa o filtro da AMI em `kernel-6.1`, pois existem variantes 6.12 e 6.18 (decisão de design, não pendência).
    - **Consultas somente leitura de 03/12/2026 (us-east-1, código de saída 0, horário não registrado; resultado RELATADO pela execução da aluna, transcrição estruturada dos campos do `--query`, não a saída bruta, que não foi salva):**
      - AMI `ami-062caee4b7b602eb0` (`al2023-ami-2023.12.20261120.0-kernel-6.1-x86_64`, criada em 2026-11-20): `available`, x86_64, raiz EBS `/dev/xvda` de **8 GiB gp3**, `DeleteOnTermination` true. Evidência: `docs/evidencias/09-ami.txt`. Isso fecha o item (1) acima.
      - AZs: `us-east-1a` a `us-east-1f` (6), todas `available`, `availability-zone`, `opt-in-not-required`. Evidência: `docs/evidencias/09-azs.txt`.
      - `t3.micro` ofertada em `us-east-1a`, `1b`, `1c`, `1d` e `1f`; `us-east-1e` não apareceu. Evidência: `docs/evidencias/09-t3micro-azs.txt`. Isso fecha o item (3).
      - RDS PostgreSQL `15.19`, `db.t3.micro`: gp2 (5 a 6144 GiB), **gp3 (mínimo 20 GiB, máximo 6144)**, io1 e io2 (100 a 6144), todos com Multi-AZ e autoscaling, em `1a`, `1b`, `1c`, `1d` e `1f`; `us-east-1e` não apareceu. Evidência: `docs/evidencias/09-rds-postgres-15.19-gp3.txt`.
      - As consultas mostram só o que é ofertado, não a capacidade real na criação. Nas consultas de `t3.micro` e do RDS, a primeira execução combinada não imprimiu saída e foi repetida isoladamente.
    - **Conferência estática do `terraform/` (somente leitura, 03/12/2026), relato sem correções:** AMI por data source (`al2023-ami-2023.*-kernel-6.1-x86_64`, x86_64), EC2 `t3.micro`, RDS `postgres` `15.19`, `db.t3.micro`, `gp3`, 20 GB e AZs padrão `us-east-1a` e `us-east-1b` são compatíveis com as consultas. Pontos de atenção (não são incompatibilidades com as consultas): (a) o volume raiz da EC2 é gp3 de 20 GB (`root_volume_size`), maior que os 8 GiB da AMI, o que é permitido, mas a aceitação pelo Lab segue pendente do `plan`/`apply`; (b) o filtro do data source não fixa a data da AMI e `most_recent = true` pode escolher outra AMI além da `ami-062caee4b7b602eb0`; (c) as AZs são fixas (`us-east-1a` e `us-east-1b`), então nenhuma subnet cai em `us-east-1e`; a validação só exige 2 AZs distintas e não impede `us-east-1e` se alguém alterar a variável. Nenhuma incompatibilidade bloqueadora encontrada. Nada foi alterado no Terraform.
    - **Aprovação das evidências:** a aluna revisou e aprovou as quatro evidências: `docs/evidencias/09-ami.txt`, `09-azs.txt`, `09-t3micro-azs.txt` e `09-rds-postgres-15.19-gp3.txt`. Elas são **transcrições estruturadas dos resultados relatados das consultas** (somente leitura, 03/12/2026, horário não registrado), **e não saídas brutas literais**.
    - **Ressalvas mantidas:** (a) oferta consultada não garante capacidade real no momento da criação; (b) `most_recent = true` em `modules/compute/main.tf` pode selecionar AMI mais recente que a `ami-062caee4b7b602eb0` consultada; (c) o volume raiz Terraform de 20 GB (AMI com 8 GiB gp3) ainda depende de validação posterior; (d) a validação efetiva da infraestrutura depende de etapas posteriores (`terraform plan`/`apply`). A validação de AZ do módulo `networking` não proíbe `us-east-1e` (o padrão 1a/1b não a usa).

- [ ] **10. Decidir a instalação do Docker Compose v2** (Req. R9.1, R10.10)
  - **Objetivo:** fechar origem, versão e verificação de integridade do Compose v2 no AL2023.
  - **Depende de:** decisão da aluna, com consulta à fonte oficial.
  - **Ações previstas:** a proposta está em `design.md` 7.1 (plugin das releases oficiais de `docker/compose`, versão `v5.7.2` fixa, verificação de SHA-256 contra o checksum da mesma release, validação por `docker compose version`). **A verificação de integridade foi testada só em contêiner local `amazonlinux:2023` (03/12/2026), não em EC2.** Comprovado nesse teste: existência da release e do asset, nome e formato do arquivo `.sha256`, SHA-256 conferindo, abortos nos casos negativos, execução do binário como `docker-compose version` (`v5.7.2`) e pacote `docker` do AL2023 na versão 25.0.18 (≥ 24).
  - **Validação:** decisão registrada em `design.md` 7.1. Teste do trecho em um contêiner `amazonlinux:2023` feito em 03/12/2026 (horário não registrado). Ainda pendente: o `user_data.sh` completo e `docker compose version` em modo plugin, numa EC2 real.
  - **Evidência esperada e encontrada:** registro da decisão e `docs/evidencias/10-compose-sha256-al2023.txt` (transcrição estruturada do teste em contêiner, não saída bruta). Evidência do teste em EC2: pendente.
  - **Autorização:** n/a para decidir; autorização para o teste local.
  - **Situação: PARCIALMENTE CONCLUÍDO.** A aluna decidiu pelo Compose `v5.7.2`, registrado em `terraform/modules/compute/variables.tf` (`compose_version`) e em `user_data.sh`, com verificação de SHA-256 contra o `docker-compose-linux-x86_64.sha256` da mesma release (`design.md` 7.1). **Comprovado em contêiner local `amazonlinux:2023` em 03/12/2026 (horário não registrado; evidência `docs/evidencias/10-compose-sha256-al2023.txt`, transcrição estruturada, não saída bruta):** release `v5.7.2` e asset `docker-compose-linux-x86_64` existem; o `.sha256` tem o nome `docker-compose-linux-x86_64.sha256` e o formato `<hash> *<nome>`; o SHA-256 confere (e bate com o digest do GitHub); `expected` adulterado ou vazio aborta (rc=1); o binário instalado responde `docker-compose version` → `v5.7.2`; o pacote `docker` do AL2023 é 25.0.18 (≥ 24, R9.1). **Pendente:** (a) o `user_data.sh` completo nunca rodou numa EC2; (b) `docker compose version` em modo plugin não foi testado (sem Docker CLI no contêiner); (c) o código de saída do `docker run` principal não ficou integralmente visível na captura. A tarefa permanece parcial.

## Fase 3: Terraform (sem apply)

- [x] **11. Criar `terraform/versions.tf` e o esqueleto dos módulos** (Req. R1.3, R7.1, R7.2, R8)
  - **Objetivo:** criar a estrutura de `design.md` seção 5, com provider `~> 5.0`, `us-east-1` e backend local.
  - **Depende de:** **2** (a decisão sobre o teste de TODO precede os arquivos afetados).
  - **Ações previstas:** criar `versions.tf`, `main.tf`, `variables.tf`, `outputs.tf` e os 3 módulos, com `.sh`/`.tftpl` em LF.
  - **Validação:** estrutura confere com o design; nenhum `\r` nos scripts.
  - **Evidência esperada:** lista dos arquivos e o resultado da tarefa 16.
  - **Autorização:** conforme a decisão da tarefa 2, se envolver `tests/`.
  - **Situação: EXECUTADO E COMPROVADO** (E3): `versions.tf`, `main.tf`, `variables.tf`, `outputs.tf` e os 3 módulos existem em `terraform/`, sem `\r` (`terraform-buscas.txt`), e passaram em `fmt`, `init -backend=false` e `validate` (`terraform-fmt.txt`, `terraform-init.txt`, `terraform-validate.txt`). **Ressalva:** a tarefa 2 foi decidida pela aluna (manter o teste e usar TODOs reais); a resposta do professor não foi recebida e não bloqueia. Cada arquivo traz um `# TODO:` com uma limitação real (nenhum artificial). Se a resposta do professor chegar e divergir, os comentários poderiam ser revistos (revisão opcional).

- [x] **12. Implementar o módulo `networking`** (Req. R2, R3)
  - **Objetivo:** VPC, 2 subnets públicas e 2 privadas em 2 AZs, IGW, 2 route tables com as **4 associações**, 2 Security Groups, com `Name` `sg-app` (EC2) e `sg-db` (RDS).
  - **Depende de:** 11 e das AZs consultadas (tarefa 9, concluída).
  - **Ações previstas:** conforme `design.md` 3, 4 e 5.1. Sem NAT e sem Elastic IP.
  - **Validação:** `terraform fmt -check`, `init -backend=false`, `validate`; nenhum `0.0.0.0/0` no SG do RDS; `ssh_allowed_cidr` com validação que rejeita `0.0.0.0/0`.
  - **Evidência esperada:** saídas de validação (E3).
  - **Autorização:** n/a.
  - **Situação: EXECUTADO E COMPROVADO** (E3), validação estática: VPC, 2 subnets públicas e 2 privadas, IGW, 2 route tables com 4 associações e os SGs `sg-app` e `sg-db`, conforme `.kiro/specs/networking/`. `terraform-validate.txt` registra a falha inicial do nome com prefixo `sg-` e a correção; `terraform-buscas.txt` confirma `ssh_allowed_cidr` sem default. A busca por NAT Gateway e Elastic IP não está em arquivo. Nunca foi planejado nem aplicado.

- [x] **13. Implementar o módulo `database`** (Req. R5, R14.2)
  - **Objetivo:** DB Subnet Group com as 2 privadas e RDS PostgreSQL `15.19`, `db.t3.micro`, gp3 20 GB, criptografado, privado.
  - **Depende de:** 12 e do RDS consultado na 9 (concluída).
  - **Ações previstas:** conforme `design.md` 5.2.
  - **Validação:** `validate`; `publicly_accessible = false`; subnet group com 2 AZs; `db_password` sensitive e sem padrão; `db_password` exposta como output `sensitive = true`, com o mesmo risco do `tfstate` já aceito.
  - **Evidência esperada:** saídas de validação (E3).
  - **Autorização:** n/a.
  - **Situação: EXECUTADO E COMPROVADO** (E3), validação estática: DB subnet group nas 2 subnets privadas, RDS `postgres` `15.19`, `db.t3.micro`, `gp3` 20 GB, criptografado, `publicly_accessible = false`, `multi_az = false`; `db_password` `sensitive` e sem default (`terraform-buscas.txt`). A aceitação pelo Lab só se confirma no `plan`/`apply`.

- [~] **14. Implementar o módulo `compute` e `user_data.sh`** (Req. R4, R9, R10, R14.6 a R14.10)
  - **Objetivo:** EC2 `t3.micro` AL2023 com `LabInstanceProfile`, `vockey`, IMDSv2, EBS gp3 de 20 GB criptografado, e `user_data.sh` que sobe o Moodle contra o RDS.
  - **Depende de, todas antes de iniciar:** 7, 8 e 9 (validação do ambiente AWS); 10 (decisão do Compose v2); 12 (`networking`); 13 (`database`).
  - **Ações previstas:** conforme `design.md` 5.3, 5.3.1 e 7. Variáveis `db_password` e `moodle_admin_password` sensíveis, sem padrão, com `validation`. `repo_ref` (padrão `main`). `user_data.sh` em LF.
  - **Validação:** `validate`; `bash -n` no script renderizável; ausência de `\r` no arquivo e no texto renderizado; nenhuma senha em log nem fixa no código; busca por senhas literais.
  - **Evidência esperada:** saídas de validação (E3).
  - **Autorização:** n/a.
  - **Situação: PARCIALMENTE CONCLUÍDO.** Implementado e validado estaticamente: módulo `compute` (`instance_type` padrão `t3.micro`, `LabInstanceProfile` por data source, IMDSv2, volume gp3 de 20 GB criptografado) e `user_data.sh` (LF, sem senha fixa), conforme as evidências atuais: `14-user-data-render.txt` (03/12/2026 17:33 -03:00: validação estática com valores fictícios; 11 placeholders; arquivo original 7901 bytes, CR=0, LF=216, sem BOM; renderizado 7852 bytes, CR=0; `bash -n` exit 0 no template e no renderizado) e `14-buscas.txt` (03/12/2026 17:35:13: busca estática de segurança em 14 arquivos sob `terraform/`, sem possível problema; observação: a `validation` de `ssh_allowed_cidr` não verifica o sufixo /32). `terraform-user-data.txt` e `terraform-buscas.txt` (26/11) ficam como histórico anterior às edições de 03/12 e foram atualizados por essas duas evidências. A diferença de 61 bytes entre 7840 (26/11) e 7901 não tem causa comprovada (arquivo fora do HEAD, sem diff). **Pendente:** as dependências 7, 8 e 9 estão concluídas e comprovadas; o `user_data.sh` **nunca foi executado numa EC2**; a instalação do Compose e a integridade SHA-256 foram testadas apenas parcialmente, em contêiner local Amazon Linux 2023 (03/12/2026, evidência `10-compose-sha256-al2023.txt`; não foi EC2), e a execução em EC2 e a integração com `docker compose` em modo plugin continuam pendentes (tarefa 10).

- [x] **15. Implementar o módulo raiz e os outputs** (Req. R6, R7, R14.6)
  - **Objetivo:** ligar os módulos e exportar `ec2_public_dns`, `rds_endpoint`, `vpc_id`.
  - **Depende de:** 12, 13 e 14.
  - **Ações previstas:** variáveis sensíveis sem padrão; provider em `us-east-1`.
  - **Validação:** `validate`.
  - **Evidência esperada:** saídas de validação (E3).
  - **Autorização:** n/a.
  - **Situação: EXECUTADO E COMPROVADO** (E3), validação estática: `terraform/main.tf` liga os 3 módulos; `outputs.tf` exporta `ec2_public_dns`, `rds_endpoint` e `vpc_id`; `db_password` e `moodle_admin_password` são `sensitive` e sem default; provider `~> 5.0` em `us-east-1`. Ver `terraform-validate.txt` e `terraform-buscas.txt`. Nunca foi planejado nem aplicado.

- [~] **16. Verificação estática do Terraform** (Req. R1.2, R7.4, R14)
  - **Objetivo:** provar que o código é válido e respeita as restrições do Lab.
  - **Depende de:** 11 a 15.
  - **Ações previstas:** `terraform fmt -check -recursive`, `terraform init -backend=false`, `terraform validate`; busca por `aws_iam_`, `aws_route53_`, `aws_acm_`, `aws_cloudfront_` e por segredos literais; conferir `sensitive = true` e ausência de `default`.
  - **Validação:** todos passam; buscas sem achados.
  - **Evidência esperada:** saídas e resultado das buscas em `docs/evidencias/` (E3).
  - **Autorização:** n/a. O `init` cria `terraform/.terraform/` (ignorado) e pode criar `terraform/.terraform.lock.hcl` (versionável).
  - **Situação: PARCIALMENTE CONCLUÍDO.** Evidências atuais, de 03/12/2026 (executadas em `terraform/` com `-no-color`): `16-fmt.txt`, `16b-init.txt`, `16b-validate.txt`, `16-instance-type.txt` e `14-buscas.txt` (buscas de segurança compartilhadas com a tarefa 14). `terraform fmt -check -recursive`, `terraform init -backend=false` e `terraform validate` passaram com exit 0 em 03/12/2026 (17:46 -03:00). O provider `hashicorp/aws` v5.100.0 foi reutilizado do lock file, que permaneceu inalterado (data de modificação 25/11/2026 22:31:23, igual antes e depois do `init`). A inspeção estática (`16-instance-type.txt`) confirmou `instance_type` padrão `t3.micro` (sem sobrescrita no módulo raiz) e volume raiz gp3 criptografado de 20 GB (padrão 20 na raiz e no módulo `compute`, validation >= 16). As buscas de `14-buscas.txt` (17:35, 14 arquivos sob `terraform/`) não acharam recursos IAM proibidos, Route 53, ACM, CloudFront, chaves AWS, senhas literais nem `default` em variáveis de senha; as variáveis de senha são `sensitive`. Observação: a validation de `ssh_allowed_cidr` não verifica o sufixo `/32`. As evidências antigas (`terraform-fmt.txt`, `terraform-init.txt`, `terraform-validate.txt`, `terraform-buscas.txt`, `terraform-user-data.txt`, e as capturas `terraform-fmt.png` e `terraform-validate.png`, de 26/11 e 01/12/2026) e `16-init.txt`/`16-validate.txt` de 03/12 14:11/14:12 permanecem como histórico e não foram alteradas; as capturas PNG não foram revisadas. `16-terraform-estatica.txt` não é evidência recomendada para commit: contém dados pessoais (usuário e nome do computador) e não deve ir para commit. **Pendente:** a aceitação pelo Learner Lab (gp3 de 20 GB criptografado, PostgreSQL 15.19, `db.t3.micro`, `t3.micro`) e as permissões IAM (`iam:GetInstanceProfile` do data source e `iam:PassRole`) ainda dependem da tarefa 17 (`terraform plan`); `validate` não confere valores nem acessa a AWS; a configuração ainda **não foi planejada nem aplicada**. A tarefa só passa a `[x]` por decisão da aluna.

- [-] **17. Executar `terraform plan` local** (Req. R7.5, R21.1) **LAB**
  - **Objetivo:** confirmar com o Lab o que o Terraform criaria, sem criar nada.
  - **Depende de:** 16, credenciais novas (7), e autorização.
  - **Ações previstas:** `terraform plan` com `TF_VAR_*` definidas só no terminal (incluindo `db_password`, `moodle_admin_password`, `ssh_allowed_cidr` `/32`). Sem `apply`.
  - **Validação:** plan sem erro; registrar o ID da AMI resolvida; confirmar `(sensitive value)` para as senhas e o `user_data`.
  - **Evidência esperada:** resumo do plan sem valores sensíveis (E4).
  - **Autorização:** **explícita**; executado pela aluna, com aviso do Kiro (ver Regras gerais).
  - **Situação: PENDENTE · DEPENDENTE DE AUTORIZAÇÃO EXPLÍCITA · DEPENDENTE DO LEARNER LAB.** Resolve parte das confirmações da tabela do Learner Lab.

## Fase 4: CI/CD (implementação)

- [~] **18. Implementar `terraform-plan.yml`** (Req. R16, R18, P4)
  - **Objetivo:** workflow de plan com comentário no PR e sem `apply`.
  - **Depende de:** 11 a 16.
  - **Ações previstas:** gatilhos `pull_request` e `workflow_dispatch`; 3 secrets; `us-east-1`; todos os steps com `name:`; senhas descartáveis geradas e mascaradas (design 9.1); comentário no PR só no gatilho `pull_request`, com `contents: read` e `pull-requests: write` (design 9.2); sem `terraform apply` em nenhum job. `terraform init` com working-directory apontando para `terraform/`; o job deve terminar com falha (exit code diferente de zero) se `terraform plan` falhar, mesmo que o step de comentário no PR rode com `if: always()`; o status final do job não pode ser mascarado pelo comentário.
  - **Validação:** leitura do YAML; teste de comentários de steps (`pytest tests/test_workflow_step_comments.py`, na tarefa 23).
  - **Evidência esperada:** o workflow versionado e, na tarefa 27, as execuções.
  - **Autorização:** **explícita** para alterar `.github/workflows/`.
  - **Situação: PARCIALMENTE CONCLUÍDO.** `.github/workflows/terraform-plan.yml` está implementado (gatilhos `pull_request` e `workflow_dispatch`; `fmt -check`, `init`, `validate`, `plan`; resumo do job; comentário no PR que atualiza o existente; gate para fork e secrets ausentes; `concurrency`; falha explícita; sem `apply`) e o YAML é válido, mas **nunca foi executado no GitHub**. O `actionlint` não foi rodado. O comportamento "atualizar o comentário" aguarda o professor (R16.13). Falta o histórico verde na aba Actions (tarefa 27).

- [~] **19. Configurar os secrets no GitHub** (Req. R16.2, R18.3)
  - **Objetivo:** disponibilizar `AWS_ACCESS_KEY_ID`, `AWS_SECRET_ACCESS_KEY` e `AWS_SESSION_TOKEN` ao workflow.
  - **Depende de:** Lab iniciado, antes da tarefa 27.
  - **Ações previstas:** a aluna cadastra os 3 secrets em Settings. O assistente não cria secrets.
  - **Validação:** os 3 secrets existem. Eles expiram com o Lab, e devem ser atualizados antes de cada execução.
  - **Evidência esperada:** nenhuma com valores. Se houver captura, sem valores.
  - **Autorização:** ação da aluna.
  - **Situação: PENDENTE · DEPENDENTE DO LEARNER LAB.**

## Fase 5: Documentação

- [x] **20. Criar `docs/architecture-design.md`** (Req. R19, R15)
  - **Objetivo:** documento de arquitetura, **entrega eliminatória**.
  - **Depende de:** 12 a 15 (implementação real) e resultados de 16 e 17.
  - **Ações previstas:** copiar o template e preencher as 7 seções com a implementação real (`t3.micro`, 2+2 subnets, `LabInstanceProfile`, PostgreSQL 15.19); diagrama real; custo na AWS Pricing Calculator (incluindo o EBS gp3 de 20 GB) com o link; riscos aceitos de R15, sem declará-los eliminados.
  - **Validação:** nenhuma ocorrência de `<!-- TODO`, 7 seções presentes, diagrama com VPC, subnets, EC2, RDS, SGs e o fluxo.
  - **Evidência esperada:** o arquivo (E6) e a explicação das divergências com o template (E12).
  - **Autorização:** n/a para criar o arquivo.
  - **Situação: EXECUTADO E COMPROVADO** (E6). `docs/architecture-design.md` existe, com os 7 títulos do template, sem `<!-- TODO -->` e com diagrama real (`docs/img/arquitetura-moodle-aws.png`), custo com o link da calculadora e riscos aceitos. **Ressalvas:** foi escrito antes do `plan` (tarefa 17), então a descrição não foi confrontada com um plan real; o PNG do diagrama usa ícones do repositório `mingrammer/diagrams`, não conferidos com o pacote oficial da AWS; não há captura da tela da calculadora; não está commitado.

- [~] **21. Ajustar docs do template e o README** (Req. P1, P2, P3)
  - **Objetivo:** alinhar `README.md`, `CHALLENGE.md` e `docs/` (que citam `t3.medium`, `LabRole` e 1 subnet pública).
  - **Depende de:** 20.
  - **Ações previstas:** só com autorização, pois são documentos do professor. Atualizar o `README.md` com pré-requisitos, instruções do ambiente local, instruções para aplicar o Terraform e como obter a URL pública do Moodle (exigência da prova, Entregável 6).
  - **Validação:** diff revisado.
  - **Evidência esperada:** E12.
  - **Autorização:** **explícita**.
  - **Situação: PARCIALMENTE CONCLUÍDO.** Só o `README.md` foi atualizado (seção "Status desta entrega", nota sobre `terraform/`, links e tabela de documentos). **Pendente:** `CHALLENGE.md` e os documentos do template em `docs/` (por exemplo `docs/architecture.md`, que ainda mostra RDS `gp2` e CIDRs antigos) não foram alterados, e a seção de Terraform do README ainda descreve "1 subnet pública + 2 privadas". Esses arquivos são do professor e dependem de autorização explícita.

## Fase 6: Kiro Workflow, testes e fechamento

- [~] **22. Executar um Kiro Workflow real** (Req. R20.2, R20.3, R23)
  - **Objetivo:** cumprir a exigência da prova de execução real de um Kiro Workflow.
  - **Depende de:** 3 e 16 (para as etapas 1 e 2 terem o que validar).
  - **Exigência da prova:** execução **pelo recurso Workflows do Kiro IDE**. **Não substituem o workflow:** hooks do Kiro, a execução de tarefas da Spec, nem comandos soltos no terminal.
  - **Formato confirmado:** receita em `.kiro/workflows/moodle-validation.workflow.yaml` (versionável, fora de `.kiro/settings/`); evidência em `kiro-workflow.md` no diretório `docs/evidencias/` (decidido, D7).
  - **Ações previstas:** (a) criar a receita, (b) executá-la no Workflows do Kiro IDE. Etapas do `moodle-validation`: (1) `docker compose -f docker/docker-compose.yml config --quiet`; (2) `terraform fmt -check -recursive`, depois `terraform init -backend=false`, depois `terraform validate`; (3) ausência de `aws_iam_*`, `aws_route53_*`, `aws_acm_*`, `aws_cloudfront_*`; (4) busca de segredos e arquivos sensíveis, com os critérios **definidos** na tarefa 24 (a execução da tarefa 24 é posterior); (5) relatório por etapa. A prova cita como exemplos feature-pipeline (gerar ou revisar módulo Terraform) e investigate. Preferir que a receita inclua uma etapa de revisão de um módulo Terraform (por exemplo networking), além das validações, e executá-la DURANTE o desenvolvimento, logo após a tarefa 16, não só no fim. Descrição de 2 a 5 linhas no entrega.md sobre o que o workflow fez, o que o Kiro gerou, o que foi ajustado manualmente e por quê. Nota: executar logo após a tarefa 16, mesmo estando na Fase 6.
  - **Regras de execução:** nenhuma alteração de código, nenhum commit e nenhum push durante as validações. O `init` cria `terraform/.terraform/` (ignorado) e pode criar o lock file, listados em "arquivos alterados" na evidência. A única escrita depois da execução é o registro em `kiro-workflow.md`, como passo separado e informado à aluna. Sem AWS que crie ou altere recursos, sem `apply` e sem `destroy`.
  - **Evidência esperada:** `kiro-workflow.md` com nome do workflow, **data e hora**, versão do Kiro IDE se disponível, etapas, comandos, **resultados reais**, **falhas encontradas**, **arquivos criados ou alterados**, sem segredos; e captura de tela obrigatória (prova) da execução no Workflows do Kiro IDE (E7).
  - **Autorização:** **explícita** para criar a receita e, separadamente, para executá-la.
  - **Situação: PENDENTE · DEPENDENTE DE AUTORIZAÇÃO EXPLÍCITA.** A receita não foi criada nem executada. O diretório de `kiro-workflow.md` está decidido: `docs/evidencias/` (D7).

- [~] **23. Rodar a suíte de testes** (Req. R22, R21.1)
  - **Objetivo:** comprovar que `tests/` passa.
  - **Depende de:** 2 (decisão da aluna, já tomada; a resposta do professor não bloqueia), 11 a 18 e 22, e da 21 se os documentos do template forem alterados (os testes verificam arquivos de `docs/`).
  - **Ações previstas:** `cd tests; pytest -v` (equivalente a `cd tests && pytest -v` da prova) e também `pytest tests/`, registrando as duas execuções.
  - **Validação:** todos passam. Falhas são relatadas, não escondidas.
  - **Evidência esperada:** saída completa (E8).
  - **Autorização:** n/a.
  - **Situação: PARCIALMENTE CONCLUÍDO.** Uma execução com **64 passed** está registrada em `docs/evidencias/pytest-resumo.png` (`pytest`, 8,63 s). **Pendente:** a forma `cd tests; pytest -v`, e a rodada final depois das tarefas 2, 21 e 22, já que os testes verificam arquivos de `docs/` e `.github/workflows/`. A tarefa 2 está decidida pela aluna (manter o teste e usar TODOs reais). A resposta do professor sobre `test_todo_comments.py` ainda não foi recebida e é complementar, **não bloqueadora**. Ela é distinta da execução dos testes: o `pytest` continua previsto e a executar nesta tarefa, e nenhum teste é dado como executado além da captura de 64 passed já registrada.

- [~] **24. Revisão de segurança final** (Req. R14, R21.2)
  - **Objetivo:** garantir que nada sensível seja publicado.
  - **Depende de:** 20, 22 e 23 (arquivos finais), e da 21 se os documentos do template forem alterados. Qualquer alteração autorizada na tarefa 21 também passa por esta revisão antes de ser publicada.
  - **Ações previstas:** **só leitura**, sem `git add`, commit ou push.
    - Escopo: arquivos **rastreados**, **não rastreados**, **ignorados presentes no disco** e o índice.
    - Inventário: `git ls-files`; `git ls-files --others --exclude-standard`; `git status --short --ignored`; `git diff --cached --name-only`; `git ls-files -ci --exclude-standard` (esperado vazio).
    - Nomes que **não devem ser versionados**: `.env` e `.env.*` (exceto `.env.example`), `*.tfvars`, `*.tfvars.json`, `*.tfstate`, `*.tfstate.*`, `*.tfplan`, `tfplan`, `.terraform/`, `.terraform.tfstate.lock.info`, `*.pem`, `*.key`, `id_rsa`, `.aws/credentials`, `.kiro/settings/`. O `.terraform.lock.hcl` é a exceção e deve estar versionado.
    - Conteúdo, incluindo imagens e textos de `docs/evidencias/`: `(AKIA|ASIA)[0-9A-Z]{16}`, `aws_secret_access_key` e `aws_session_token` com valor, `BEGIN .*PRIVATE KEY`, atribuições literais de `password`, `passwd`, `secret` e `token` em `.tf`, `.sh`, `.yml` e `.md`, valores literais de `db_password` e `moodle_admin_password`. Placeholders de documentação (como `ASIA_SUA_ACCESS_KEY_AQUI`) não são credenciais.
    - Histórico: `git log --all -S` para os mesmos padrões.
    - Conferir que `docker/.env` não está rastreado, que nenhum `.pem` ou `.key` está no repositório, e que **`aws-cli-identity.png` (sensível, inexistente hoje) não voltou ao workspace nem ao Git**; a recaptura já foi feita e aprovada (`07-aws-identify-mascarada.png`, R14.12). Conferir também que `ec2-key-pair.png` (não aprovada, exibe KeyPairId; preservada) não seja incluída em commit.
    - Os critérios desta busca se aplicam também ao rascunho do `entrega.md`; a verificação dele ocorre na tarefa 34, pois a 24 é anterior.
  - **Validação:** nenhum achado. Se algo sensível aparecer, parar e seguir o procedimento do `CHALLENGE.md` (encerrar o Lab e avisar o professor), sem correção automática.
  - **Evidência esperada:** relatório com **caminho e número da linha**, nunca o valor (E9).
  - **Autorização:** n/a (só leitura).
  - **Situação: PENDENTE.** A recaptura da identidade **não é pendência**: foi feita e aprovada (`07-aws-identify-mascarada.png`). A antiga `aws-cli-identity.png` era sensível, não existe mais e não deve ser commitada. Pontos conhecidos a tratar na busca: `ec2-key-pair.png` (não aprovada, KeyPairId exposto, preservada, não commitar) e `ebs-gp3-service-quota.png` (truncada, não conclusiva).

- [~] **25. Consolidar evidências e conferir a rubrica** (Req. R21)
  - **Objetivo:** organizar `docs/evidencias/` e conferir `docs/evaluation-rubric.md` item a item.
  - **Depende de:** 24.
  - **Ações previstas:** conferir cada evidência E1 a E16 contra o arquivo; decidir nomes (D8); atualizar a tabela de pendências.
  - **Validação:** nenhuma evidência marcada concluída sem arquivo.
  - **Evidência esperada:** tabela de pendências atualizada e rubrica conferida.
  - **Autorização:** renomear arquivos exige autorização.
  - **Situação: PENDENTE.**

## Fase 7: Publicação e implantação (Req. R24)

- [~] **26. Commit e push** (Req. R10.9, R24)
  - **Objetivo:** publicar no GitHub o que o deploy e a avaliação precisam.
  - **Depende de:** 1 (Spec aprovada pela aluna), 25, 35 (Spec do módulo `networking`), e da decisão da estratégia de branch (D4).
  - **Ações previstas:** `git add` de arquivos específicos (nunca `git add -A`), commit e push de uma branch. O conjunto inclui: Spec, `.kiro/specs/networking/`, `.gitignore`, `.gitattributes`, `docker/Dockerfile` (com `pgsql`), `scripts/health-check.sh` em LF, `terraform/`, o workflow, `docs/architecture-design.md`, `.kiro/workflows/`, e as evidências já revisadas. Mensagens de commit semânticas (`feat:`, `fix:`, `docs:`, `chore:`), exigência da prova.
  - **Validação:** `git status` e `git diff --cached --name-only` revisados antes do commit; a tarefa 24 sem achados.
  - **Evidência esperada:** hash do commit e link da branch (E14).
  - **Autorização:** **explícita** para `add`, commit e push.
  - **Situação: PENDENTE · DEPENDENTE DE AUTORIZAÇÃO EXPLÍCITA.** Nada foi commitado até agora.

- [~] **27. Abrir o Pull Request e executar os workflows** (Req. R16, R17, R21, P4) **LAB**
  - **Objetivo:** provar o `terraform-plan.yml` por Pull Request, com comentário, e os workflows de validação.
  - **Depende de:** 26, 18 e 19, com os secrets **atualizados** (as credenciais temporárias do Learner Lab expiram e devem ser atualizadas antes de cada execução, R18.3).
  - **Ações previstas:** abrir o PR para `main`; acompanhar `terraform-plan.yml` (com comentário), `terraform-validate.yml` e `docker-lint.yml`.
  - **Validação:** os workflows passam; o comentário do plan aparece no PR e não contém valores sensíveis. Se o `hadolint` falhar, voltar à tarefa 6. Se o `user_data` aparecer em claro no plan, reduzir o comentário ao resumo (design 9.2).
  - **Evidência esperada:** link do PR, links das execuções, **captura de tela do comentário do plan** e **captura de tela da execução do workflow na aba Actions (obrigatória pela prova)** (E5).
  - **Autorização:** abrir o PR e usar o Lab dependem da aluna.
  - **Situação: PENDENTE · DEPENDENTE DO LEARNER LAB.** O comportamento "atualizar ou criar" o comentário está **AGUARDANDO RESPOSTA DO PROFESSOR** (R16.13). O resultado do `hadolint` ainda é desconhecido.

- [~] **28. Merge e conferência do conteúdo publicado** (Req. R10.9, R16, R24)
  - **Objetivo:** garantir que `repo_ref` contenha tudo de que o deploy depende, e provar o `workflow_dispatch`.
  - **Depende de:** 27, e de secrets atualizados para a execução manual do `workflow_dispatch`.
  - **Ações previstas:** com autorização, integrar o PR em `main`; conferir no GitHub que `docker/Dockerfile` contém `pgsql`, que `.gitattributes` e `terraform/` estão presentes e que nada sensível foi publicado; executar `terraform-plan.yml` por `workflow_dispatch` em `main` (a execução manual exige o arquivo na branch padrão).
  - **Validação:** conteúdo publicado confere com o local; `workflow_dispatch` passa.
  - **Evidência esperada:** link do merge, captura do conteúdo publicado e da execução manual (E5, E14).
  - **Autorização:** **explícita** para o merge.
  - **Situação: PENDENTE · DEPENDENTE DE AUTORIZAÇÃO EXPLÍCITA.**

- [~] **29. `terraform apply`** (Req. R21.4, R24) **LAB**
  - **Objetivo:** provisionar a infraestrutura de verdade.
  - **Depende de:** 28 (repositório publicado), 17 (plan revisado), 7 (credenciais **recém-geradas**, antes de 3 horas de uso), itens do Learner Lab resolvidos ou aceitos, IP do `/32` conferido.
  - **Ações previstas:** `apply` com `TF_VAR_*` definidas só no terminal; registrar os outputs não sensíveis.
  - **Validação:** recursos criados; o `user_data` termina sem erro.
  - **Evidência esperada:** saída do `apply` e dos outputs, sem sensíveis (E10).
  - **Autorização:** **explícita**, com ciência de custo e do orçamento do Lab; executado pela aluna, com aviso do Kiro (ver Regras gerais).
  - **Situação: PENDENTE · DEPENDENTE DE AUTORIZAÇÃO EXPLÍCITA · DEPENDENTE DO LEARNER LAB.** Nenhum recurso foi criado. PLANEJADA · CONDICIONAL à autorização e ao orçamento do Lab · opcional pela prova.

- [~] **30. Health check na AWS** (Req. R9.4, R17, R21.4)
  - **Objetivo:** comprovar o Moodle na EC2 e o workflow `health-check.yml`.
  - **Depende de:** 29.
  - **Ações previstas:** `bash scripts/health-check.sh http://<ec2_public_dns>`; executar `health-check.yml` por `workflow_dispatch` com `moodle_url` igual ao DNS da EC2 (não funciona com `localhost` no runner); registrar `df -h` e `docker system df` da EC2 para validar o volume de 20 GB (ajustar `root_volume_size` se o uso real exigir); diagnóstico pelos logs do `user_data` se falhar.
  - **Validação:** exit 0 e Moodle respondendo.
  - **Evidência esperada:** saídas, captura do Moodle na AWS e da execução do workflow (E10).
  - **Autorização:** n/a, depois do `apply` autorizado.
  - **Situação: PENDENTE · DEPENDENTE DO LEARNER LAB.** PLANEJADA · CONDICIONAL à autorização e ao orçamento do Lab · opcional pela prova. Se o deploy não ocorrer, registrar como "não realizado", sem declarar sucesso.

- [~] **31. Registrar as evidências da implantação** (Req. R21, R23)
  - **Objetivo:** salvar as evidências geradas pelo deploy, revisadas e sem segredos.
  - **Depende de:** 30.
  - **Ações previstas:** salvar saídas e capturas em `docs/evidencias/`; atualizar a tabela de pendências (o `entrega.md` é a tarefa 34).
  - **Validação:** revisão de segurança dos novos arquivos (critérios da tarefa 24).
  - **Evidência esperada:** E10.
  - **Autorização:** n/a.
  - **Situação: PENDENTE.** PLANEJADA · CONDICIONAL à autorização e ao orçamento do Lab · opcional pela prova. Se o deploy não ocorrer, registrar como "não realizado", sem declarar sucesso.

- [~] **32. `terraform destroy`** (Req. R21.4, R24) **LAB**
  - **Objetivo:** remover a infraestrutura e evitar consumo do orçamento do Lab.
  - **Depende de:** 31 (evidências já salvas).
  - **Ações previstas:** `destroy` e consulta somente leitura para confirmar a remoção.
  - **Validação:** saída do `destroy` sem erro e recursos removidos.
  - **Evidência esperada:** saída e consulta de confirmação (E10).
  - **Autorização:** **explícita**; executado pela aluna, com aviso do Kiro (ver Regras gerais).
  - **Situação: PENDENTE · DEPENDENTE DE AUTORIZAÇÃO EXPLÍCITA · DEPENDENTE DO LEARNER LAB.** PLANEJADA · CONDICIONAL à autorização e ao orçamento do Lab · opcional pela prova. Se o deploy não ocorrer, registrar como "não realizado", sem declarar sucesso.

- [~] **33. Conferência final e fechamento** (Req. R21, R23, R24)
  - **Objetivo:** fechar a entrega.
  - **Depende de:** 28, ou 32 se o deploy for realizado (as tarefas 29 a 32 são opcionais, ver Regras gerais).
  - **Ações previstas:** conferir a rubrica; revisar a segurança dos arquivos novos; atualizar o status da Spec; se houver evidências geradas depois da publicação, **novo commit e push**, com autorização; conferir o estado final no GitHub.
  - **Validação:** nenhuma evidência obrigatória pendente; nenhuma tarefa `[x]` sem arquivo.
  - **Evidência esperada:** hash do commit final e checklist final.
  - **Autorização:** **explícita** para o commit e push finais.
  - **Situação: PENDENTE · DEPENDENTE DE AUTORIZAÇÃO EXPLÍCITA.**

- [~] **34. Entrega no repositório da disciplina** (Req. R23, prova: "Como Entregar")
  - **Objetivo:** registrar a entrega com um único arquivo, `entrega.md`, com links.
  - **Depende de:** 33 (hash do commit final), autorização explícita, RA e nome da aluna.
  - **Ações previstas:** a aluna cria a branch `prova2/SEU-RA` no fork do repositório da disciplina e o arquivo `entregas/provaSegundoBi/SEU-RA/entrega.md`, seguindo o modelo da prova (links para fork, commit final, a Spec do módulo em `.kiro/specs/networking/`, evidências dos entregáveis 1 a 6). Inclui a seção de ferramentas de IA (Kiro e o assistente de conversa): o que foi gerado, o que foi ajustado e por quê. Incluir também uma descrição de 2 a 5 linhas do Kiro Workflow (o que o workflow fez, o que o Kiro gerou, o que foi ajustado manualmente e por quê). Título do PR: `[Prova P2] RA: SEU-RA - SEU NOME`. Nenhum outro arquivo no PR.
  - **Validação:** todos os links abrem e apontam para o fork do projeto; o PR contém só o `entrega.md`; nenhum segredo; o rascunho passa pela busca de segredos (critérios da tarefa 24) antes do envio.
  - **Evidência esperada:** link do PR de entrega.
  - **Autorização:** **explícita** para commit, push e abertura do PR. O assistente apenas redige o rascunho.
  - **Situação: PENDENTE · DEPENDENTE DE AUTORIZAÇÃO EXPLÍCITA.**

- [x] **35. Spec do Kiro para o módulo networking** (Req. R20.1; prova, Entregável 5)
  - **Objetivo:** cumprir a exigência de uma Spec de um módulo Terraform em `.kiro/specs/networking/`, com Requirements, Design e Tasks (pelo menos uma tarefa concluída e comprovada). A Spec `moodle-aws` cobre o projeto inteiro, e a de `networking` atende a forma pedida pela prova.
  - **Depende de:** 12 e 16.
  - **Ações previstas:** criar `requirements.md`, `design.md` e `tasks.md` em `.kiro/specs/networking/`, restritos ao módulo `networking`, e concluir e comprovar pelo menos uma tarefa dessa Spec. A tarefa concluída e comprovada da Spec do módulo networking é a validação estática do módulo (tarefa 12 com terraform fmt -check, init -backend=false e validate, tarefa 16), com a evidência de E3. Executar depois da tarefa 16 e antes da tarefa 26, mesmo estando numerada depois da 34.
  - **Validação:** os 3 arquivos existem; ao menos uma tarefa está concluída com evidência.
  - **Evidência esperada:** a pasta `.kiro/specs/networking/` e o link no `entrega.md`.
  - **Autorização:** **explícita** para criar os arquivos.
  - **Situação: EXECUTADO E COMPROVADO.** `.kiro/specs/networking/` tem `requirements.md`, `design.md` e `tasks.md`, descrevendo o que o código do módulo faz. As tarefas 1 a 5 dessa Spec estão `[x]`, com evidência estática (`terraform-fmt.txt`, `terraform-init.txt`, `terraform-validate.txt`, `terraform-buscas.txt`); as tarefas 6 a 10 seguem abertas. **Ressalvas:** a Spec foi criada nesta fase e ainda não foi revisada pela aluna; não está commitada; o link no `entrega.md` depende da tarefa 34.

---

## Pendências de entrega ao professor

Lista mantida durante todo o desenvolvimento (Req. R23.6). Comprovados com arquivo: E1, E6, E13 e E15; parciais: E2, E3, E12 e E16 (na E16, identidade, instance profile, `vockey` e volume raiz da AMI estão comprovados; resta apenas a validação posterior de `iam:PassRole` e do data source IAM no `plan`/`apply`). Nenhuma evidência foi commitada nem entregue. A prova exige captura de tela (screenshot) de: Moodle local com o status dos containers, terraform fmt, validate e plan, pytest -v, execução do workflow na aba Actions e Kiro Workflow. Os arquivos .txt são apoio, não substituem a captura. Salvar em docs/evidencias/ e revisar cada captura quanto a dados sensíveis. Rascunhos de mensagens ao professor podem ser preparados, mas o envio é sempre feito pela aluna.

| # | O que comprovar | Onde salvar | Tarefa geradora | Quando registrar | Situação real |
|---|---|---|---|---|---|
| E1 | `config`, `build`, `up -d`, `ps` e Moodle local; captura de tela obrigatória (prova), que deve mostrar também o status dos containers | `docs/evidencias/`: `docker-local.txt`, `docker-build-image.png`, `docker-compose-up.png` (`moodle-local.png` existe só localmente e é ignorada pelo Git) | 3, 4 | Após as tarefas 3 e 4 | **Comprovada em arquivo; captura de tela com o status dos containers pendente.** Ressalvas: `build` com cache, contêiner recriado. A codificação de `docker-local.txt` foi corrigida em 06/12/2026 e os logs textuais de `build` e `up -d` foram descartados por corrupção. Não commitada |
| E2 | Justificativa do `pgsql` e, opcionalmente, a falha original | `requirements.md` R12.4 e `docs/architecture-design.md` | 6 | Tarefa 6 | **Parcial.** Justificativa escrita; captura da falha original não existe |
| E3 | `terraform fmt`, `init -backend=false`, `validate` e buscas; captura de tela obrigatória (prova) | `docs/evidencias/` | 12 a 16 | Após a tarefa 16 | **Parcial.** Existem `terraform-fmt.txt`, `terraform-init.txt`, `terraform-validate.txt`, `terraform-buscas.txt` e as capturas `terraform-fmt.png` e `terraform-validate.png` (26/11/2026), mas são anteriores à reversão para `t3.micro`: **recapturar**. Não commitada |
| E4 | `terraform plan` local, sem valores sensíveis; captura de tela obrigatória (prova) | `docs/evidencias/` | 17 | Após a tarefa 17 | Pendente |
| E5 | Link do PR, execuções de `terraform-plan`, `terraform-validate` e `docker-lint`, captura do comentário do plan e execução manual de `workflow_dispatch`; captura de tela obrigatória (prova), incluindo a captura de tela da execução do workflow na aba Actions (obrigatória pela prova) | `docs/evidencias/` | 27, 28 | Após as tarefas 27 e 28 | Pendente |
| E6 | `docs/architecture-design.md` completo, sem `<!-- TODO -->`, com diagrama real e link da Pricing Calculator (**arquivo eliminatório**) | `docs/architecture-design.md` | 20 | Tarefa 20 | **Comprovada em arquivo** (escrita antes do `plan`; não commitada) |
| E7 | Receita `.kiro/workflows/moodle-validation.workflow.yaml`, `kiro-workflow.md` e captura da execução no Workflows do Kiro IDE; captura de tela obrigatória (prova) | `.kiro/workflows/` e `docs/evidencias/kiro-workflow.md` (diretório decidido, D7) | 22 | Tarefa 22 | Pendente |
| E8 | Saída de `pytest tests/` e de `cd tests; pytest -v`, e relato da decisão sobre `test_todo_comments.py`; captura de tela obrigatória (prova) | `docs/evidencias/` | 2, 23 | Tarefas 2 e 23 | Pendente |
| E9 | Relatório da revisão de segurança (caminhos e linhas, sem valores) | `docs/evidencias/` | 24 | Tarefa 24 | Pendente |
| E10 | Saída do `apply`, health check na AWS, execução de `health-check.yml`, `df -h`, `docker system df`, `destroy` e confirmação | `docs/evidencias/` | 29 a 32 | Após cada uma | Pendente, exige autorização; condicional (deploy opcional) |
| E11 | `entrega.md` só com links para as evidências, no fork do repositório da disciplina | `entregas/provaSegundoBi/SEU-RA/entrega.md` (fora do fork do projeto) | 34 | Após a tarefa 33 | Pendente |
| E12 | Explicação das divergências entre o template e a prova (`LabInstanceProfile`, 2 subnets públicas, gatilho do plan, 3 secrets, tipo da EC2 `t3.micro`) | `docs/architecture-design.md` | 20, 21 | Tarefas 20 e 21 | **Parcial; P1 reaberta.** O tipo `t3.micro` é decisão do professor, e o template, a rubrica e `docs/architecture.md` dizem `t3.medium`. As divergências aparecem em `docs/architecture-design.md`; os documentos do template (tarefa 21) não foram ajustados |
| E13 | Health check local, após a conversão para LF | `health-check.png` e `docker-local.txt` | 5 | Tarefa 5 | **Comprovada em arquivo**, em 24/11/2026. Captura sem data. Anterior à recriação do contêiner de 25/11 (nova execução pós-recriação em E15). Não commitada |
| E14 | Publicação anterior ao `apply`: commit, push, merge e conferência do conteúdo publicado | Repositório (`main` ou `repo_ref`), link e captura | 26, 28 | Antes da tarefa 29 | Pendente, exige autorização |
| E15 | Health check local repetido depois da recriação do contêiner (opcional) | `docs/evidencias/06-rebuild-health.txt` (com `06-rebuild-up.txt` e `06-rebuild-verificacoes.txt`) | 5 | Opcional | **Comprovada em arquivo**: 03/12/2026, início 15:02:47 -03:00, `bash scripts/health-check.sh http://localhost:8080`, exit 0, depois da recriação do `docker-moodle-1` (15:02:17) pela reconstrução de 03/12. A execução de 24/11 (E13) é anterior à recriação de 25/11. `06-health-check.txt` (14:58:45) é anterior à reconstrução de 03/12. Sem captura de tela; não commitada |
| E16 | Evidências das consultas AWS: identidade recapturada, `LabInstanceProfile`, tamanho do volume raiz da AMI | `docs/evidencias/` | 7, 8, 9 | Tarefas 7 a 9 | **Parcial.** Identidade (`07-aws-identify-mascarada.png`), instance profile e `vockey` comprovados e aprovados (`08-instance-profile.png`, `08-key-pair-vockey.png`, `08-instance-profile-vockey.txt`). `ec2-key-pair.png` não aprovada (exibe KeyPairId), substituída por `08-key-pair-vockey.png`, não commitar. Volume raiz da AMI comprovado pela tarefa 9 (8 GiB gp3, `09-ami.txt`), sem pendência na E16. Única pendência restante: validação posterior, no `terraform plan`/`apply`, da ressalva de `iam:PassRole` e do data source IAM (`iam:GetInstanceProfile`) (L3). Por isso a E16 segue "Parcial". **Recontagem dos `.png` em `docs/evidencias/` (26 existentes; classificação detalhada em `docs/evidencias/README.md`):** 5 aprovadas, sendo 4 sem ressalva (`07-aws-identify-mascarada.png`, conta coberta por tarja, sem dígitos visíveis; `aws-identity-mascarada-v2.png`, verificação do arquivo de credenciais com valores ocultos e validação da conta mascarada; `08-instance-profile.png`; `15-moodle-admin-dashboard.png`) e 1 com ressalva (`08-key-pair-vockey.png`); 3 fora da entrega e ignoradas pelo Git (`ec2-key-pair.png`, KeyPairId exposto; `ebs-gp3-service-quota.png`, truncada e não conclusiva; `moodle-local.png`, nome pessoal); 18 revisadas visualmente em 06/12/2026 sem dado sensível encontrado, sem aprovação formal registrada: `ec2-available-amis.png`, `ec2-ami-details.png`, `ec2-instance-type.png`, `ec2-instance-specifications.png`, `ec2-ebs-support.png`, `rds-postgres15-versions.png`, `rds-orderable-options.png`, `rds-gp3-storage-limits.png`, `ec2-availability-zones.png`, `ec2-default-vpc-subnets.png`, `ec2-default-vpc-route-table.png`, `docker-build-image.png`, `docker-compose-up.png`, `health-check.png`, `terraform-fmt.png`, `terraform-validate.png`, `pytest-resumo.png`, `kiro-workflow.png`. A antiga `aws-cli-identity.png`, inexistente e sensível, não deve voltar. A contagem anterior de "13 adequadas" foi retirada. |

### Dúvidas abertas sobre exigências do professor

- Alcance do `test_todo_comments.py` para `terraform/` (P6, tarefa 2): decidido pela aluna (manter o teste e usar TODOs reais). A resposta do professor ainda não foi recebida e é complementar, **não bloqueadora**.
- Comentário do plan no PR: atualizar o existente ou criar um por execução (R16.13).

## Decisões em aberto

| # | Decisão | Responsável | Critério | Tarefa |
|---|---|---|---|---|
| D1 | Aprovar a Spec | Aluna | Revisão dos 3 arquivos | 1 |
| D2 | `test_todo_comments.py` e `terraform/`: **decidido pela aluna** (manter o teste e usar TODOs reais). Resposta do professor não recebida, complementar e não bloqueadora | Aluna (decidido) | Decisão registrada; resposta do professor, se chegar, só motiva revisão opcional | 2 |
| D3 | Origem, versão e integridade do Compose v2 | Aluna | `design.md` 7.1 fechado | 10 |
| D4 | Estratégia de branch, PR, merge e `repo_ref` | Aluna | Conteúdo publicado na referência clonada | 26, 28 |
| D5 | Comentário do plan: atualizar ou criar | Professor | Resposta | 18, 27 |
| D6 | Local e formato de `entrega.md` | Aluna | Decidido pela prova: só no repositório da disciplina, só links | 34 |
| D7 | Diretório de `kiro-workflow.md`: decidido, `docs/evidencias/` | Aluna | Decidido | 22 |
| D8 | Nomes das evidências AWS: manter os descritivos ou renomear (P12) | Aluna | Decisão | 25 |
| D9 | Autoria do `pgsql` e manter ou reverter as mudanças estéticas do Dockerfile | Aluna | Decisão | 6 |
| D10 | Confirmar `engine_version = "15.19"` | Aluna | Disponibilidade na hora do `apply` | 13, 29 |
| D11 | Tamanho final do `root_volume_size` | Aluna | Volume raiz padrão da AMI, aceitação no Lab e `df -h` | 9, 30 |
| D12 | Conduta se a leitura do instance profile for negada | Aluna | `plan` | 17 |

## Confirmações que dependem do Learner Lab

| # | Confirmação | Onde se confirma |
|---|---|---|
| L1 | Tamanho do volume raiz padrão da AMI (resolvido: 8 GiB gp3, `09-ami.txt`) | Tarefa 9 |
| L2 | Aceitação de gp3 de 20 GB e de criptografia para a EC2 | Tarefa 17 / 29 |
| L3 | Data source do instance profile (`iam:GetInstanceProfile`) e `iam:PassRole` | Tarefa 17 / 29 |
| L4 | `ec2:DescribeImages` para o `data "aws_ami"` | Tarefa 17 |
| L5 | Criação de VPC, subnets, IGW, route tables, SGs, EC2 e RDS | Tarefa 17 / 29 |
| L6 | Aceitação de PostgreSQL 15.19, `db.t3.micro`, gp3 20 GB e criptografia no RDS | Tarefa 17 / 29 |
| L7 | Oferta da `t3.micro` e do `db.t3.micro` nas AZs `us-east-1a` e `us-east-1b` | Tarefa 17 / 29 |
| L8 | Ocultação (`(sensitive value)`) de senhas e `user_data` na saída do plan | Tarefa 17 / 27 |

## Matriz de rastreabilidade: requisito para tarefa

| Requisito | Tarefas |
|---|---|
| R1 | 11, 14, 15, 16, 24 |
| R2, R3 | 12 (e 17 e 29 para o `/32` real do `ssh_allowed_cidr`) |
| R4 | 8, 9, 14 |
| R5 | 9, 13 |
| R6 | 15 |
| R7, R8 | 11 a 16 |
| R9 | 10, 14, 30 |
| R10 | 10, 14, 26, 28 |
| R11 | 3, 4, 5 |
| R12 | 6 |
| R13 | 4, 27 |
| R14 | 7, 12 a 15, 18, 24 |
| R15 | 20 |
| R16 | 18, 19, 27, 28 |
| R17 | 27, 28, 30 |
| R18 | 18, 19 |
| R19 | 20 |
| R20 | 1, 22, 35 |
| R21 | 3 a 5, 16, 17, 23, 24, 25, 27 a 31 |
| R22 | 2, 23 |
| R23 | todas (inclui a 34) |
| R24 | 26 a 33 |
| P1 a P3 | 20, 21 |
| P4, P5 | 18, 19 |
| P6 | 2, 11, 23 |
| P7 | 8 |
| P8 | 11 |
| P9, P10 | 5, 6, 26, 28 |
| P11 | 7, 24 |
| P12 | 25 |
| P13 | 26 a 33 |
| P14 | 18, 27 |

Todas as tarefas têm requisito relacionado. As tarefas 1, 25, 33 e 34 se justificam por R20, R21 e R23.
