# Requirements Document

> Spec gerada com Claude Code, seguindo o processo de specs e o steering `.kiro/steering/projeto.md`. Ver `docs/processo-desenvolvimento.md`.

## Introduction

Esta spec implementa o workflow `.github/workflows/terraform-plan.yml`, hoje um stub com `on: {}`. Ele vale 4 pts na rubrica (Categoria 3): "implementado com `workflow_dispatch` e executa `terraform plan` com sucesso". O workflow é disparado manualmente, autentica na AWS com as credenciais temporárias do Learn Lab (guardadas como secrets do repositório) e publica o resumo do plano na página da execução.

Também cria `docs/ci-cd.md`, com o guia dos 4 workflows e da configuração de secrets e variables, e atualiza a tabela de `docs/processo-desenvolvimento.md`.

A entrega deve passar no parse YAML e em `pytest tests/`. A execução real do workflow no GitHub é feita pelo usuário após o merge na `main`.

### Escopo de arquivos

- Reescrito (hoje é stub): `.github/workflows/terraform-plan.yml`.
- Novo: `docs/ci-cd.md`.
- Alterado: `docs/processo-desenvolvimento.md` (só a linha de CI/CD da tabela).
- Fora do escopo: os outros workflows (`docker-lint.yml`, `terraform-validate.yml`, `health-check.yml`) e todo o código Terraform.

---

## Glossary

- **Workflow_Plan**: arquivo `.github/workflows/terraform-plan.yml`.
- **Runner**: máquina virtual `ubuntu-latest` do GitHub Actions que executa o job.
- **Secret**: valor cifrado em Settings → Secrets and variables → Actions → *Secrets*. O GitHub mascara o valor nos logs (aparece `***`) e ninguém consegue lê-lo de volta pela interface, nem o dono do repositório. Usado para senhas, chaves e credenciais.
- **Variable**: valor em texto puro em Settings → Secrets and variables → Actions → *Variables*. Aparece nos logs e pode ser lido por quem tem acesso ao repositório. Usado para configuração não sigilosa.
- **TF_VAR_\***: convenção do Terraform: uma variável de ambiente `TF_VAR_db_name` preenche a variável `db_name`, sem precisar de `terraform.tfvars` (que não existe no Runner, pois nunca é versionado).
- **tfplan**: arquivo binário gerado por `terraform plan -out=tfplan`. Contém os valores de todas as variáveis, inclusive as sensíveis, em texto puro.
- **Step_Summary**: página de resumo da execução no GitHub, alimentada pelo arquivo `$GITHUB_STEP_SUMMARY`.
- **Credenciais_Lab**: `AWS_ACCESS_KEY_ID`, `AWS_SECRET_ACCESS_KEY` e `AWS_SESSION_TOKEN` temporárias do AWS Learn Lab, que expiram em cerca de 4 horas.

---

## Requirements

### Requisito 1 — Gatilho e permissões

**User Story:** Como aluno, quero disparar o plan só manualmente, porque as Credenciais_Lab expiram e um plan automático em cada push falharia com token expirado.

#### Critérios de Aceitação

1. THE Workflow_Plan SHALL ter como único gatilho `workflow_dispatch` (sem `push`, `pull_request` ou `schedule`).
2. THE Workflow_Plan SHALL declarar `permissions: contents: read` (menor privilégio para o `GITHUB_TOKEN`: o job só precisa ler o código).
3. THE Workflow_Plan SHALL ter um único job `terraform-plan`, em `ubuntu-latest`, com `defaults.run.working-directory: terraform`.

### Requisito 2 — Validação dos secrets e variables

**User Story:** Como aluno, quero que o workflow falhe logo no início com uma mensagem clara se eu esqueci de cadastrar algo, em vez de um erro confuso do Terraform ou da AWS no meio do plan.

#### Critérios de Aceitação

1. THE primeiro step após o checkout SHALL verificar se cada secret obrigatório está preenchido: os 3 das Credenciais_Lab e os 5 do Terraform (Requisito 4.2).
2. IF algum estiver vazio, THEN THE step SHALL listar o nome de cada um que falta, com mensagem em PT-BR indicando onde cadastrá-lo, e encerrar com exit code diferente de 0.
3. THE mesma verificação SHALL valer para as 2 variables obrigatórias (Requisito 4.3).
4. THE step SHALL NOT imprimir o valor de nenhum secret, apenas os nomes.

### Requisito 3 — Steps do plan

**User Story:** Como aluno, quero um plan reproduzível que use a mesma versão de Terraform e as mesmas variáveis do projeto local.

#### Critérios de Aceitação

