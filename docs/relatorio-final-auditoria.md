# Relatório Final de Auditoria
**Projeto:** Moodle Docker AWS Challenge
**Aluno:** Daniel Tavares
**Repositório:** https://github.com/danleltavarez/implement_Moodle
**Data:** 04/12/2026
**Auditor:** Revisão técnica automatizada com verificação de evidências reais

---

## 1. Resumo Executivo

O projeto está em estado funcional e substancialmente completo. A infraestrutura AWS foi provisionada via Terraform (14 recursos, confirmados no tfstate e na AWS API), o Moodle 4.1.22+ está operacional tanto localmente (localhost:8080, HTTP 200) quanto na EC2 (ec2-44-203-244-81.compute-1.amazonaws.com, HTTP 200), conectado ao RDS PostgreSQL 15 (pg_isready: accepting connections). Os 66 testes pytest passam, o Terraform valida sem erros, e nenhuma credencial real foi detectada no repositório Git.

**Nota estimada: 91–98/100** (dependendo da execução dos workflows no GitHub Actions).

---

## 2. Infraestrutura AWS

| Recurso | Estado | Verificação |
|---|---|---|
| Conta AWS | 699208406866 | `aws sts get-caller-identity` |
| Região | us-east-1 | `aws configure list` |
| EC2 `i-00c02a315fdea5de2` | **running** | `aws ec2 describe-instances` |
| DNS EC2 | ec2-44-203-244-81.compute-1.amazonaws.com | Confirmado |
| RDS `moodle-challenge-db` | **available** | `aws rds describe-db-instances` |
| RDS Engine | PostgreSQL 15.17 | Confirmado |
| VPC `vpc-04f1919e69c65b8cc` | available | CIDR 10.0.0.0/16 |
| Subnets | 3 (1 pública, 2 privadas) | 2 AZs distintas |
| SG EC2 | Configurado | 80→public, 22→187.0.235.86/32 |
| SG RDS | Configurado | 5432→somente SG EC2 |
| SSM Agent | Online | Acesso remoto sem SSH |

---

## 3. Docker Local

| Verificação | Resultado |
|---|---|
| `docker compose config --quiet` | exit 0 — sem erros |
| `docker-db-1` | Up 28h, healthy, postgres:15 |
| `docker-moodle-1` | Up 28h, 8080:80 |
| HTTP localhost:8080 | 200 OK — "Página inicial \| MoodleLab" |
| HTTP localhost:8080/login/index.php | 200 OK |
| Volumes | docker_db_data, docker_moodle_data, docker_moodle_www |

---

## 4. Moodle na EC2 (via SSM)

| Verificação | Resultado |
|---|---|
| Container | docker-moodle-1, Up ~1h, 80:80 |
| Moodle version | 4.1.22+ (Build: 20251212) |
| PHP | 8.1.34 |
| wwwroot | http://ec2-44-203-244-81.compute-1.amazonaws.com ✅ |
| dbhost | moodle-challenge-db.co19khhgwqgm...rds.amazonaws.com |
| pg_isready | accepting connections ✅ |
| config.php | No syntax errors ✅ |
| HTTP raiz | 200 OK ✅ |
| HTTP login | 200 OK ✅ |

---

## 5. Terraform

| Verificação | Resultado |
|---|---|
| `terraform fmt -check -recursive` | exit 0 |
| `terraform validate` | Success! The configuration is valid. |
| Módulos | 3 completos (networking, compute, database) |
| Arquivos por módulo | main.tf + variables.tf + outputs.tf ✅ |
| Outputs raiz | ec2_public_dns, rds_endpoint, vpc_id, moodle_url, ssh_command |
| LabInstanceProfile | via data source (sem aws_iam_role) ✅ |
| IMDSv2 | http_tokens=required ✅ |
| Senhas sensitive | db_password, moodle_admin_password ✅ |
| tfstate protegido | .gitignore cobre terraform.tfstate ✅ |

---

## 6. CI/CD (GitHub Actions)

