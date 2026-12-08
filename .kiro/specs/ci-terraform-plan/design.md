# Design Document

> Spec gerada com Claude Code, seguindo o processo de specs e o steering `.kiro/steering/projeto.md`. Ver `docs/processo-desenvolvimento.md`.

## Overview

O `terraform-plan.yml` passa de stub para um workflow manual com um único job e 7 steps. O desenho segue três princípios:

1. **Falhar cedo e claro:** antes de qualquer chamada à AWS, um step confere se tudo foi cadastrado.
2. **Menor exposição dos segredos:** cada secret só entra no `env` dos steps que precisam dele (não no `env` do job inteiro), e o `GITHUB_TOKEN` só lê o repositório.
3. **Mesmo comportamento do ambiente local:** mesma versão menor do Terraform usada no WSL, mesmo lock file de providers e mesmos `default` das variáveis.

---

## Arquitetura do workflow

```
workflow_dispatch (botão "Run workflow")
  └─ job terraform-plan (ubuntu-latest, working-directory: terraform)
       1. Checkout do repositório           actions/checkout@v4
       2. Validar secrets e variables       bash, só nomes, exit 1 se faltar
       3. Configurar credenciais AWS        aws-actions/configure-aws-credentials@v4
       4. Instalar o Terraform              hashicorp/setup-terraform@v3 (~1.16.0, sem wrapper)
       5. Terraform Init                    terraform init -input=false
       6. Terraform Plan                    terraform plan -input=false -out=tfplan  (TF_VAR_* no env)
       7. Publicar resumo do plano          terraform show -no-color tfplan → $GITHUB_STEP_SUMMARY
```

O step 2 vem **antes** do step 3 de propósito: se o `AWS_SESSION_TOKEN` estiver vazio, a action da AWS daria um erro genérico; o nosso step diz exatamente qual secret falta.

---

## Components and Interfaces

### Cabeçalho do workflow

```yaml
name: Terraform Plan

on:
  workflow_dispatch:

permissions:
  contents: read

jobs:
  terraform-plan:
    name: Terraform Plan
    runs-on: ubuntu-latest
    timeout-minutes: 15
    defaults:
      run:
        shell: bash
        working-directory: terraform
```

- `permissions: contents: read`: o `GITHUB_TOKEN` é um token gerado a cada execução. Por padrão ele pode ter permissão de escrita (criar issues, comentar, fazer push). Este job só lê o código, então reduzimos ao mínimo; se uma action fosse comprometida, ela não conseguiria alterar o repositório.
- `shell: bash` explícito: sem ele, o GitHub roda `bash -e {0}`; com ele, roda `bash --noprofile --norc -eo pipefail {0}`. O `pipefail` é necessário no step 7: sem ele, se o `terraform show` falhasse no meio de um pipe (`terraform show | sed`), o erro seria engolido e o step ficaria verde.
- `working-directory` vale apenas para steps `run:`; actions (`uses:`) não são afetadas, e nenhuma das três precisa dele.
- `timeout-minutes: 15`: um plan deste projeto leva menos de 2 min. O limite evita que um job travado (por exemplo, esperando a AWS) consuma até 6 h de minutos do Actions.

### Secrets e variables

| Variável do Terraform | Origem no GitHub | Nome no GitHub | Por quê |
|---|---|---|---|
| — (credencial AWS) | secret | `AWS_ACCESS_KEY_ID` | credencial |
| — (credencial AWS) | secret | `AWS_SECRET_ACCESS_KEY` | credencial |
| — (credencial AWS) | secret | `AWS_SESSION_TOKEN` | credencial temporária do Lab |
| `db_username` | secret | `TF_DB_USERNAME` | `sensitive = true` |
| `db_password` | secret | `TF_DB_PASSWORD` | `sensitive = true` |
| `ec2_public_key` | secret | `TF_EC2_PUBLIC_KEY` | `sensitive = true` |
| `moodle_admin_password` | secret | `TF_MOODLE_ADMIN_PASSWORD` | `sensitive = true` |
| `ssh_allowed_cidr` | secret | `TF_SSH_ALLOWED_CIDR` | revela o IP do aluno |
| `project_name` | variable | `TF_PROJECT_NAME` | configuração pública |
| `db_name` | variable | `TF_DB_NAME` | configuração pública |
| `aws_region`, `ec2_instance_type` | — | — | têm `default`; o CI usa o mesmo valor do projeto |