1. THE job SHALL executar, nesta ordem: checkout (`actions/checkout@v4`) → validação (Requisito 2) → credenciais (`aws-actions/configure-aws-credentials@v4`, com `aws-access-key-id`, `aws-secret-access-key` e `aws-session-token` vindos de secrets e `aws-region: us-east-1`) → instalação do Terraform (`hashicorp/setup-terraform@v3`) → `terraform init -input=false` → `terraform plan -input=false -out=tfplan` → resumo no Step_Summary.
2. THE versão do Terraform instalada SHALL satisfazer `required_version = "~> 1.9"` de `terraform/versions.tf`, e a escolha SHALL ser justificada no design e num comentário do workflow.
3. THE `terraform init` SHALL ser adequado a um plan: sem `-backend=false` (o plan precisa de um backend inicializado; hoje o projeto usa o backend local padrão, pois o `backend "s3"` em `terraform/main.tf` está comentado). Essa adequação SHALL ser confirmada localmente durante a implementação.
4. THE step de resumo SHALL gravar `terraform show -no-color tfplan` no Step_Summary, dentro de um bloco de código.
5. THE Step_Summary SHALL NOT exibir valores sensíveis (o `terraform show` substitui variáveis `sensitive = true` e valores derivados delas por `(sensitive value)`); isso SHALL ser verificado no design.
6. THE Workflow_Plan SHALL NOT executar `terraform apply`.

### Requisito 4 — Variáveis do Terraform via ambiente

**User Story:** Como aluno, quero que as variáveis sem `default` cheguem ao Terraform sem arquivo `.tfvars` no Runner e sem expor senhas.

#### Critérios de Aceitação

1. THE variáveis sem `default` SHALL chegar ao `terraform plan` como variáveis de ambiente `TF_VAR_*`.
2. THE variáveis sensíveis `db_username`, `db_password`, `ec2_public_key`, `moodle_admin_password` e `ssh_allowed_cidr` SHALL vir de `secrets` (`TF_DB_USERNAME`, `TF_DB_PASSWORD`, `TF_EC2_PUBLIC_KEY`, `TF_MOODLE_ADMIN_PASSWORD`, `TF_SSH_ALLOWED_CIDR`; nomes finais definidos no design).
3. THE variáveis não sensíveis `project_name` e `db_name` SHALL vir de `vars` (Actions Variables).
4. THE variáveis com `default` (`aws_region`, `ec2_instance_type`) SHALL NOT ser passadas, para o CI usar os mesmos valores padrão do projeto.
5. THE Workflow_Plan SHALL NOT gravar `terraform.tfvars` nem nenhum arquivo com segredos no Runner, além do próprio tfplan.

### Requisito 5 — Proteção do tfplan

**User Story:** Como aluno, quero ter certeza de que as senhas do banco e do Moodle não vazam por um artifact do workflow.

#### Critérios de Aceitação

1. THE Workflow_Plan SHALL NOT publicar o tfplan como artifact (`actions/upload-artifact`) nem por qualquer outro meio.
2. THE Workflow_Plan SHALL conter um comentário explicando que o tfplan contém as senhas em texto puro e que qualquer pessoa com acesso de leitura ao repositório poderia baixar um artifact.

### Requisito 6 — Testes e convenções do template

**User Story:** Como aluno, quero manter os testes do template verdes e o workflow legível para a correção.

#### Critérios de Aceitação

1. THE cada step do Workflow_Plan SHALL ter `name:` e um comentário explicativo em PT-BR na linha acima (exigência de `tests/test_workflow_step_comments.py` e do steering).
2. THE comandos dos steps SHALL ser bash (nunca sintaxe PowerShell).
3. THE TODOs do stub ("complete este workflow", "remova esta linha") SHALL ser removidos; se houver `# TODO:`, apenas de melhoria futura (ex.: backend remoto S3).

### Requisito 7 — Documentação

**User Story:** Como aluno (e como professor corrigindo), quero um guia curto de como configurar e disparar os workflows.

#### Critérios de Aceitação

1. THE `docs/ci-cd.md` SHALL descrever os 4 workflows: gatilho e o que cada um valida.
2. THE `docs/ci-cd.md` SHALL listar os nomes exatos dos secrets e das variables a cadastrar em Settings → Secrets and variables → Actions, com o significado e um exemplo de formato (nunca um valor real).
3. THE `docs/ci-cd.md` SHALL avisar que as Credenciais_Lab expiram em ~4 h e que os 3 secrets AWS devem ser atualizados antes de cada execução.
4. THE `docs/ci-cd.md` SHALL explicar como disparar `terraform-plan.yml` e `health-check.yml` (aba Actions → Run workflow) e que o botão só aparece quando o workflow está na branch padrão (`main`).
5. THE `docs/ci-cd.md` SHALL registrar a limitação de que, sem backend remoto, o state no Runner começa vazio: o plan sempre mostra a criação de todos os recursos, mesmo que já existam na AWS.
6. THE linha de CI/CD da tabela em `docs/processo-desenvolvimento.md` SHALL apontar para `.kiro/specs/ci-terraform-plan/` (a parte de "documentação de arquitetura" continua a definir).

### Requisito 8 — Verificação

**User Story:** Como aluno, quero saber que o workflow está correto antes de gastar uma sessão do Lab para testá-lo.

#### Critérios de Aceitação

1. THE Claude Code SHALL validar o YAML do Workflow_Plan com um parse em Python (`yaml.safe_load`) e conferir gatilho, permissões, ordem dos steps e ausência de `upload-artifact`.
2. THE Claude Code SHALL rodar `pytest tests/` com sucesso.
3. WHEN o usuário executar o Workflow_Plan no GitHub após o merge na `main`, THE execução SHALL terminar com sucesso e o Step_Summary SHALL mostrar `Plan: 13 to add, 0 to change, 0 to destroy.`
