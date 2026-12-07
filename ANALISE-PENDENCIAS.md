# Análise Completa — O Que Falta para Conclusão

**Data da análise:** Dezembro 2026 (atualizado em 06/12/2026)\
**Base:** `challenge.md`, `tasks.md`, `evaluation-rubric.md` e estado atual do projeto\
**Auditoria AWS:** 06/12/2026

---

## 📊 Resumo Executivo

| Categoria | Status Atual | Pontos Esperados | Observações |
|-----------|--------------|------------------|-------------|
| **1. Docker Local** | ✅ Completo | **20/20** | Validado e funcionando |
| **2. Terraform** | ⚠️ 95% completo | **32-35/35** | Provisionado mas sem `plan` prévio e sem `destroy` |
| **3. CI/CD** | ✅ Executado | **15/15** | Os quatro workflows com execução de sucesso em 07/12/2026 |
| **4. Documentação** | ✅ Completo | **20/20** | Preenchido com validação real |
| **5. Segurança** | ⚠️ Parcial | **6-8/10** | Incidente SSH aberto: rotação e revogação não comprovadas |
| **TOTAL ESTIMADO** | | **87-94/100** | |

**Conclusão (estimativa, não é nota oficial):** a pontuação estimada fica acima do mínimo de aprovação, mas há pendências importantes.

---

## 🎯 Entregáveis do `challenge.md`

### ✅ Entregável 1: Ambiente Docker Local Funcional (20 pts)

**Status:** ✅ **COMPLETO E VALIDADO**

**O que foi feito:**
- ✅ `docker compose up -d` sobe Moodle em `http://localhost:8080`
- ✅ PostgreSQL 15 funcionando
- ✅ Health check passou (3 verificações: HTTP 200 raiz, HTTP 200 login, string "Moodle" presente)
- ✅ Containers persistem dados em volumes Docker
- ✅ Evidências: `docs/evidencias/` (docker-local.txt, health-check.png, etc.)

**Pontuação esperada:** **20/20**

**Falta:** Nada. Este entregável está 100% completo.

---

### ⚠️ Entregável 2: Infraestrutura Terraform Completa (35 pts)

**Status:** ⚠️ **95% COMPLETO — PROVISIONADO MAS COM LACUNAS**

**O que foi feito:**
- ✅ Estrutura completa: `versions.tf`, `main.tf`, `variables.tf`, `outputs.tf`
- ✅ Módulos `networking`, `compute`, `database` implementados
- ✅ Validação estática: `fmt`, `init -backend=false`, `validate` passando
- ✅ **`terraform apply` EXECUTADO** em dezembro de 2026 — recursos provisionados na AWS (não reverificado em 06/12/2026)
- ⚠️ EC2 `t3.micro` em estado `running` (Amazon Linux 2023), registrado em dezembro de 2026; não localizada na conta autenticada em 06/12/2026
- ⚠️ RDS PostgreSQL funcionando, registrado em dezembro de 2026; não localizado na conta autenticada em 06/12/2026
- ✅ VPC, subnets, security groups criados
- ⚠️ Moodle acessível via DNS público, registrado em dezembro de 2026; não reverificado

**O que falta:**

#### 1. ❌ `terraform plan` não foi executado antes do `apply`
**Impacto:** Quebra de boa prática. A rubrica não exige explicitamente, mas é esperado.

**O que fazer:**
```bash
# Antes de fazer qualquer nova mudança:
cd c:\implement_Moodle\terraform
terraform plan -out=plan.tfplan
# Revisar saída
# Se OK, aplicar:
terraform apply plan.tfplan
```

**Tempo estimado:** 5 minutos (se não houver mudanças)

#### 2. ⚠️ `terraform destroy` não foi executado
**Impacto:** a situação dos recursos **não é verificável**. Em 06/12/2026 eles não foram localizados na conta autenticada, que difere da conta registrada no estado Terraform. Se existirem na conta original, podem estar consumindo créditos. Isso não foi confirmado.

**O que fazer:**
```bash
cd c:\implement_Moodle\terraform
terraform destroy
```

**⚠️ ATENÇÃO:** Isso **apagará permanentemente**:
- Instância EC2
- Banco RDS (sem snapshot final)
- VPC, subnets, security groups
- Dados do Moodle na EC2 (se não houver backup)

**Decisão necessária:** Executar agora ou após capturar mais evidências?

**Tempo estimado:** 10 minutos

