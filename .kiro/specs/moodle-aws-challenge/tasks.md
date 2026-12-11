# Implementation Plan

> Tasks `[x]` já estão feitas e verificadas: **não reabrir**. Execute só as `[ ]`, em ordem, uma por vez.
> As marcadas com `*` são opcionais.

- [x] 1. Ambiente Docker local (`docker/`): `env_file: .env`, volumes nomeados, porta 8080
  - _Requirements: 1.1–1.4_
- [x] 2. Módulo `networking` (VPC, 1 pública + 2 privadas, IGW, RT, SG ec2/rds)
  - _Requirements: 2.3, 6.2_
- [x] 3. Módulo `database` (PG15, `db.t3.micro`, 20 GB, privado)
  - _Requirements: 2.5, 6.4_
- [x] 4. Módulo `compute` + `user_data.sh` (validado no deploy de 27/11/2026)
  - _Requirements: 2.4, 3.1–3.3_
- [x] 5. Raiz: `versions.tf`, `main.tf`, `variables.tf`, `outputs.tf` (`vpc_id`, `ec2_public_dns`, `rds_endpoint`)
  - _Requirements: 2.1, 2.2, 2.6, 2.7, 6.3, 6.5_
- [x] 6. `docs/architecture-design.md` completo, com diagrama, custo e link da calculadora
  - _Requirements: 5.1–5.6_

- [x] 7. Corrigir `.github/workflows/terraform-validate.yml` (workflow inválido)
  - Abrir só esse arquivo. Apagar a linha `if: ${{ hashFiles('terraform/versions.tf') != '' }}` e as 2 linhas de comentário logo acima dela (`# Só executa se...` / `# precisam criar...`).
  - Não mexer em mais nada.
  - Verificar: `docker run --rm -v "$PWD":/repo -w /repo rhysd/actionlint:latest -shellcheck=` sem saída.
  - _Requirements: 4.1_

- [x] 8. Corrigir `.github/workflows/docker-lint.yml` (hadolint e compose config)
  - Step "Lint do Dockerfile com hadolint": trocar o `run` por
    `docker run --rm -i hadolint/hadolint hadolint --ignore DL3008 --ignore DL3059 - < docker/Dockerfile`
    e trocar o comentário `# TODO:` acima por um comentário explicando por que DL3008/DL3059 são ignoradas
    (versões do apt não são fixáveis na imagem php:8.1-apache; RUNs separados por legibilidade).
  - Antes do step "Validar docker-compose.yml", inserir um step com comentário:
    `# Cria o .env a partir do exemplo, porque o compose referencia env_file: .env`
    `- name: Criar .env a partir do .env.example` / `run: cp docker/.env.example docker/.env`
  - No bloco `on:`: em `push.paths` e em `pull_request.paths`, acrescentar `- '.github/workflows/docker-lint.yml'`
    abaixo de `- 'docker/**'`; e acrescentar `workflow_dispatch:` como último gatilho do `on:`.
  - Verificar: o mesmo comando do hadolint retorna exit 0; actionlint sem saída.
  - _Requirements: 4.2, 4.6_

- [x] 8.1 Gatilhos de `.github/workflows/terraform-validate.yml`
  - Abrir só esse arquivo. No bloco `on:`: em `push.paths` e em `pull_request.paths`, acrescentar
    `- ".github/workflows/terraform-validate.yml"` abaixo de `- "terraform/**"`; e acrescentar `workflow_dispatch:` como último gatilho do `on:`.
  - Motivo: o push das tasks 7–9 só altera `.github/`, e sem isso o workflow não dispara.
  - Verificar: actionlint sem saída.
  - _Requirements: 4.1_

- [x] 9. Comentar os steps de `.github/workflows/terraform-plan.yml`
  - Adicionar 1 linha `# ...` acima de cada um dos 7 steps, descrevendo o que ele faz. Não alterar comandos.
  - Verificar: actionlint sem saída; `pytest tests/test_workflow_step_comments.py -q`.
  - _Requirements: 4.6_

- [x] 10. Verificação local completa
  - Rodar os 4 comandos de "Verificação padrão" da steering; todos devem passar.
  - Em `docker/`: `cp .env.example .env && docker compose up -d`, esperar ~3 min,
    `../scripts/health-check.sh http://localhost:8080` → exit 0; `docker compose restart` e conferir que os volumes continuam; `docker compose down`.
  - _Requirements: 1.1–1.4_

- [x] 11. (MANUAL — aluno, fora do Kiro) GitHub do fork `MarcosSantt/implement_Moodle`
  - Aba **Actions** → "I understand my workflows, go ahead and enable them".
  - Settings → Secrets → Actions: `AWS_ACCESS_KEY_ID`, `AWS_SECRET_ACCESS_KEY`, `AWS_SESSION_TOKEN`,
    `TF_SSH_ALLOWED_CIDR`, `TF_DB_PASSWORD`, `TF_MOODLE_ADMIN_PASSWORD`.
  - Fazer commit/push das tasks 7–9 em `main`, para gerar execuções verdes de `Terraform Validate` e `Docker Lint`.
  - Com o Lab ativo: rodar **Terraform Plan** (dispatch); `terraform apply`; esperar ~10 min; rodar
    **Moodle Health Check** com `moodle_url=http://<ec2_public_dns>`; tirar print das execuções verdes; `terraform destroy`.
  - _Requirements: 4.3–4.5_

- [ ]* 12. Tornar `ec2_public_key` obrigatória (o `aws_key_pair` passa a sempre aparecer no plan)
  - Só se o aluno pedir. Exige o secret `TF_EC2_PUBLIC_KEY` e `TF_VAR_ec2_public_key` no `terraform-plan.yml`.
  - _Requirements: 2.4_

- [ ] 13. (MANUAL — aluno) Abrir o PR para o upstream só depois de 7–11 concluídas
  - _Requirements: 7.1, 7.2_
