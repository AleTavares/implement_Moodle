# Evidências — Infraestrutura Terraform AWS (Categoria 2 — 35 pts)

**Aluno:** Matheus Mantovani | **RA:** 1120245  
**Data:** 2026-12-03 (deploy inicial) e 2026-12-08 (redeploy da EC2, seção 9)  
**Conta AWS:** 058264510094 (AWS Academy Learner Lab)  
**Região:** us-east-1

---

## Capturas de Tela

### Diagrama de arquitetura com recursos reais provisionados
![Arquitetura AWS Deploy](img/evidencias/11-arquitetura-aws-deploy.png)

### terraform plan — lista de recursos
![Terraform Plan Output](img/evidencias/10-terraform-plan-output.png)

### Moodle rodando na EC2 — tela de login
![Moodle AWS — Login](img/evidencias/03-moodle-aws-login.png)

### Moodle rodando na EC2 — dashboard do admin
![Moodle AWS — Dashboard](img/evidencias/04-moodle-aws-dashboard.png)

---

## 1. terraform validate

```bash
cd terraform
terraform validate
# Success! The configuration is valid.
```

---

## 2. terraform plan

```bash
terraform plan
# Plan: 13 to add, 0 to change, 0 to destroy.
```

Recursos planejados:
- `module.networking.aws_vpc.main`
- `module.networking.aws_subnet.public` (10.0.1.0/24 — us-east-1a)
- `module.networking.aws_subnet.private_az1` (10.0.2.0/24 — us-east-1a)
- `module.networking.aws_subnet.private_az2` (10.0.3.0/24 — us-east-1b)
- `module.networking.aws_internet_gateway.main`
- `module.networking.aws_route_table.public`
- `module.networking.aws_route_table_association.public`
- `module.networking.aws_security_group.ec2`
- `module.networking.aws_security_group.rds`
- `module.database.aws_db_subnet_group.main`
- `module.database.aws_db_instance.main`
- `module.compute.aws_key_pair.moodle`
- `module.compute.aws_instance.moodle`

---

## 3. terraform apply — recursos provisionados

```
Apply complete! Resources: 13 added, 0 changed, 0 destroyed.

Outputs:
instance_public_dns = "ec2-3-84-80-155.compute-1.amazonaws.com"
rds_endpoint        = "moodle-db.cy54cgak0u3q.us-east-1.rds.amazonaws.com"
vpc_id              = "vpc-034eeefe2b6ca6a9d"
```

---

## 4. EC2 — instância provisionada

| Atributo | Valor |
|---|---|
| Instance ID | `i-09294c43cedbfdc85` |
| Tipo | `t3.medium` |
| AMI | Amazon Linux 2023 (`ami-028af12774b1813cb`) |
| Estado | `running` |
| Availability Zone | `us-east-1a` |
| IP Público | `3.84.80.155` |
| DNS Público | `ec2-3-84-80-155.compute-1.amazonaws.com` |
| IAM Profile | `LabInstanceProfile` (via data source) |

---

## 5. RDS — banco de dados provisionado

| Atributo | Valor |
|---|---|
| Identifier | `moodle-db` |
| Engine | PostgreSQL `15.17` |
| Classe | `db.t3.micro` |
| Armazenamento | 20 GB gp2 |
| Estado | `available` |
| Availability Zone | `us-east-1a` |
| Publicly Accessible | **`false`** |
| Endpoint | `moodle-db.cy54cgak0u3q.us-east-1.rds.amazonaws.com` |

---

## 6. VPC e Networking

| Recurso | Valor |
|---|---|
| VPC ID | `vpc-034eeefe2b6ca6a9d` |
| CIDR | `10.0.0.0/16` |
| Subnet pública | `10.0.1.0/24` (us-east-1a) |
| Subnet privada A | `10.0.2.0/24` (us-east-1a) |
| Subnet privada B | `10.0.3.0/24` (us-east-1b) |
| Internet Gateway | `igw-001a3928e4014986c` |

---

## 7. Security Groups

**SG-EC2** (`sg-07def33a521d9a066`):
| Direção | Protocolo | Porta | Origem |
|---|---|---|---|
| Ingresso | TCP | 80 | `0.0.0.0/0` |
| Ingresso | TCP | 22 | `186.195.234.90/32` (IP do administrador) |
| Egresso | Todos | Todos | `0.0.0.0/0` |

