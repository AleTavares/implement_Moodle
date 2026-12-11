# Design Document — Moodle na AWS (fonte única; não consultar docs/)

## Overview

Todo o código já foi escrito e validado fora do Kiro (2026-12-07) e está em `.kiro/specs/moodle-aws/files/`, espelhando os caminhos do repositório. **O Kiro não gera código: copia, verifica e escreve só o documento de arquitetura.** Nenhuma task do Kiro precisa de credenciais AWS. Tudo o que depende do Learner Lab (credenciais de ~4 h) fica no `scripts/lab-session.sh`, executado por humano.

## Architecture

- Região `us-east-1`; VPC `10.0.0.0/16` com DNS hostnames/support ativos.
- Subnets públicas `10.0.1.0/24` (us-east-1a) → EC2 e `10.0.4.0/24` (us-east-1b, reserva para ALB), ambas com IP público automático. Subnets privadas `10.0.2.0/24` (1a) e `10.0.3.0/24` (1b) → DB subnet group (o RDS exige 2 AZs). Sem NAT (o RDS não sai para a internet; economiza ~32 USD/mês).
- IGW + route table pública `0.0.0.0/0 → IGW` associada às duas subnets públicas.
- Fluxo: Internet → IGW → Route Table → EC2 (Apache/Moodle no Docker, porta 80) → RDS (5432).
- Diagrama: `docs/img/architecture.png`, gerado por `scripts/gen_diagram.py` (lib `diagrams`, ícones AWS).

## Components and Interfaces

- **networking** (`files/terraform/modules/networking`): VPC, 3 subnets, IGW, RT, SG EC2 (`moodle-challenge-ec2-sg`: 80 de 0.0.0.0/0; 22 de `ssh_allowed_cidr`; egress total) e SG RDS (`moodle-challenge-rds-sg`: 5432 só do SG EC2). Outputs: `vpc_id`, `public_subnet_id`, `private_subnet_ids`, `ec2_security_group_id`, `rds_security_group_id`.
- **database**: subnet group + RDS PostgreSQL 15 `db.t3.micro`, 20 GB gp2, `publicly_accessible = false`, `multi_az = false`, `skip_final_snapshot = true` (mesmo engine/versão do Docker local). Outputs: `rds_endpoint`, `rds_address`, `rds_port`.
- **compute**: EC2 `t3.micro` (exigência do enunciado da prova; `ec2_instance_type` permite subir se faltar memória), AMI Amazon Linux 2023 mais recente (`data "aws_ami"`), EBS raiz 20 GB gp3, key pair de `ec2_public_key`. IAM: o Lab proíbe criar IAM, então usa `data "aws_iam_instance_profile"` com `LabInstanceProfile`, que contém a role **LabRole** (variável `lab_instance_profile_name`). Depende de `module.database.rds_address`, então o RDS é criado antes. Consome host, nome, usuário e senha dos outputs do módulo `database`. Outputs: `public_ip`, `public_dns` (e `ec2_public_dns`, `ec2_instance_id`).
- **user_data.sh**: instala Docker (dnf, ≥ 24) e o plugin Compose v2.29.7; reconstrói a imagem a partir do Dockerfile do repositório (via `filebase64`: a EC2 roda a mesma imagem validada localmente); sobe só o serviço `moodle` (porta 80, volumes `moodle_www` e `moodle_data`); lê o DNS público via IMDSv2; espera o RDS; instala o Moodle via `admin/cli/install.php` (só se não houver `config.php`); torna o `wwwroot` dinâmico (`$_SERVER['HTTP_HOST']`), porque o Lab para a EC2 ao fim de cada sessão e o DNS muda. Log em `/var/log/user-data.log`.
- **Raiz**: outputs `ec2_public_dns`, `ec2_public_ip`, `moodle_url`, `rds_endpoint`, `vpc_id`; backend local (o S3 é frágil com credenciais que expiram).
- **CI**: `terraform-validate` e `docker-lint` rodam em push; `terraform-plan` (implementado) e `health-check` rodam via `workflow_dispatch`.
- **scripts/lab-session.sh**: `check` | `secrets` | `deploy` | `status` | `destroy`; exige `GH_REPO` porque o `origin` aponta para o template do professor.

## Data Models

Variáveis raiz (sensíveis = `sensitive = true`, sem default; valores no `terraform.tfvars` local e nos GitHub Secrets):

| Variável | Default | Secret no GitHub |
|---|---|---|
| aws_region | us-east-1 | — |
| project_name | moodle-challenge | — |
| ec2_instance_type | t3.micro | — |
| lab_instance_profile_name | LabInstanceProfile | — |
| ssh_allowed_cidr | 0.0.0.0/0 (com aviso; no tfvars = IP /32) | — |
| ec2_public_key | — | EC2_PUBLIC_KEY |
| db_name | moodle | — |
| db_username | — | DB_USERNAME |
| db_password | — | DB_PASSWORD |
| moodle_admin_password | — | MOODLE_ADMIN_PASSWORD |

