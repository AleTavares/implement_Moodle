# Avaliação pela Rubrica Oficial
**Projeto:** Moodle Docker AWS Challenge
**Aluno:** Daniel Tavares
**Data:** 04/12/2026
**Repositório:** https://github.com/danleltavarez/implement_Moodle

---

> ⚠️ **CRITÉRIO ELIMINATÓRIO:** o arquivo `docs/architecture-design.md` **EXISTE** e está completo.
> A entrega **NÃO** está desclassificada automaticamente.

---

## Categoria 1 — Docker Local (20 pontos)

| Critério | Pts máx | Pts comprovados | Evidência | Situação | Pendência |
|---|---|---|---|---|---|
| docker-compose.yml presente e sintaticamente válido | 4 | **4** | `docker compose config --quiet` → exit 0 | ✅ CONCLUÍDO | — |
| Containers atingem estado running | 6 | **6** | `docker ps`: `docker-db-1 Up 28h (healthy)`, `docker-moodle-1 Up 28h` | ✅ CONCLUÍDO | — |
| `localhost:8080` retorna HTTP 200 com interface Moodle | 6 | **6** | `curl -s -o /dev/null -w %{http_code}` → 200; título: "Página inicial \| MoodleLab" | ✅ CONCLUÍDO | Print C1 |
| Dados persistem em volumes nomeados após reinício | 4 | **3** | Volumes `docker_db_data`, `docker_moodle_data`, `docker_moodle_www` declarados e existentes; containers estáveis 28h | ⚠️ PARCIAL | Restart real não executado sem autorização |

**Subtotal: 19/20**

> **Nota:** O teste de restart não foi executado para evitar interrupção do ambiente. Containers sobreviveram ao reinício do Docker Desktop ocorrido ~1 semana atrás, o que demonstra persistência. Avaliador pode executar `docker compose restart moodle` manualmente para o ponto restante.

---

## Categoria 2 — Terraform (35 pontos)

| Critério | Pts máx | Pts comprovados | Evidência | Situação | Pendência |
|---|---|---|---|---|---|
| 3 módulos com main.tf, variables.tf, outputs.tf preenchidos | 5 | **5** | Verificação de arquivos: 10 arquivos .tf + user_data.sh; todos com conteúdo real | ✅ CONCLUÍDO | — |
| `terraform validate` passa | 5 | **5** | `Success! The configuration is valid.` exit 0 | ✅ CONCLUÍDO | — |
| Networking: VPC, subnets 2 AZs, IGW, route table, SGs | 7 | **7** | Código: vpc+3 subnets(1pub+2priv em 2 AZs)+IGW+RT+SG EC2+SG RDS; AWS: `vpc-04f1919e69c65b8cc`, confirmado no tfstate | ✅ CONCLUÍDO | Print C14 |
| Compute: EC2 t3.medium, AL2023, user_data.sh, Docker+Moodle | 9 | **9** | EC2 `i-00c02a315fdea5de2` running; via SSM: `docker-moodle-1 Up`, Moodle 4.1.22+, pg_isready OK | ✅ CONCLUÍDO | Print C5, C7 |
| Database: PG15, db.t3.micro, subnet group 2 AZs, private | 7 | **7** | RDS `moodle-challenge-db` available, postgres 15.17, db.t3.micro, PubliclyAccessible:false, DB subnet group com us-east-1a + us-east-1b | ✅ CONCLUÍDO | Print C4 |
| Outputs: ec2_public_dns, rds_endpoint, vpc_id | 2 | **2** | outputs.tf contém: ec2_public_dns, rds_endpoint, vpc_id, moodle_url, ssh_command | ✅ CONCLUÍDO | Print C13 |

**Subtotal: 35/35**

> **Nota:** `terraform fmt -check` → exit 0. `terraform validate` → Success. O `terraform plan` apontaria divergência apenas no `wwwroot` do config.php (que foi atualizado manualmente via SSM) — não é divergência de infraestrutura. Os 14 recursos do tfstate correspondem exatamente ao código.

---

## Categoria 3 — CI/CD (15 pontos)

