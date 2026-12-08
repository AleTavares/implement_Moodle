# Implementation Plan: Moodle na AWS (Learner Lab)

## Overview

Executar em ordem, uma task por vez. Nenhuma task precisa de credenciais AWS. Os arquivos de código já validados estão em `.kiro/specs/moodle-aws/files/`: **copie, não reescreva**. Se uma verificação falhar, pare e reporte (não improvise).

## Tasks

- [x] 1. Docker: copiar os 2 arquivos e verificar o lint
  - `cp .kiro/specs/moodle-aws/files/docker/Dockerfile docker/Dockerfile && cp .kiro/specs/moodle-aws/files/docker/.env.example docker/.env.example`
  - Verificar: `docker run --rm -i hadolint/hadolint < docker/Dockerfile` → exit 0; `grep -c Admin1234 docker/.env.example` → 0
  - _Requirements: 1.3, 1.4, 7.1_

- [x] 2. Docker local (Categoria 1): validar sem alterar nada
  - `cd docker && cp .env.example .env && docker compose config --quiet && docker compose up -d --build`
  - Aguardar até 5 min e rodar `../scripts/health-check.sh http://localhost:8080` (exit 0); depois `docker compose down` (sem `-v`)
  - _Requirements: 1.1, 1.2_

- [x] 3. Terraform: copiar a árvore inteira e validar
  - `mkdir -p terraform && cp -r .kiro/specs/moodle-aws/files/terraform/. terraform/`
  - Verificar: `cd terraform && terraform init -backend=false -input=false && terraform fmt -check -recursive && terraform validate`
  - Verificar: `grep -rnE 'TODO|resource "aws_(iam|route53|acm|cloudfront|nat)' terraform --include=*.tf --include=*.sh` → vazio
  - Não criar `terraform.tfvars` (é do usuário)
  - _Requirements: 2.1–2.5, 3.1–3.6, 4.1–4.3, 5.1–5.4_

- [x] 4. Workflow de plan: substituir o stub
  - `cp .kiro/specs/moodle-aws/files/.github/workflows/terraform-plan.yml .github/workflows/terraform-plan.yml`
  - Verificar: `python3 -c "import yaml;yaml.safe_load(open('.github/workflows/terraform-plan.yml'))"`
  - _Requirements: 6.1, 6.2_

- [x] 5. Scripts
  - `cp .kiro/specs/moodle-aws/files/scripts/lab-session.sh .kiro/specs/moodle-aws/files/scripts/gen_diagram.py scripts/ && chmod +x scripts/lab-session.sh`
  - Verificar: `bash -n scripts/lab-session.sh && ./scripts/lab-session.sh; test $? -eq 1` (sem argumento, imprime a ajuda e sai com 1)
  - _Requirements: 9.1, 9.2_

- [x] 6. Diagrama (via Docker; a máquina não tem pip nem graphviz)
  - Na raiz: `docker run --rm -v "$PWD":/w -w /w python:3.12-slim sh -c "apt-get update -qq && apt-get install -y -qq graphviz >/dev/null && pip install -q diagrams && python scripts/gen_diagram.py && chown $(id -u):$(id -g) docs/img/architecture.png"`
  - Verificar: `file docs/img/architecture.png` → PNG
  - _Requirements: 8.2_

- [x] 7. `docs/architecture-design.md`: única task de escrita; seguir a seção "Documento de arquitetura" do design.md
  - Verificar: `grep -c "<!-- TODO" docs/architecture-design.md` → 0; `grep -c "^## " docs/architecture-design.md` → 7; `grep -c "^### " docs/architecture-design.md` → 7
  - _Requirements: 8.1, 8.3_

- [x] 8. Fechamento
  - Varredura: `git grep -nE "Admin1234|AKIA[0-9A-Z]{16}|ASIA[0-9A-Z]{16}" -- . ':!docs' ':!tests' ':!.kiro'` → vazio
  - Em `docs/uso-de-ia.md`, acrescentar à tabela "Registro" uma linha: data de hoje | Kiro | Tasks 1–8 (cópia dos arquivos validados, diagrama e documento de arquitetura). Não alterar o resto
  - **Não** fazer commit nem push. Informar ao usuário que o Kiro terminou e que ele deve seguir a seção Notes (sessão do lab)
  - _Requirements: 7.2, 9.3_

## Task Dependency Graph

```json
{
  "waves": [
    { "wave": 1, "tasks": ["1", "3", "5"] },
    { "wave": 2, "tasks": ["2", "4", "6"] },
    { "wave": 3, "tasks": ["7"] },
    { "wave": 4, "tasks": ["8"] }
  ]
}
```

## Notes

Sessão do Learner Lab (HUMANO, fora do Kiro; ~1 h numa única sessão):
1. Uma vez só: fazer o fork no GitHub e `git remote set-url origin https://github.com/<usuario>/<fork>.git`; `ssh-keygen -t ed25519 -f ~/.ssh/moodle-lab -N ""`; `cp terraform/terraform.tfvars.example terraform/terraform.tfvars` e preencher (`ssh_allowed_cidr = "<IP>/32"`; `ec2_public_key` = conteúdo de `~/.ssh/moodle-lab.pub`).
2. Commit + push em `main` (dispara `terraform-validate` e `docker-lint`).
3. Iniciar o lab no portal → AWS Details → copiar o bloco "AWS CLI" para `~/.aws/credentials`.
4. `export GH_REPO=<usuario>/<fork>`
5. `./scripts/lab-session.sh secrets` → valida as credenciais, confirma o instance profile e grava os 7 secrets.
6. `./scripts/lab-session.sh deploy` → apply (~10 min por causa do RDS), espera o Moodle (~10–15 min), roda o health check e dispara `terraform-plan` e `health-check`.
7. `gh run list -R $GH_REPO` → conferir os 4 workflows verdes. Gerar o link da AWS Pricing Calculator, colar no `docs/architecture-design.md`, commit + push.
8. Fim: `./scripts/lab-session.sh destroy`, ou deixar no ar para a correção (numa sessão nova: `secrets` e depois `status`, que atualiza o DNS e testa o Moodle).
- Se as credenciais expirarem no meio: copiar o bloco de novo e repetir o mesmo subcomando.
