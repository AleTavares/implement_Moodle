# Evidências da Entrega — Moodle Docker AWS Challenge

Este documento consolida as evidências da infraestrutura provisionada e do Moodle em execução na AWS. Cada seção indica o comando ou tela utilizada para a captura, e o status real no momento da geração deste documento.

---

## 1. Infraestrutura AWS (Terraform)

| # | Evidência | Status | Como capturar |
|---|---|---|---|
| 1 | `terraform apply` concluído — 14 recursos, 0 alterados, 0 destruídos | ✅ Confirmado em execução | Print do terminal com `Apply complete! Resources: 14 added, 0 changed, 0 destroyed.` |
| 2 | VPC `moodle-challenge-vpc` (10.0.0.0/16) | ✅ Criada | Console AWS → VPC → Your VPCs |
| 3 | Subnets: 1 pública (10.0.1.0/24, us-east-1a) + 2 privadas (10.0.2.0/24 e 10.0.3.0/24) | ✅ Criadas | Console AWS → VPC → Subnets |
| 4 | Internet Gateway + Route Table pública | ✅ Criados | Console AWS → VPC → Internet Gateways / Route Tables |
| 5 | Security Group EC2 (portas 80 e 22) | ✅ Criado | Console AWS → EC2 → Security Groups |
| 6 | Security Group RDS (5432 restrito ao SG da EC2) | ✅ Criado | Console AWS → EC2 → Security Groups |
| 7 | Instância EC2 `t3.medium` (Amazon Linux 2023) | ✅ Rodando | Console AWS → EC2 → Instances |
| 8 | RDS PostgreSQL 15 `db.t3.micro` privado | ✅ Rodando | Console AWS → RDS → Databases |
| 9 | DB Subnet Group com 2 AZs | ✅ Criado | Console AWS → RDS → Subnet Groups |
| 10 | LabInstanceProfile atribuído à EC2 | ✅ Configurado | Console AWS → EC2 → Instance → Security tab |

**Comando de verificação:**
```bash
terraform state list   # deve listar 14 recursos
terraform output      # deve exibir ec2_public_dns, rds_endpoint, vpc_id
```

### Outputs confirmados

| Output | Valor |
|---|---|
| `ec2_public_dns` | `ec2-44-211-57-122.compute-1.amazonaws.com` |
| `moodle_url` | `http://ec2-44-211-57-122.compute-1.amazonaws.com` |

---

## 2. Docker na EC2

| # | Evidência | Status | Como capturar |
|---|---|---|---|
| 1 | Container `docker-moodle-1` ativo (Up) | ✅ Confirmado via SSH | `ssh ... docker ps` — print do terminal |
| 2 | Porta `80:80` publicada | ✅ Confirmado | `docker ps` — coluna PORTS |
| 3 | Imagem `docker-moodle` construída na EC2 | ✅ Confirmado | `docker images` via SSH |
| 4 | Logs do Apache respondendo | ✅ Confirmado via SSH | `docker logs docker-moodle-1 --tail 20` |

**Comando de verificação (via SSH):**
```bash
ssh -i ~/.ssh/moodle_key ec2-user@ec2-44-211-57-122.compute-1.amazonaws.com
docker ps
docker compose -f /opt/moodle/docker/docker-compose.aws.yml ps
```

---

## 3. Moodle

| # | Evidência | Status | Como capturar |
|---|---|---|---|
| 1 | URL pública responde HTTP 200 | ✅ Confirmado (`curl -I`) | `curl -I http://ec2-44-211-57-122.compute-1.amazonaws.com` |
| 2 | Página inicial do Moodle carrega | ✅ Confirmado | Navegador → URL pública — print da tela |
| 3 | Painel administrativo acessível | ✅ Confirmado | Navegador → URL + login admin — print da tela |
| 4 | Moodle instalado via CLI (config.php criado) | ✅ Confirmado | Logs do entrypoint: `docker logs docker-moodle-1` — buscar "Instalacao concluida" |
| 5 | Conexão Moodle ↔ RDS funcionando | ✅ Confirmado (indireto: site responde) | `docker exec docker-moodle-1 pg_isready -h <rds_endpoint>` |

**Health check automatizado:**
```bash
./scripts/health-check.sh http://ec2-44-211-57-122.compute-1.amazonaws.com
```

---

## 4. Automação e Qualidade