O prefixo `TF_` separa visualmente, na tela de Settings, o que é do Terraform do que é credencial AWS. Os 3 secrets AWS mantêm os nomes já citados no cabeçalho do stub (os mesmos das variáveis de ambiente padrão da AWS).

No step 6, cada um vira `TF_VAR_<nome_da_variável>`, por exemplo:

```yaml
env:
  TF_VAR_db_password: ${{ secrets.TF_DB_PASSWORD }}
  TF_VAR_project_name: ${{ vars.TF_PROJECT_NAME }}
```

O nome depois de `TF_VAR_` precisa ser **idêntico** ao da variável no `variables.tf` (minúsculas). O Terraform lê essas variáveis sozinho; não é preciso `-var` na linha de comando (o que também evita que os valores apareçam no comando registrado no log).

### Step 2 — Validar secrets e variables

```yaml
env:
  AWS_ACCESS_KEY_ID: ${{ secrets.AWS_ACCESS_KEY_ID }}
  # ... os 8 secrets e as 2 variables, com o mesmo nome que têm no GitHub
run: |
  faltando=0
  for nome in AWS_ACCESS_KEY_ID AWS_SECRET_ACCESS_KEY AWS_SESSION_TOKEN \
              TF_DB_USERNAME TF_DB_PASSWORD TF_EC2_PUBLIC_KEY \
              TF_MOODLE_ADMIN_PASSWORD TF_SSH_ALLOWED_CIDR; do
    if [ -z "${!nome}" ]; then
      echo "::error::Secret ${nome} não cadastrado. Cadastre em Settings → Secrets and variables → Actions → Secrets."
      faltando=1
    fi
  done
  for nome in TF_PROJECT_NAME TF_DB_NAME; do
    if [ -z "${!nome}" ]; then
      echo "::error::Variable ${nome} não cadastrada. Cadastre em Settings → Secrets and variables → Actions → Variables."
      faltando=1
    fi
  done
  if [ "${faltando}" -ne 0 ]; then
    echo "Configuração incompleta: veja docs/ci-cd.md." >&2
    exit 1
  fi
  echo "Todos os secrets e variables obrigatórios estão preenchidos."
```

- Um secret que não existe chega ao job como **string vazia** (não dá erro), por isso o teste é `-z`.
- `${!nome}` é *expansão indireta* do bash: lê a variável cujo nome está em `nome`. Assim o laço imprime só o **nome**, nunca o valor.
- `::error::` é um *workflow command*: o GitHub mostra a mensagem como anotação vermelha no topo da execução, sem precisar abrir o log.
- O laço não para no primeiro erro: lista **todos** os que faltam de uma vez.

### Step 3 — Credenciais AWS

`aws-actions/configure-aws-credentials@v4` com `aws-access-key-id`, `aws-secret-access-key`, `aws-session-token` e `aws-region: us-east-1`. A action exporta as credenciais como variáveis de ambiente para os steps seguintes e chama `sts:GetCallerIdentity`: se o token do Lab tiver expirado, a execução falha **aqui**, com erro de credencial, antes do Terraform.

### Step 4 — Versão do Terraform

```yaml
uses: hashicorp/setup-terraform@v3
with:
  terraform_version: "~1.16.0"
  terraform_wrapper: false
```

**Escolha da versão:** `~1.16.0`, na sintaxe *semver* do npm usada pela action, significa `>= 1.16.0` e `< 1.17.0` (a última correção da 1.16). Não confundir com o `~> 1.9` do Terraform, que significa `>= 1.9` e `< 2.0`.

| Opção | Satisfaz `~> 1.9`? | Problema |
|---|---|---|
| `latest` | hoje sim | uma futura 2.0 quebraria o `required_version` e o `init` falharia |
| `^1.9` (equivale ao `~> 1.9`) | sim | pode subir para a 1.17 (já lançada), que nunca rodou contra este código |
| **`~1.16.0`** | **sim** | nenhum: é a mesma versão menor do WSL (`v1.16.0`), onde `fmt`/`validate` são rodados |

