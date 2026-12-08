# Implementation Plan: ci-terraform-plan

> Spec gerada com Claude Code, seguindo o processo de specs e o steering `.kiro/steering/projeto.md`. Ver `docs/processo-desenvolvimento.md`.

## Overview

Implementação do workflow `terraform-plan.yml`, do guia `docs/ci-cd.md` e da linha de CI/CD em `docs/processo-desenvolvimento.md`. A ordem começa pela confirmação local do `init`, porque o design depende dela; depois vem o workflow, a documentação e a verificação.

A entrega está completa quando o parse do YAML com as asserções do design, o `bash -n` dos scripts e o `pytest tests/` passam. A tarefa 6 é do usuário.

---

## Tasks

- [x] 1. Confirmar localmente o `terraform init` do plan
  - No WSL, copiar `terraform/` (sem `.terraform/` e sem `*.tfstate*`) para o scratchpad e rodar `terraform init -input=false` na cópia
  - Conferir que o init termina com "Terraform has been successfully initialized", que o backend é o local e que o `.terraform.lock.hcl` da cópia não muda (`diff` com o original)
  - Não gravar a saída em arquivos do repositório
  - _Requisitos: 3.3_

- [x] 2. Reescrever `.github/workflows/terraform-plan.yml`
  - [x] 2.1 Cabeçalho: comentário explicando o workflow, o motivo do gatilho manual e o motivo de o tfplan não virar artifact; `on: workflow_dispatch`; `permissions: contents: read`
  - [x] 2.2 Job `terraform-plan`: `ubuntu-latest`, `timeout-minutes: 15`, `defaults.run` com `shell: bash` e `working-directory: terraform`
  - [x] 2.3 Steps 1–2: checkout; validação dos 8 secrets e 2 variables (laço com `${!nome}`, `::error::` em PT-BR, só nomes, `exit 1`)
  - [x] 2.4 Steps 3–4: `configure-aws-credentials@v4` (3 secrets, `us-east-1`); `setup-terraform@v3` com `terraform_version: "~1.16.0"` e `terraform_wrapper: false`, com comentário justificando a versão
  - [x] 2.5 Steps 5–6: `terraform init -input=false`; `terraform plan -input=false -out=tfplan` com os 7 `TF_VAR_*` no `env` do step
  - [x] 2.6 Step 7: `terraform show -no-color tfplan` com o CIDR trocado por `***` via `sed`, dentro de bloco de código, no `$GITHUB_STEP_SUMMARY`
  - Todo step com `name:` e comentário em PT-BR na linha acima; remover os TODOs do stub; um `# TODO:` de melhoria futura (backend S3 + OIDC)
  - _Requisitos: 1.1–1.3, 2.1–2.4, 3.1–3.6, 4.1–4.5, 5.1, 5.2, 6.1–6.3_

- [x] 3. Criar `docs/ci-cd.md`
  - Tabela dos 4 workflows (gatilho e o que valida)
  - Tabela de secrets e variables com nomes exatos, significado e exemplo de formato (sem valores reais); diferença entre secret e variable
  - Aviso das credenciais do Lab (~4 h; atualizar os 3 secrets AWS antes de cada execução)
  - Como disparar `terraform-plan.yml` e `health-check.yml` (botão só na branch `main`)
  - Limitações: state vazio no Runner (sempre `13 to add`) e tfplan não publicado
  - _Requisitos: 7.1–7.5_

- [x] 4. Atualizar `docs/processo-desenvolvimento.md`
  - Só a linha de CI/CD: dividir em "CI/CD (`terraform-plan.yml`) e `docs/ci-cd.md`" → `.kiro/specs/ci-terraform-plan/` e "Documentação de arquitetura" → a definir
  - _Requisitos: 7.6_

- [x] 5. Verificação final
  - [x] 5.1 Parse do workflow com `yaml.safe_load` e asserções do design (gatilho único, permissões, job, ordem dos 7 steps, `name:` em todos, sem `upload-artifact`, sem `-backend=false`, os 10 nomes de secrets/vars)
  - [x] 5.2 `bash -n` nos scripts dos steps 2 e 7 extraídos do YAML
  - [x] 5.3 Conferir os comentários acima de cada step
  - [x] 5.4 `pytest tests/`
  - _Requisitos: 6.1, 8.1, 8.2_

- [x] 6. (Usuário) Executar `terraform-plan.yml` no GitHub após o merge
  - O botão "Run workflow" só aparece quando o workflow está na branch padrão (`main`)
  - Cadastrar os 8 secrets e as 2 variables conforme `docs/ci-cd.md`, com credenciais do Lab recém-copiadas
  - Conferir no resumo da execução `Plan: 13 to add, 0 to change, 0 to destroy.`, sem senha nem CIDR visíveis
  - Verificado pelo usuário em 2026-12-08: execução verde nos 7 steps, `13 to add` no resumo, valores sensíveis e CIDR ocultos
  - _Requisitos: 8.3_