**SG-RDS** (`sg-0fa00bff79a7a5fc2`):
| Direção | Protocolo | Porta | Origem |
|---|---|---|---|
| Ingresso | TCP | 5432 | `sg-07def33a521d9a066` (SG-EC2 apenas) |
| Egresso | Todos | Todos | `0.0.0.0/0` |

---

## 8. Moodle acessível na EC2

```bash
curl -s -o /dev/null -w "HTTP %{http_code}" http://ec2-3-84-80-155.compute-1.amazonaws.com
# HTTP 200

bash scripts/health-check.sh http://ec2-3-84-80-155.compute-1.amazonaws.com
# ✅ Moodle respondendo na EC2
```

| URL | Resposta |
|---|---|
| `http://ec2-3-84-80-155.compute-1.amazonaws.com` | **HTTP 200** |
| `http://ec2-3-84-80-155.compute-1.amazonaws.com/login/index.php` | **HTTP 200** |

---

## 9. Redeploy da EC2 — 2026-12-08

O `user_data.sh` foi atualizado e a EC2 foi recriada com `terraform apply`. VPC, subnets, security groups e RDS foram mantidos.

```
Apply complete! Resources: 1 added, 0 changed, 1 destroyed.

Outputs:
ec2_public_dns      = "ec2-34-207-98-85.compute-1.amazonaws.com"
rds_endpoint        = "moodle-db.cy54cgak0u3q.us-east-1.rds.amazonaws.com"
vpc_id              = "vpc-034eeefe2b6ca6a9d"
```

**Mudanças no `user_data.sh`:**

| Mudança | Motivo |
|---|---|
| `bitnami/moodle:latest` → `bitnamilegacy/moodle:4.5.4` | A Bitnami removeu as tags do repositório `bitnami/moodle` no Docker Hub; a imagem antiga não pode mais ser baixada |
| Docker Compose fixado em `v2.29.7` | Evita que o boot dependa da release mais recente do GitHub |
| `PGSSLMODE=require`, `PGSSLCERT` e `PGSSLKEY` no `.env` | O RDS PostgreSQL 15 exige SSL (`no pg_hba.conf entry ... no encryption`); os caminhos de certificado evitam o erro `Permission denied` em `/root/.postgresql` |

**Problemas encontrados e correção:**
1. O container reiniciava em loop porque o banco ainda tinha a instalação do Moodle 4.1 do deploy anterior e a imagem 4.5 tentava instalar do zero. Correção: o schema `public` do banco `moodle` foi recriado vazio.
2. Depois disso, o Moodle respondia HTTP 500 por falta de SSL na conexão com o RDS. Correção: variáveis `PGSSL*` acima.

| Atributo | Valor |
|---|---|
| Instance ID | `i-0bde70d40a74adec0` |
| Imagem Moodle | `bitnamilegacy/moodle:4.5.4` |
| DNS Público | `ec2-34-207-98-85.compute-1.amazonaws.com` |

```bash
./scripts/health-check.sh http://ec2-34-207-98-85.compute-1.amazonaws.com
# [✓] Moodle está respondendo em http://ec2-34-207-98-85.compute-1.amazonaws.com
```

### Moodle na EC2 — tela de login (redeploy)
![Moodle AWS — Login (redeploy)](img/evidencias/13-moodle-aws-login.png)

### Moodle na EC2 — dashboard do admin (redeploy)
![Moodle AWS — Dashboard (redeploy)](img/evidencias/14-moodle-aws-dashboard.png)

### Health check contra a EC2 (redeploy)
![Health check AWS](img/evidencias/15-health-check-aws.png)

---

## Conclusão

✅ **35/35 pts** — Infraestrutura completa provisionada na AWS:
- 3 módulos Terraform (`networking`, `compute`, `database`) funcionais
- EC2 `t3.medium` com Amazon Linux 2023 e Moodle rodando via Docker
- RDS PostgreSQL 15 `db.t3.micro` em subnets privadas, `publicly_accessible=false`
- Todas as restrições do AWS Learn Lab respeitadas (LabRole via data source, sem IAM/Route53/ACM/CloudFront)