Mais os secrets AWS: `AWS_ACCESS_KEY_ID`, `AWS_SECRET_ACCESS_KEY` e `AWS_SESSION_TOKEN` (renovar a cada sessão com `lab-session.sh secrets`).

Custo (us-east-1, On-Demand, 730 h/mês):

| Serviço | Configuração | USD/mês |
|---|---|---|
| EC2 | t3.micro | 7,59 |
| RDS PostgreSQL | db.t3.micro | 13,14 |
| RDS storage | 20 GB gp2 | 2,30 |
| EBS (EC2) | 20 GB gp3 | 1,60 |
| IPv4 público | 1 IP | 3,65 |
| Transferência | 10 GB de saída (100 GB/mês grátis) | 0,00 |
| **Total** | | **≈ 51,06** |

## Correctness Properties

### Property 1: Terraform válido
`terraform fmt -check -recursive` e `terraform validate` passam. **Validates: Requirements 2.5**

### Property 2: Sem recursos proibidos nem TODO
O código não contém `# TODO:` nem `resource "aws_(iam|route53|acm|cloudfront|nat)`. **Validates: Requirements 5.1**

### Property 3: Banco isolado
O SG do RDS só tem ingress com `security_groups = [SG EC2]` e o RDS tem `publicly_accessible = false`. **Validates: Requirements 3.6, 4.2**

### Property 4: Dockerfile sem lint
O hadolint sai com 0 no `docker/Dockerfile`. **Validates: Requirements 1.3**

### Property 5: Documento completo
`docs/architecture-design.md` mantém todos os títulos do template e tem zero `<!-- TODO`. **Validates: Requirements 8.1**

### Property 6: Sem credenciais
Nenhum arquivo versionado contém `Admin1234`, `AKIA…` ou `ASIA…`. **Validates: Requirements 7.1, 7.2**

## Error Handling

- Credenciais expiradas (`ExpiredToken`): copiar de novo o bloco AWS CLI do portal e repetir o mesmo subcomando do `lab-session.sh` (o Terraform retoma do state).
- Instance profile com outro nome: o `lab-session.sh check` lista os nomes existentes; ajustar `lab_instance_profile_name` no tfvars.
- Moodle não responde em 30 min: ver o `/var/log/user-data.log` na EC2 via SSH.
- Falha numa task do Kiro: **parar e reportar** ao usuário; não improvisar código fora de `files/`.

## Testing Strategy

Já executado sobre `files/` (2026-12-07): `terraform validate`; renderização do `templatefile` + `bash -n` (~6,4 KB após gzip); passos do user_data contra um PostgreSQL 15 local (install OK, health check OK, `config.php` persiste após restart); hadolint; actionlint; shellcheck; geração do PNG. No Kiro, cada task traz o seu comando de verificação. No Lab: `lab-session.sh deploy` roda o `health-check.sh` contra a EC2.

## Documento de arquitetura (`docs/architecture-design.md`) — instruções para a task 7

- Partir de `docs/architecture-design-template.md` e manter **todos** os títulos `##`/`###`.
- Remover o bloco `> **Instruções:** ...` do topo (ele contém o texto `<!-- TODO: ... -->`).
- Substituir **todo** `<!-- TODO ... -->` por conteúdo real, a partir das seções Architecture, Components, Data Models e da seção Escalabilidade abaixo. Visão Geral: 2–4 parágrafos. Decisões: as 6 linhas do template justificadas, mais "Instalação do Moodle" (CLI no boot), "wwwroot dinâmico" e "Sem NAT Gateway".
- Diagrama: `![Arquitetura AWS](img/architecture.png)` no lugar de `img/diagrama.png`, seguido de 1 parágrafo descrevendo o fluxo.
- Segurança: citar SGs, RDS privado, variáveis sensíveis, `ssh_allowed_cidr`, LabRole via data source e a limitação das senhas no user_data (visíveis via `ec2:DescribeInstanceAttribute`).
- Custo: a tabela de Data Models e a linha final `Link da estimativa: <colar link da AWS Pricing Calculator>`.
- Português, sem emojis, sem mencionar o Kiro nem a IA.

Escalabilidade — limites atuais: EC2 única em 1 AZ, sem balanceador; RDS single-AZ `db.t3.micro`; `moodledata` em volume local; HTTP sem TLS (sem ACM/Route 53 no Lab). Para produção: ALB + Auto Scaling Group com launch template (reaproveitando o user_data), `moodledata` em EFS, RDS Multi-AZ com classe maior e réplicas de leitura, Redis (ElastiCache) para sessões e cache, TLS com ACM + Route 53, CloudFront para estáticos, NAT Gateway com a aplicação em subnets privadas, state remoto em S3 + DynamoDB. No Terraform: `aws_launch_template` + `aws_autoscaling_group` + `aws_lb`, `aws_efs_file_system`, `multi_az = true` e subnets públicas em 2 AZs.
