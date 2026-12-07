# Tarefas: módulo `networking`

Checklist do módulo `terraform/modules/networking/`. `[x]` só quando a tarefa foi executada e a evidência existe em arquivo. `plan`, `apply` e `destroy` são executados somente pela aluna, com autorização explícita. Requisitos em `requirements.md` (N1 a N8).

## Resumo

| Situação | Tarefas |
|---|---|
| Concluídas e comprovadas por evidência estática | 1, 2, 3, 4, 5 |
| Pendentes | 6, 7, 8, 9, 10 |

Concluído significa implementado e validado estaticamente. **Não** significa provisionado: até a redação desta Spec, nenhum recurso tinha sido criado na AWS. O `terraform apply` posterior e a situação atual dos recursos estão em `docs/architecture-design.md` e `docs/SECURITY-INCIDENT.md`.

## Tarefas

- [x] **1. Criar a estrutura do módulo** (N6, N8)
  - Arquivos: `terraform/modules/networking/{main,variables,outputs}.tf`, ligados em `terraform/main.tf`.
  - **Evidência:** `docs/evidencias/terraform-fmt.txt` (exit 0), `terraform-init.txt` (exit 0) e `terraform-validate.txt` (`Success! The configuration is valid.`, exit 0), de 26/11/2026; capturas `terraform-fmt.png` e `terraform-validate.png`.
  - **Situação: EXECUTADO E COMPROVADO.**

- [x] **2. Implementar VPC, Internet Gateway e subnets** (N1, N2, N3.1)
  - Recursos: `aws_vpc.this`, `aws_internet_gateway.this`, `aws_subnet.public`, `aws_subnet.private`, com as variáveis e a validação de `availability_zones`.
  - **Evidência:** a mesma da tarefa 1 (`terraform-validate.txt`).
  - **Situação: EXECUTADO E COMPROVADO** (validação estática).

- [x] **3. Implementar route tables e associações** (N3.2 a N3.4)
  - Recursos: `aws_route_table.public`, `aws_route_table.private`, `aws_route_table_association.public` e `.private`.
  - **Evidência:** a mesma da tarefa 1.
  - **Situação: EXECUTADO E COMPROVADO** (validação estática).

- [x] **4. Implementar os Security Groups e as regras** (N4, N5)
  - Recursos: `aws_security_group.app` e `.db`, `app_http`, `app_ssh`, `app_all`, `db_postgres`; validações de `ssh_allowed_cidr`.
  - **Evidência:** `terraform-validate.txt` (registra a falha inicial do nome com prefixo `sg-` e a correção) e `terraform-buscas.txt` (`ssh_allowed_cidr` sem default; `0.0.0.0/0` só na rota pública, no SG da EC2 e na validação).
  - **Situação: EXECUTADO E COMPROVADO** (validação estática).

- [x] **5. Verificação estática e restrições do Lab** (N7, N8)
  - Comandos: `terraform fmt -check -recursive`, `terraform init -backend=false`, `terraform validate`; buscas por `aws_iam_*`, `aws_route53_*`, `aws_acm_*` e `aws_cloudfront_*`.
  - **Evidência:** `terraform-fmt.txt`, `terraform-init.txt`, `terraform-validate.txt`, `terraform-buscas.txt` (0 ocorrências proibidas).
  - **Ressalva:** as evidências de 26/11/2026 são anteriores à reversão da EC2 para `t3.micro` em outro módulo. O módulo `networking` não mudou além de um comentário; recapturar é recomendado.
  - **Situação: EXECUTADO E COMPROVADO.**

- [ ] **6. Registrar a busca por NAT Gateway e Elastic IP** (N3.5)
  - **Objetivo:** gerar evidência em arquivo de que não há `aws_nat_gateway` nem `aws_eip` em `terraform/`.
  - **Ação:** busca por texto em `terraform/`, salva em `docs/evidencias/`. Hoje `terraform-buscas.txt` não inclui esse padrão.
  - **Situação: PENDENTE.**

- [ ] **7. Executar `terraform plan` local** (N4 a N6; confirmações do Lab)
  - **Objetivo:** confirmar que o Lab aceita VPC, subnets, IGW, route tables e Security Groups.
  - **Depende de:** credenciais novas do Lab e de autorização. Executado pela aluna.
  - **Evidência esperada:** captura do plan sem valores sensíveis.
  - **Situação: PENDENTE · DEPENDENTE DO LEARNER LAB.**

- [ ] **8. Executar o `terraform-plan.yml` no GitHub** (N8)
  - **Objetivo:** ver o plan do módulo por Pull Request e por `workflow_dispatch`.
  - **Depende de:** publicação do repositório, os 3 secrets AWS cadastrados e o PR aberto. O workflow existe em `.github/workflows/terraform-plan.yml`, mas nunca foi executado.
  - **Evidência esperada:** link da execução, captura da aba Actions e do comentário no PR.
  - **Situação: PENDENTE · DEPENDENTE DO LEARNER LAB.**

- [ ] **9. Provisionar a rede com `terraform apply`** (N1 a N6)
  - **Depende de:** tarefas 7 e 8, e autorização explícita. Opcional e condicional ao orçamento do Lab.
  - **Evidência esperada:** saída do `apply` e dos outputs `vpc_id`, sem dados sensíveis.
  - **Situação: PENDENTE · DEPENDENTE DE AUTORIZAÇÃO EXPLÍCITA.**

- [ ] **10. Remover com `terraform destroy`** (N1 a N6)
  - **Depende de:** tarefa 9 e autorização explícita. Executado pela aluna.
  - **Situação: PENDENTE · DEPENDENTE DE AUTORIZAÇÃO EXPLÍCITA.**

## Rastreabilidade

| Requisito | Tarefas |
|---|---|
| N1 | 1, 2 |
| N2 | 2 |
| N3 | 2, 3, 6 |
| N4, N5 | 4 |
| N6 | 1 |
| N7, N8 | 5 |
| Confirmações no Lab | 7, 8, 9, 10 |