O plan é o passo que antecede o `apply` do usuário, então ele deve se comportar como o ambiente local. O `terraform-validate.yml` continua com a versão mais recente (steering, seção 5), o que serve de aviso antecipado de incompatibilidade com versões novas.

**`terraform_wrapper: false`:** por padrão, a action instala um *wrapper* (um script Node.js no lugar do binário) que captura a saída de cada comando para expô-la como outputs do step (`stdout`, `exitcode`). Este workflow não usa esses outputs, e o wrapper é uma camada a mais entre o step e o binário, com histórico de interferir em saídas redirecionadas e em códigos de saída. Desligado, `terraform` é o binário real, igual ao do WSL.

### Step 5 — Init

`terraform init -input=false`, **sem** `-backend=false`:

- `-backend=false` (usado no `terraform-validate.yml`) pula a configuração do backend. Serve para `validate`, que não lê state, mas o `plan` precisa de um backend para ler o state e comparar com a AWS.
- O bloco `backend "s3"` em `terraform/main.tf` está comentado, então o backend é o **local** padrão (`terraform.tfstate` na pasta). No Runner o arquivo não existe e o state começa vazio.
- `-input=false` faz o Terraform falhar em vez de esperar uma digitação que nunca virá (não há teclado no Runner).
- O `.terraform.lock.hcl` versionado tem hashes `zh:` de todas as plataformas e `h1:` de `linux_amd64` (mesma plataforma do Runner), então o init baixa exatamente o provider `5.100.0` usado localmente.

Confirmação local (tarefa 1): rodar esse mesmo comando no WSL sobre uma cópia de `terraform/` no scratchpad (para não tocar em `.terraform/` nem no lock file do repositório) e verificar que o init termina com sucesso e o lock file não muda.

### Step 6 — Plan

`terraform plan -input=false -out=tfplan`, com os 7 `TF_VAR_*` no `env` do step. Sem `-detailed-exitcode`: o exit code é 0 com ou sem mudanças e 1 em erro (com essa flag, "há mudanças" vira exit 2 e o step ficaria vermelho).

**Limitação conhecida:** como o state no Runner começa vazio, o plan sempre mostra `13 to add`, mesmo que a infraestrutura já exista. Isso não afeta o `apply` do usuário (que usa o state local dele). A correção (backend S3 com lock em DynamoDB) fica como `# TODO:` de melhoria futura no workflow.

### Step 7 — Resumo no Step_Summary

```yaml
env:
  SSH_CIDR: ${{ secrets.TF_SSH_ALLOWED_CIDR }}
run: |
  {
    echo "## Terraform Plan"
    echo
    echo '```'
    terraform show -no-color tfplan | sed "s#${SSH_CIDR//./\\.}#***#g"
    echo '```'
  } >> "$GITHUB_STEP_SUMMARY"