#### 3. ⚠️ Logs do `terraform apply` não foram salvos
**Impacto:** Sem evidência textual completa do provisionamento.

**Mitigação possível (se recursos ainda existem):**
```bash
terraform show > docs/evidencias/terraform-show.txt
terraform output > docs/evidencias/terraform-output.txt
```

**Tempo estimado:** 2 minutos

#### 4. ⚠️ `user_data.sh` — funcionalidade confirmada, mas logs não capturados
**Impacto:** Sem evidência dos logs de execução durante boot.

**Mitigação possível (se EC2 ainda existe):**
```bash
# Via SSH na EC2:
sudo cat /var/log/cloud-init-output.log > user_data_log.txt
# Baixar o arquivo para docs/evidencias/
```

**Tempo estimado:** 5 minutos

**Pontuação esperada:** **32-35/35**
- Perde 0-3 pontos por falta de evidências completas, mas a funcionalidade está provada

---

### ⚠️ Entregável 3: Script `user_data.sh` Funcional

**Status:** ✅ **COMPLETO E VALIDADO**

**O que foi feito:**
- ✅ Script criado em `terraform/modules/compute/user_data.sh`
- ✅ Instala Docker 24+ na EC2
- ✅ Instala Docker Compose v2 (`v5.7.2`)
- ✅ Clona repositório
- ✅ Constrói imagem `moodle-prod:local`
- ✅ Sobe container na porta 80
- ⚠️ **Validado funcionando em dezembro de 2026** (container rodando, Moodle acessível); não reverificado em 06/12/2026

**O que falta:**
- ⚠️ Correção do `wwwroot` foi **manual** — script poderia detectar DNS automaticamente

**Melhoria sugerida (opcional):**
Adicionar ao `user_data.sh`:
```bash
# Detectar DNS público da EC2
PUBLIC_DNS=$(ec2-metadata --public-hostname | cut -d' ' -f2)
# Atualizar wwwroot automaticamente
sed -i "s|http://.*|http://$PUBLIC_DNS'|" /var/www/html/config.php
```

**Pontuação:** Incluída na Categoria 2 (Terraform)

---

### ✅ Entregável 4: Documento de Arquitetura Preenchido (20 pts) — **ELIMINATÓRIO**

**Status:** ✅ **COMPLETO**

**O que foi feito:**
- ✅ `docs/architecture-design.md` existe e está preenchido
- ✅ **SEM `<!-- TODO -->`** — todos os blocos preenchidos
- ✅ Diagrama de arquitetura presente (`docs/img/arquitetura-moodle-aws.png`)
- ✅ Descrição de componentes (VPC, EC2, RDS, subnets, SGs)
- ✅ Decisões de design com justificativas
- ✅ Seção de segurança preenchida
- ✅ Seção de escalabilidade preenchida
- ✅ Custo estimado com link da AWS Pricing Calculator
- ✅ **Nova seção:** "Validação da Implantação Real" (após deploy)

**Pontuação esperada:** **20/20**

**Falta:** Nada. Este entregável está 100% completo e é o **critério eliminatório**.

---

### ⚠️ Entregável 5: Workflows de CI/CD Funcionando (15 pts)