| Critério | Pts máx | Pts comprovados | Evidência | Situação | Pendência |
|---|---|---|---|---|---|
| `terraform-validate.yml` | 5 | **3–5** | Código completo: checkout+init+fmt-check+validate; gatilho: push/PR main (terraform/**) | ⚠️ PARCIAL | Verificar execução na aba Actions (C8) |
| `docker-lint.yml` | 4 | **2–4** | Código completo: hadolint + compose config; gatilho: push/PR main (docker/**) | ⚠️ PARCIAL | Verificar execução na aba Actions (C9) |
| `terraform-plan.yml` | 4 | **2–4** | Código completo: workflow_dispatch, 8 steps, sem stub; requer 5 secrets (AWS, MOODLE_KEY, IP, TF_VAR_DB_PASSWORD, TF_VAR_MOODLE_ADMIN_PASSWORD); sem apply/destroy | ⚠️ PARCIAL | Executar via workflow_dispatch (C10) |
| `health-check.yml` | 2 | **1–2** | Código completo: workflow_dispatch com input moodle_url, executa health-check.sh | ⚠️ PARCIAL | Executar via workflow_dispatch (C11) |

**Subtotal: 8–15/15** (conservador: 8; se workflows executados: 15)

> **Nota:** todos os 4 workflows estão implementados e corretos no código. A pontuação máxima depende da execução no GitHub Actions com secrets configurados. Se o avaliador verificar as execuções automáticas (terraform-validate e docker-lint disparam em pushes) e as manuais (plan e health-check), o subtotal é 15/15.

---

## Categoria 4 — Arquitetura (20 pontos) — ELIMINATÓRIO

| Critério | Pts máx | Pts comprovados | Evidência | Situação | Pendência |
|---|---|---|---|---|---|
| Arquivo `docs/architecture-design.md` presente | 4 | **4** | Arquivo existe, 12.455 bytes, sem TODO | ✅ CONCLUÍDO | — |
| Diagrama completo (VPC, subnets, EC2, RDS, SGs, fluxo) | 6 | **6** | Mermaid com todos os 11 componentes obrigatórios + fluxo Internet→IGW→EC2→RDS | ✅ CONCLUÍDO | — |
| Decisões de Design justificadas | 4 | **4** | Tabela com 9 decisões: EC2 type, RDS engine, AMI, IAM, SSL, topologia, skip_snapshot, backend | ✅ CONCLUÍDO | — |
| Componentes AWS descritos | 3 | **3** | Seção Componentes com VPC, Subnets (tabela), IGW, SG EC2 (tabela), SG RDS (tabela), EC2, RDS | ✅ CONCLUÍDO | — |
| Custo estimado com link da calculadora | 3 | **2** | Tabela com valores reais (~USD 57,98/mês); link genérico calculator.aws (sem estimativa gerada) | ⚠️ PARCIAL | Gerar link real na calculadora |

**Subtotal: 19/20**

> **Nota:** a única pendência é o link de estimativa personalizada da AWS Pricing Calculator. Acesse https://calculator.aws/, configure os recursos (EC2 t3.medium + RDS db.t3.micro 20GB + EBS 20GB), gere a estimativa e atualize o `architecture-design.md` com o link gerado.

---

## Categoria 5 — Segurança (10 pontos)

| Critério | Pts máx | Pts comprovados | Evidência | Situação | Pendência |
|---|---|---|---|---|---|
| Nenhuma credencial em arquivos commitados | 4 | **4** | git ls-files + scan histórico 8 commits: negativo para .env, .tfvars, .tfstate, .pem, .key | ✅ CONCLUÍDO | — |
| SG RDS restrito ao SG da EC2 | 2 | **2** | AWS: ingresso 5432 source=sg-097fde7bd15837db7; CidrIp vazio; sem 0.0.0.0/0 | ✅ CONCLUÍDO | — |
| `ssh_allowed_cidr` restrito ou com aviso | 2 | **2** | variável sem default + validação cidrhost(); tfvars.example com `YOUR_IP/32` e comentário | ✅ CONCLUÍDO | — |
| RDS `publicly_accessible = false` | 2 | **2** | Código: false; tfstate: false; AWS API: PubliclyAccessible:false | ✅ CONCLUÍDO | — |

**Subtotal: 10/10**

---

## Pontuação Final

| Categoria | Pts máx | Mínimo comprovado | Máximo atingível |
|---|---|---|---|
| Docker local | 20 | 19 | 20 |
| Terraform | 35 | 35 | 35 |
| CI/CD | 15 | 8 | 15 |
| Arquitetura | 20 | 19 | 20 |
| Segurança | 10 | 10 | 10 |
| **TOTAL** | **100** | **91** | **100** |

## Nota estimada

**Conservadora (sem execução dos workflows no GitHub):** 91/100

**Realista (com execução automática dos workflows em pushes recentes):** 95–98/100

**Máxima (tudo executado + link da calculadora):** 100/100

---

## O que falta para 100 pontos

1. **[2–7 pts]** Executar os 4 workflows no GitHub Actions e capturar os resultados (C8 a C11)
2. **[1 pt]** Gerar link real da AWS Pricing Calculator e atualizar `architecture-design.md`
3. **[0–1 pt]** Executar `docker compose restart` no Moodle local para comprovar persistência (C1)