```

Verificação dos valores sensíveis (Requisito 3.5), feita sobre o código Terraform atual:

| Valor | Onde aparece no plan | Como sai no resumo |
|---|---|---|
| `db_username`, `db_password` | `aws_db_instance` | `(sensitive value)`: variáveis `sensitive = true` |
| `ec2_public_key` | `aws_key_pair.public_key` | `(sensitive value)` |
| `moodle_admin_password` e senhas do banco no `user_data` | `aws_instance.user_data_base64` | `(sensitive value)`: o `templatefile()` recebe valores sensíveis, e o resultado herda a marcação |
| `ssh_allowed_cidr` | regra de ingresso 22 do SG da EC2 | **texto puro** no `terraform show`: a variável não é `sensitive` |
| `project_name`, `db_name` | nomes e tags | texto puro (são públicos) |

Para o `ssh_allowed_cidr`, o `sed` troca o CIDR por `***`. Não dependemos do mascaramento automático do GitHub, que é garantido nos logs, mas não sabemos se é garantido no Step_Summary. `${SSH_CIDR//./\\.}` escapa os pontos (que no `sed` casariam com qualquer caractere), e o `#` é o delimitador porque o CIDR contém `/`. Marcar a variável como `sensitive` no Terraform seria a solução definitiva, mas altera código Terraform, fora do escopo desta spec.

O bloco ` ``` ` faz o GitHub renderizar o plano como texto monoespaçado. O limite do Step_Summary (1 MiB) fica muito acima do tamanho deste plano.

### Por que o tfplan nunca vira artifact

O arquivo `tfplan` guarda **os valores reais** de todas as variáveis, inclusive as sensíveis: a marcação `sensitive` só esconde valores na *exibição*, não no arquivo. Um artifact pode ser baixado por qualquer pessoa com acesso de leitura ao repositório e fica guardado por 90 dias. Por isso o workflow não usa `actions/upload-artifact`, e um comentário no topo do workflow registra o motivo. O Runner é destruído ao fim do job, levando o arquivo junto.

### TODOs

Os TODOs do stub saem. Fica um `# TODO:` de melhoria futura: "configurar backend remoto (S3 + DynamoDB) para o plan comparar com a infraestrutura real; em produção, trocar as chaves de acesso por OIDC". O OIDC é um mecanismo em que a AWS confia diretamente no GitHub e emite credenciais por execução, sem secrets; o Learn Lab não permite, porque exige criar `aws_iam_role`.

### `docs/ci-cd.md`

Seções curtas:

1. **Os 4 workflows:** tabela com nome, gatilho e o que valida (`docker-lint`: push/PR em `docker/**`; `terraform-validate`: push/PR na `main` em `terraform/**`, `fmt -check` e `validate`; `terraform-plan`: manual, plan contra a AWS; `health-check`: manual, recebe `moodle_url`).
2. **Secrets e variables:** a tabela acima (nomes exatos, significado, exemplo de formato como `203.0.113.10/32` ou `ssh-ed25519 AAAA...`) e a diferença entre secret e variable.
3. **Credenciais do Lab:** expiram em ~4 h; antes de cada execução, iniciar o Lab, abrir "AWS Details" e atualizar os 3 secrets AWS.
4. **Como disparar:** Actions → workflow → Run workflow (branch `main`; no health check, preencher `moodle_url` com `http://<ec2_public_dns>`). O botão só aparece quando o workflow existe na branch padrão.
5. **Limitações:** state vazio no Runner (sempre `13 to add`) e o tfplan não publicado.

### `docs/processo-desenvolvimento.md`

Só a linha 12 da tabela muda, separando o que esta spec entrega do que continua pendente:

```
| CI/CD (`terraform-plan.yml`) e `docs/ci-cd.md` | Claude Code | `.kiro/specs/ci-terraform-plan/` |
| Documentação de arquitetura | Claude Code | a definir |
```

---

## Error Handling

| Situação | Onde falha | Mensagem |
|---|---|---|
| Secret ou variable não cadastrado | step 2 | anotação `::error::` em PT-BR com o nome e onde cadastrar |
| Token do Lab expirado | step 3 | erro de credencial da action AWS (`ExpiredToken`) |
| Versão do Terraform fora do `required_version` | step 5 | erro do `init`; não ocorre com `~1.16.0` |
| `ssh_allowed_cidr` inválido ou `0.0.0.0/0` | step 6 | `error_message` da `validation` já existente no Terraform |
| Senha do admin fraca | step 6 | `error_message` da `validation` de `moodle_admin_password` |
| Workflow não aparece na aba Actions | — | ainda não está na `main`; ver `docs/ci-cd.md` |

---

## Testing Strategy

Local (Claude Code):

1. `terraform init -input=false` no WSL, sobre uma cópia de `terraform/` no scratchpad: sucesso e lock file inalterado.
2. Parse com `yaml.safe_load` e asserções em Python: gatilho único `workflow_dispatch`; `permissions == {"contents": "read"}`; job `terraform-plan`; ordem dos 7 steps; todo step com `name:`; nenhum `upload-artifact`; nenhum `-backend=false`; os 10 nomes de secrets/vars presentes. Observação: o PyYAML lê a chave `on:` como o booleano `True`, então a asserção acessa `data[True]`.
3. Conferência visual: cada step com comentário na linha acima (o teste do template só checa o `name:`).
4. `bash -n` nos scripts dos steps 2 e 7, extraídos do YAML (detecta erro de sintaxe antes do GitHub).
5. `pytest tests/`.

No GitHub (usuário, após o merge na `main`): cadastrar secrets e variables, executar o workflow e conferir `Plan: 13 to add, 0 to change, 0 to destroy.` no resumo, sem senha nem CIDR visíveis.