**Status (07/12/2026):** ✅ **EXECUTADO**. `terraform-validate` (#3 e #4) e `terraform-plan` (#2) `docker-lint` (#6 e #7) e `health-check` (#2) passaram no fork. Evidência: `docs/evidencias/ci-github-actions-2026-12-07.txt`. O texto abaixo é o plano original, mantido como histórico.

**O que foi feito:**
- ✅ `terraform-validate.yml` implementado
- ✅ `docker-lint.yml` implementado
- ✅ `health-check.yml` implementado
- ✅ `terraform-plan.yml` **implementado** (não é mais stub)

**O que falta:**

#### 1. ❌ Workflows nunca foram executados no GitHub Actions
**Impacto:** Sem histórico verde na aba Actions, perde até 6 pontos.

**O que fazer:**

**A. Configurar secrets no GitHub** (pré-requisito):
1. Acessar repositório no GitHub
2. Settings → Secrets and variables → Actions → New repository secret
3. Adicionar 3 secrets:
   - `AWS_ACCESS_KEY_ID`
   - `AWS_SECRET_ACCESS_KEY`
   - `AWS_SESSION_TOKEN`

**Fonte das credenciais:**
- AWS Academy → Learner Lab → AWS Details → AWS CLI

**⚠️ Atenção:** Credenciais expiram em ~4 horas. Atualizar antes de cada uso.

**Tempo estimado:** 5 minutos

**B. Fazer push ou abrir PR** para disparar workflows automáticos:
```bash
# Criar branch de teste
git checkout -b test-workflows

# Fazer pequena mudança (ex: adicionar comentário em README)
echo "" >> README.md

# Commit e push
git add .
git commit -m "test: trigger CI/CD workflows"
git push origin test-workflows

# Abrir PR no GitHub para disparar workflows
```

**Tempo estimado:** 10 minutos

**C. Executar workflows manuais** (workflow_dispatch):
1. GitHub → Actions → Selecionar workflow (`terraform-plan.yml` ou `health-check.yml`)
2. Run workflow → Preencher inputs (se houver) → Run
3. Aguardar execução

**Tempo estimado:** 5 minutos por workflow

#### 2. ⚠️ `hadolint` pode falhar no `docker-lint.yml`
**Impacto:** Se houver warnings no Dockerfile, o workflow pode falhar.

**Mitigação:**
```bash
# Testar localmente (se hadolint instalado):
docker run --rm -i hadolint/hadolint < docker/Dockerfile

# Se houver erros, corrigir o Dockerfile
```

**Tempo estimado:** 10 minutos (se houver erros)

**Pontuação esperada:** **9-11/15**
- Workflows implementados: +8 pts
- Sem execuções no GitHub: -4 a -6 pts

---

## 🔐 Categoria de Segurança (10 pts)

**Status:** ⚠️ **PARCIAL — INCIDENTE DOCUMENTADO E AUDITADO**

**O que está OK:**
- ✅ Nenhuma credencial literal no código
- ✅ Security group do RDS restrito ao SG da EC2 (não `0.0.0.0/0`)
- ✅ RDS com `publicly_accessible = false`
- ✅ Variável `ssh_allowed_cidr` obrigatória (sem default)
- ✅ Variáveis sensíveis marcadas com `sensitive = true`
- ✅ `.gitignore` adequado
- ✅ Arquivo sensível `ec2-key-pair.png` protegido por `.gitignore`

**O que falta:**

### ⚠️ Chave SSH `vockey` — Incidente aberto

**Descrição:** segundo o registro original do incidente, uma chave privada SSH foi compartilhada anteriormente e deve ser considerada comprometida. `vockey` é apresentada no projeto como o Key Pair do AWS Academy Learner Lab.

**Auditoria de 06/12/2026 (somente leitura):**
- A instância `i-0c15a02ded4d32455` e o RDS `moodle-aws-db` registrados no estado Terraform não foram localizados na conta autenticada (`********8531`, região `us-east-1`).
- O estado Terraform registra a conta `********7041`, diferente da conta autenticada. Não foi possível confirmar se os recursos foram destruídos, encerrados ou permanecem em outra conta.
- O Key Pair `vockey` existe na conta autenticada (criado em 02/12/2026 segundo a AWS).
- Rotação: **não confirmada**. Revogação: **não confirmada**.
- Logs SSH da instância original: **não acessíveis**. Situação da instância original: **não verificável**.

**Classificação:** PARCIALMENTE MITIGADO. A exposição na conta atualmente consultada está reduzida, mas a revogação e a rotação não foram verificadas. **Risco residual: INDETERMINADO.**

**Documentação e evidências:** `docs/SECURITY-INCIDENT.md` e `docs/evidencias/auditoria-*-2026-12-06.txt`.

**Pendências:** gerar e importar uma nova chave, atualizar o Terraform, revogar a chave exposta e revisar os logs da instância original, caso seja localizada. Nada disso foi executado.

**Pontuação:** a estimativa anterior para a categoria (6-8/10) não é reavaliada por esta auditoria. Enquanto rotação e revogação não forem comprovadas, o incidente continua aberto.

---

## 📋 Checklist Geral de Pendências

### Prioridade ALTA (bloqueadoras ou alto impacto)

- [x] **Executar workflows no GitHub Actions** (concluído em 07/12/2026 para `terraform-validate` e `terraform-plan`)
  - [x] Configurar secrets AWS no GitHub
  - [x] Fazer push/PR para disparar workflows
  - [x] Executar `terraform-plan` e `health-check` manualmente
  - **Tempo:** 30 minutos

- [ ] **Incidente SSH `vockey`: rotação e revogação pendentes** (auditoria somente leitura feita em 06/12/2026)
  - [x] Auditar Key Pair, recursos da conta atual e estado Terraform
  - [x] Documentar a divergência entre a conta do estado (`********7041`) e a conta autenticada (`********8531`)
  - [ ] Localizar a instância original (conta ou região não consultada) e revisar logs SSH
  - [x] Gerar nova chave e usá-la na infraestrutura (`moodle-new`, reimplantação de 07/12/2026)
  - **Resultado parcial:** PARCIALMENTE MITIGADO. Risco residual INDETERMINADO.

- [ ] **Situação dos recursos AWS e `terraform destroy`**
  - [x] Recursos do estado não localizados na conta autenticada (06/12/2026)
  - [ ] Confirmar onde os recursos estão ou se foram removidos (exige acesso à conta `********7041`)
  - **Observação:** `terraform destroy` não foi executado por esta auditoria. Não é possível afirmar que a infraestrutura foi destruída.
### Prioridade MÉDIA (melhorias de evidências)

- [ ] **Capturar evidências textuais do apply**
  - [ ] `terraform show > docs/evidencias/terraform-show.txt`
  - [ ] `terraform output > docs/evidencias/terraform-output.txt`
  - **Tempo:** 2 minutos

- [ ] **Capturar logs do user_data.sh**
  - [ ] SSH na EC2
  - [ ] `sudo cat /var/log/cloud-init-output.log > user_data_log.txt`
  - [ ] Baixar para `docs/evidencias/`
  - **Tempo:** 5 minutos

- [x] **Executar health-check.sh no DNS público** (07/12/2026, reimplantação)
  - [x] `bash scripts/health-check.sh http://<EC2_DNS>` (exit 0)
  - [ ] Salvar saída em `docs/evidencias/`
  - **Tempo:** 2 minutos

### Prioridade BAIXA (melhorias opcionais)

- [ ] **Executar `terraform plan` antes de qualquer mudança futura**
  - Boa prática, não é requisito explícito da rubrica
  - **Tempo:** 5 minutos

- [ ] **Melhorar user_data.sh para detectar DNS automaticamente**
  - Evita correção manual do `wwwroot`
  - **Tempo:** 15 minutos

- [ ] **Adicionar captura de tela da calculadora AWS**
  - Complementar evidência do custo estimado
  - **Tempo:** 2 minutos

- [ ] **Testar hadolint localmente**
  - Garantir que `docker-lint.yml` passará
  - **Tempo:** 10 minutos

---

## 🎯 Estratégias de Conclusão

### Estratégia 1: Conclusão Rápida (45 minutos)

**Objetivo:** Atingir 90-94 pontos com mínimo esforço adicional

**Passos:**
1. Configurar secrets no GitHub (5 min)
2. Fazer push/PR para disparar workflows (10 min)
3. Executar terraform-plan e health-check manualmente (10 min)
4. Capturar `terraform show` e `terraform output` (2 min)
5. Executar `terraform destroy` (10 min)
6. Atualizar documentação com evidências (8 min)

**Resultado esperado:** 90-94/100 pontos

**O que fica pendente:**
- Rotação de chave SSH (questão de segurança permanece)

---

### Estratégia 2: Conclusão Completa (1h30min)

**Objetivo:** Atingir 95-100 pontos com todos os requisitos

**Passos:**
1. Capturar evidências textuais adicionais (7 min)
2. Configurar secrets no GitHub (5 min)
3. Fazer push/PR para disparar workflows (10 min)
4. Executar workflows manuais (10 min)
5. **Rotacionar chave SSH** (20 min)
   - Gerar nova chave
   - Importar para AWS
   - Atualizar Terraform
   - Aplicar mudanças
6. Validar Moodle com nova EC2 (5 min)
7. Executar health-check no DNS novo (2 min)
8. Executar `terraform destroy` (10 min)
9. Atualizar toda documentação (20 min)

**Resultado esperado:** 95-100/100 pontos

**O que fica completo:**
- Todos os requisitos atendidos
- Questão de segurança só deve ser considerada resolvida depois que rotação e revogação forem comprovadas
- Evidências completas

---

### Estratégia 3: Submissão Imediata (0 minutos)

**Objetivo:** Submeter no estado atual

**Resultado esperado:** 87-94/100 pontos

**Justificativa:**
- Todos os entregáveis obrigatórios presentes
- `docs/architecture-design.md` completo (critério eliminatório)
- Terraform provisionado e validado
- Docker local funcionando
- Documentação honesta sobre lacunas

**O que fica pendente:**
- Situação dos recursos da primeira implantação, na conta original, não confirmada
- Incidente SSH aberto (rotação e revogação não comprovadas)
- Nenhum `terraform destroy` registrado; situação dos recursos não verificável

**Recomendação:** se o prazo for apertado, esta opção é viável pela estimativa acima. Não é uma aprovação oficial.

---

## 📊 Tabela de Pontuação por Estratégia

| Categoria | Peso | Atual | Estratégia 1 | Estratégia 2 | Estratégia 3 |
|-----------|------|-------|--------------|--------------|--------------|
| Docker Local | 20 | 20 | 20 | 20 | 20 |
| Terraform | 35 | 32-33 | 33-35 | 35 | 32-33 |
| CI/CD | 15 | 9 | 11-13 | 13-15 | 9 |
| Documentação | 20 | 20 | 20 | 20 | 20 |
| Segurança | 10 | 6-8 | 6-8 | 10 | 6-8 |
| **TOTAL** | **100** | **87-91** | **90-96** | **98-100** | **87-91** |
| **Tempo** | | 0 min | 45 min | 90 min | 0 min |

---

## ⚡ Recomendação Final

**Minha recomendação: Estratégia 1 (Conclusão Rápida)**

**Justificativa:**
1. **45 minutos** é um investimento razoável para ganhar 3-5 pontos
2. Workflows executados no GitHub demonstram **profissionalismo**
3. `terraform destroy` é **importante** para não desperdiçar créditos do Learn Lab
4. Questão de segurança pode ser **documentada** (já está) sem necessariamente **resolver** nesta entrega

**Próximos passos imediatos:**

```bash
# 1. Obter credenciais AWS (expiram em 4h)
# AWS Academy → Learner Lab → AWS Details

# 2. Configurar secrets no GitHub
# Settings → Secrets → Add: AWS_ACCESS_KEY_ID, AWS_SECRET_ACCESS_KEY, AWS_SESSION_TOKEN

# 3. Disparar workflows
git checkout -b test-workflows
echo "" >> README.md
git add . && git commit -m "test: trigger CI/CD" && git push origin test-workflows

# 4. Capturar evidências finais
cd terraform
terraform show > ../docs/evidencias/terraform-show.txt
terraform output > ../docs/evidencias/terraform-output.txt

# 5. Destruir recursos
terraform destroy

# 6. Commit final
git add .
git commit -m "docs: add final evidences and destroy infrastructure"
git push
```

**Resultado:** 90-96 pontos em 45 minutos.

---

## 🚨 Avisos Importantes

### Sobre o AWS Learn Lab
- ⏰ **Credenciais expiram em ~4 horas** — renovar antes de workflows/destroy
- 💰 **Recursos consomem créditos** — executar destroy após validação
- 🔒 **Sem IAM permissions** — não tentar criar roles/users

### Sobre Git/GitHub
- ⚠️ **Não commitar secrets** — usar apenas GitHub Secrets
- ⚠️ **Não commitar .tfstate** — já está no .gitignore
- ⚠️ **Não commitar chaves privadas** — já está no .gitignore

### Sobre a Entrega
- 📄 **`architecture-design.md` é eliminatório** — já está completo ✅
- 🎯 **60 pontos = aprovação mínima** — a estimativa atual é de 87+
- 🏆 **80+ pontos = avançado** — a estimativa atual está nessa faixa

---

## 📈 Conclusão

**Status atual (estimativa, não é nota oficial):** 87-91/100

**Principais conquistas:**
- ✅ Todos os entregáveis obrigatórios presentes
- ⚠️ Terraform provisionado e Moodle funcionando na AWS (registrado em dezembro de 2026; não reverificado)
- ✅ Documentação completa e honesta
- ✅ Docker local validado

**Principais pendências:**
- ✅ `terraform-validate` e `terraform-plan` executados com sucesso em 07/12/2026
- ⚠ Incidente SSH aberto: rotação e revogação não comprovadas, risco residual indeterminado (perde 2 pontos, estimativa anterior)
- ⚠️ Situação dos recursos AWS não verificável: não foram localizados na conta autenticada em 06/12/2026 e o estado Terraform aponta para outra conta

**Recomendação:** Investir 45 minutos na **Estratégia 1** para atingir 90-96 pontos e resolver as pendências operacionais (workflows e destroy).

**Se o prazo for crítico:** submeter no estado atual (87-91 pontos estimados) é uma opção viável.

---

**Boa sorte na conclusão! 🚀**
