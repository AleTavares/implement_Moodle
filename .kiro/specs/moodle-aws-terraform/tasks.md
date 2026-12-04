# Implementation Plan: Moodle AWS Terraform — Finalização

## Overview

Este plano cobre as ações de finalização do projeto **Moodle AWS Terraform**. A infraestrutura Terraform está implementada e validada (`terraform fmt`, `terraform validate` e `terraform plan` passaram). `terraform apply` **não deve ser executado** no contexto desta spec.

As tarefas cobrem: remoção dos marcadores `# TODO:` nos arquivos Terraform e scripts, atualização do teste que verifica a presença desses marcadores, correções pontuais no documento de arquitetura, complemento do arquivo de exemplo de variáveis, e validações locais (formatação e testes).

## Tasks

- [x] 1. Remover `# TODO:` dos 10 arquivos `.tf`
  - Remover apenas a linha `# TODO: Revise as configuracoes deste arquivo antes de executar o deploy.` (linha 1) de cada arquivo, sem alterar nenhum código funcional
  - Arquivos alvo: `terraform/main.tf`, `terraform/variables.tf`, `terraform/modules/networking/main.tf`, `terraform/modules/networking/variables.tf`, `terraform/modules/networking/outputs.tf`, `terraform/modules/database/main.tf`, `terraform/modules/database/variables.tf`, `terraform/modules/database/outputs.tf`, `terraform/modules/compute/variables.tf`, `terraform/modules/compute/outputs.tf`
  - Arquivos que **não** devem ser alterados: `terraform/versions.tf` e `terraform/modules/compute/main.tf` (nenhum deles contém o marcador)
  - Preservar todo o código funcional (blocos `resource`, `variable`, `output`, `module`, `data`) sem nenhuma alteração
  - _Requisitos: 1.1, 1.2, 1.3, 1.4, 1.5_

- [x] 2. Remover `# TODO:` do `terraform/modules/compute/user_data.sh`
  - Remover apenas a linha `# TODO: Revise as configuracoes deste arquivo antes de executar o deploy.` (linha 1), preservando o restante do script intacto
  - Após a remoção, `#!/bin/bash` deve passar a ser a primeira linha do arquivo
  - _Requisitos: 1.1, 1.2, 1.3, 1.4, 1.5_

- [ ] 3. Atualizar `tests/test_todo_comments.py`
  - [ ] 3.1 Ampliar `_EXCLUDED_FILES` com os 11 arquivos modificados nas Tarefas 1 e 2
    - Incluir na lista os 10 arquivos `.tf` da Tarefa 1 mais o `user_data.sh` da Tarefa 2
    - Novo conteúdo de `_EXCLUDED_FILES` deve conter: `terraform/versions.tf` (já presente) mais os 11 arquivos novos
    - Atualizar o comentário explicativo da lista para documentar que esses arquivos foram intencionalmente limpos
    - _Requisitos: 1.1, 1.2, 1.3_
  - [ ] 3.2 Verificar que smoke tests e `@given` continuam cobrindo arquivos `docker/` e `.github/workflows/`
    - Confirmar que `test_docker_compose_has_todo`, `test_env_example_has_todo` e `test_docker_directory_exists` não foram alterados
    - Confirmar que o `@given` `test_config_files_have_todo_comment` e o parametrizado `test_each_config_file_has_todo_comment` continuam operando sobre os arquivos não excluídos (ex.: `docker/docker-compose.yml`, `docker/.env.example`, `docker/docker-compose.aws.yml`)
    - _Requisitos: 1.1, 1.2, 1.3_

- [ ] 4. Corrigir referência `LabRole` → `LabInstanceProfile` em `docs/architecture-design.md`
  - Na seção **Componentes**, subseção Instância EC2, substituir qualquer ocorrência de `LabRole` usada como nome do instance profile por `LabInstanceProfile`
  - O valor correto é `LabInstanceProfile` (nome do IAM Instance Profile); `LabRole` é o nome da IAM Role subjacente
  - O código Terraform usa `data "aws_iam_instance_profile" "lab_role" { name = "LabInstanceProfile" }` — o documento deve refletir esse nome
  - _Requisitos: 2.5, 2.7, 2.8_

- [ ] 5. Preencher célula vazia de transferência de dados na tabela de Custo Estimado em `docs/architecture-design.md`
  - Localizar a linha de transferência de dados na tabela de Custo Estimado
  - Preencher a célula com uma nota que deixe explícito que o valor não é fixo, por exemplo: `< 1,00 (primeiros 100 GB/mês gratuitos na AWS; varia conforme o tráfego)`
  - **Não inventar um valor fixo** — o custo real varia conforme o volume de tráfego
  - _Requisitos: 2.6_

- [ ] 6. Adicionar `github_repo_url` ao `terraform/terraform.tfvars.example`
  - Acrescentar a linha abaixo ao final do arquivo, mantendo o alinhamento existente:
    ```
    github_repo_url       = "https://github.com/Pablao02/implement_Moodle.git"
    ```
  - As demais 10 linhas existentes não devem ser alteradas
  - _Requisitos: 9.7_

- [ ] 7. Checkpoint — verificar formatação Terraform
  - Executar `terraform fmt -check -recursive` no diretório `terraform/` e confirmar exit code 0
  - Se algum arquivo reportar diferença de formatação, corrigir com `terraform fmt` antes de prosseguir
  - Garantir que nenhum dos 10 arquivos `.tf` modificados na Tarefa 1 apresenta quebra de formatação HCL
  - _Requisitos: 3.1, 3.6, 3.7_

- [ ] 8. Executar suíte de testes e confirmar que todos passam
  - Executar `pytest tests/ -v --tb=short` e confirmar exit code 0
  - O número de testes que passam deve ser igual ou superior a 65
  - Confirmar que não há regressões em testes não relacionados às Tarefas 1–3
  - _Requisitos: 1.1, 1.2, 1.3, 3.1_

- [ ] 9. Checkpoint final — confirmar ausência de TODO em `terraform/`
  - Executar `grep -r "# TODO:" terraform/` na raiz do repositório
  - Confirmar que a saída é vazia (nenhuma correspondência encontrada)
  - _Requisitos: 1.1, 1.2, 1.3_

## Notes

- Tarefas marcadas com `*` são opcionais e podem ser puladas para uma entrega mais rápida
- `terraform apply` **não deve ser executado** — está fora do escopo desta spec
- As Tarefas 1 e 2 são independentes entre si e podem ser realizadas em paralelo
- A Tarefa 3 depende das Tarefas 1 e 2 (testa os arquivos já limpos)
- A Tarefa 7 depende da Tarefa 1 (verifica formatação dos arquivos `.tf` alterados)
- A Tarefa 8 depende das Tarefas 1, 2 e 3 (a suíte de testes precisa do arquivo de teste atualizado)
- A Tarefa 9 depende das Tarefas 1 e 2 (verifica ausência de TODO nos arquivos modificados)
- Os checkpoints (Tarefas 7 e 9) devem ser executados em sessão de terminal na raiz do repositório

## Task Dependency Graph

```json
{
  "waves": [
    { "id": 0, "tasks": ["1", "2", "4", "5", "6"] },
    { "id": 1, "tasks": ["3.1"] },
    { "id": 2, "tasks": ["3.2", "7"] },
    { "id": 3, "tasks": ["8"] },
    { "id": 4, "tasks": ["9"] }
  ]
}
```