| # | Evidência | Status | Como capturar |
|---|---|---|---|
| 1 | `terraform fmt -check -recursive` | ✅ Exit 0 | Print do terminal |
| 2 | `terraform validate` | ✅ `Success!` | Print do terminal |
| 3 | `terraform plan` → 14 to add, 0 change, 0 destroy | ✅ Executado | Print do terminal |
| 4 | Testes pytest (66/66) | ✅ Confirmado | `python -m pytest tests/ -v` — print |
| 5 | Workflow `terraform-validate.yml` no GitHub Actions | ⚠️ **Pendente verificar** | Aba Actions do repositório |
| 6 | Workflow `docker-lint.yml` no GitHub Actions | ⚠️ **Pendente verificar** | Aba Actions do repositório |
| 7 | Workflow `terraform-plan.yml` (workflow_dispatch) | ⚠️ **Pendente executar** | Requer secrets AWS configurados |
| 8 | Workflow `health-check.yml` (workflow_dispatch) | ⚠️ **Pendente executar** | Requer URL do Moodle como input |

**Nota:** os workflows 5 e 6 disparam automaticamente em push que altere `terraform/**` ou `docker/**`. O push do commit de infraestrutura deve tê-los acionado — verificar o histórico na aba Actions. Os workflows 7 e 8 exigem execução manual e secrets ativos.

---

## 5. Segurança — verificações aplicadas

| # | Verificação | Status |
|---|---|---|
| 1 | Nenhuma credencial em arquivos commitados | ✅ Scan de AKIA/ASIA e senhas — negativo |
| 2 | `terraform.tfvars` fora do Git | ✅ Protegido pelo `.gitignore` (`*.tfvars`) |
| 3 | `terraform.tfstate` fora do Git | ✅ Protegido |
| 4 | `terraform/tfplan` fora do Git | ✅ Protegido (regra adicionada neste commit) |
| 5 | `.env` com dados reais fora do Git | ✅ Protegido |
| 6 | SSH restrito a `/32` (IP único) | ✅ Confirmado no SG (`187.0.235.86/32`) |
| 7 | RDS `publicly_accessible = false` | ✅ Confirmado no plano e no recurso |
| 8 | Porta 5432 apenas do SG da EC2 | ✅ Confirmado |
| 9 | IMDSv2 obrigatório na EC2 | ✅ Confirmado (`http_tokens = "required"`) |
| 10 | Senhas via Base64 no user_data, `.env` com chmod 600 | ✅ Confirmado |

---

## 6. Prints pendentes (captura manual)

Os itens abaixo não podem ser capturados por este documento — requerem navegador ou console AWS:

| # | Print necessário | Tela/comando |
|---|---|---|
| P1 | Terminal: `terraform apply` com "14 added" | WSL, durante o apply |
| P2 | Console AWS: lista de recursos da VPC | VPC → Your VPCs |
| P3 | Console AWS: instância EC2 rodando | EC2 → Instances |
| P4 | Console AWS: banco RDS disponível | RDS → Databases |
| P5 | Navegador: página inicial do Moodle na URL pública | `http://ec2-44-211-57-122.compute-1.amazonaws.com` |
| P6 | Navegador: painel administrativo logado | URL + /login |
| P7 | Terminal SSH: `docker ps` mostrando o container | `ssh ... docker ps` |
| P8 | Terminal: health-check com `[✓]` | `./scripts/health-check.sh http://ec2-44-211-57-122...` |
| P9 | Aba Actions: workflows de CI aprovados | GitHub → repo → Actions |
| P10 | Terminal: `terraform output` com os endpoints | WSL, no diretório terraform/ |

**Onde salvar:** os prints ficam em `evidencias/prints/`, na raiz do repositório, com os nomes `C1-...`, `C2-...` etc. definidos em `evidencias/CAPTURAS-PENDENTES.md`.

---

## 7. RDS — detalhes da conexão

O Moodle conecta ao RDS por dentro da VPC, usando o endpoint injetado no `.env` pelo `user_data.sh`:

- **Engine:** PostgreSQL 15
- **Classe:** db.t3.micro
- **Armazenamento:** 20 GB gp2
- **Acesso:** apenas via SG da EC2 (porta 5432)
- **SSL:** desabilitado via parameter group (`rds.force_ssl = 0`) — tráfego confinado à VPC

**Verificação de conectividade (a partir da EC2):**
```bash
docker exec docker-moodle-1 pg_isready -h $(terraform output -raw rds_endpoint) -p 5432
```

---

## Nota sobre validade

As credenciais do AWS Learner Lab expiram em ~4 horas. As evidências desta seção foram geradas durante uma sessão ativa. Ao final da demonstração, executar `terraform destroy` para liberar os recursos e evitar consumo do orçamento do Lab.