| Workflow | Código | Gatilho | Execução confirmada |
|---|---|---|---|
| terraform-validate.yml | ✅ Completo | push/PR main (terraform/**) | ⚠️ Verificar aba Actions |
| docker-lint.yml | ✅ Completo | push/PR main (docker/**) | ⚠️ Verificar aba Actions |
| terraform-plan.yml | ✅ Completo | workflow_dispatch | ⚠️ Executar manualmente |
| health-check.yml | ✅ Completo | workflow_dispatch (input: moodle_url) | ⚠️ Executar manualmente |

---

## 7. Arquitetura

| Critério | Resultado |
|---|---|
| `docs/architecture-design.md` | Presente, 12.455 bytes |
| TODOs pendentes | Nenhum |
| Seções obrigatórias | 7/7 presentes |
| Diagrama Mermaid | VPC, subnets, EC2, RDS, SGs, IGW, LabRole, fluxo |
| Decisões de Design | 9 decisões com justificativas técnicas |
| Custo estimado | Tabela com valores USD; link genérico calculator.aws |
| **Pendência** | Link de estimativa personalizada não gerado |

---

## 8. Segurança

| Critério | Resultado |
|---|---|
| Credenciais no Git | NENHUMA — scan negativo |
| .gitignore | Cobre .env, *.tfvars, tfstate, tfplan, .pem, .key, id_rsa, backup_* |
| SG RDS 5432 | Somente SG EC2 (sem 0.0.0.0/0) |
| ssh_allowed_cidr | Sem default; validação cidrhost() |
| RDS publicly_accessible | false |

---

## 9. Testes

| Teste | Resultado | Data |
|---|---|---|
| pytest (66 testes) | 66/66 PASSED | 04/12/2026 |
| terraform fmt -check | exit 0 | 04/12/2026 |
| terraform validate | Success | 04/12/2026 |
| docker compose config | exit 0 | 04/12/2026 |
| HTTP localhost:8080 | 200 OK | 04/12/2026 |
| HTTP EC2 | 200 OK | 04/12/2026 |
| pg_isready EC2→RDS | accepting connections | 04/12/2026 |

---

## 10. Arquivos criados nesta auditoria

| Arquivo | Descrição |
|---|---|
| `docs/avaliacao-pela-rubrica.md` | Pontuação detalhada por critério |
| `docs/checklist-entrega.md` | Checklist completo para entrega |
| `docs/relatorio-final-auditoria.md` | Este documento |
| `evidencias/README.md` | Índice das evidências |
| `evidencias/CAPTURAS-PENDENTES.md` | Lista de prints manuais com instruções |
| `evidencias/01-docker/resultados.md` | Evidências Docker local |
| `evidencias/02-terraform/resultados.md` | Evidências Terraform |
| `evidencias/03-cicd/resultados.md` | Evidências CI/CD |
| `evidencias/04-arquitetura/resultados.md` | Evidências arquitetura |
| `evidencias/05-seguranca/resultados.md` | Evidências segurança |
| `evidencias/06-aws/resultados.md` | Evidências AWS |
| `evidencias/07-moodle/resultados.md` | Evidências Moodle |

---

## 11. Problemas encontrados e resoluções

| Problema | Impacto | Resolução |
|---|---|---|
| DNS da EC2 muda a cada reinício do Lab | Moodle retorna 303 | wwwroot atualizado via SSM (sed no config.php) |
| Conta AWS rotacionou entre sessões | Acesso perdido temporariamente | Credenciais reconfiguradas; conta original recuperada |
| SSH bloqueado (IP de saída mudou) | Sem acesso direto ao container | Acesso via SSM Session Manager (sem dependência de SSH) |
| `terraform validate` timeout via WSL shell | Não bloqueante | Resolvido com `terraform -chdir=...` |
| `terraform/tfplan` não estava no .gitignore | Risco de senha no Git | Regra adicionada ao .gitignore |

---

## 12. Capturas de tela ainda necessárias

Ver `evidencias/CAPTURAS-PENDENTES.md` para instruções completas.
Resumo dos prints críticos:
- C1/C2: Moodle local no navegador
- C3: EC2 running no console AWS
- C4: RDS available no console AWS
- C5/C6/C7: Moodle na EC2, login e admin
- C8/C9: Workflows terraform-validate e docker-lint no GitHub Actions
- C10: terraform-plan via workflow_dispatch
- C11: health-check via workflow_dispatch
- C12/C13: terraform apply e terraform output

---

## 13. O que falta para 100 pontos

| Ação | Pontos em jogo | Prioridade |
|---|---|---|
| Executar terraform-plan.yml no GitHub Actions (C10) | +2 | Alta |
| Executar health-check.yml no GitHub Actions (C11) | +1 | Alta |
| Verificar/confirmar execuções automáticas de CI/CD (C8, C9) | +4 | Alta |
| Gerar link real da AWS Pricing Calculator e atualizar architecture-design.md | +1 | Média |
| Executar `docker compose restart` para comprovar persistência | +1 | Baixa |

**Total em jogo: 9 pts — nota atual mínima: 91/100**
