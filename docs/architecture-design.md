# Design de Arquitetura — Moodle na AWS

## Visão Geral

A solução implementada provisiona uma infraestrutura completa para rodar o Moodle 4.x em ambiente educacional usando AWS Learn Lab. A arquitetura separa claramente a camada de apresentação (EC2 rodando Docker com Moodle) da camada de dados (RDS PostgreSQL 15), seguindo boas práticas de engenharia de software.

O contêiner implantado usa `bitnamilegacy/moodle:5.0.2`, imagem mantida no repositório de legado da Bitnami para migração temporária. O acesso ao Moodle é feito via HTTP na porta 80, acessível através do DNS público da instância EC2 (formato: `ec2-X-X-X-X.compute.amazonaws.com`). O banco de dados PostgreSQL está em subnet privada, sem acesso público direto, garantindo isolamento de rede. Toda a infraestrutura é provisionada via Terraform na região `us-west-2`, respeitando as restrições do AWS Learn Lab (sem criação de IAM roles, sem Route 53, ACM ou CloudFront).

O script `user_data.sh` executa no boot da EC2, instala Docker pelo `dnf`, instala o plugin Docker Compose e sobe o Moodle via `docker compose up -d`. A instância referencia o instance profile `LabInstanceProfile`, que contém a role `LabRole`, usando data source; nenhum recurso IAM é criado.

## Diagrama de Arquitetura

```
┌─────────────────────────────────────────────────────────────────────────────┐
│                               Internet                                      │
└──────────────────────┬──────────────────────────────────────────────────────┘
                       │
                       ▼
┌─────────────────────────────────────────────────────────────────────────────┐
│                      VPC: 10.0.0.0/16 (us-west-2)                          │
│                                                                             │
│  ┌─────────────────────────────────────────────────────────────────────┐   │
│  │                   Subnet Pública (us-west-2a)                       │   │
│  │                   CIDR: 10.0.1.0/24                               │   │
│  │                                                                     │   │
│  │  ┌─────────────────────────────────────────────────────────────┐   │   │
│  │  │      Security Group: moodle-ec2-sg                          │   │   │
│  │  │  Ingress: TCP 80 (0.0.0.0/0) — HTTP                         │   │   │
│  │  │  Ingress: TCP 22 (ssh_cidr) — SSH                           │   │   │
│  │  │  Egress: Todos os protocolos (0.0.0.0/0)                    │   │   │
│  │  └─────────────────────────────────────────────────────────────┘   │   │
│  │                             │                                       │   │
│  │                             ▼                                       │   │
│  │                    ┌──────────────────────┐                        │   │
│  │                    │   EC2 t3.medium      │                        │   │
│  │                    │   Amazon Linux 2023  │                        │   │
│  │                    │   Docker + Moodle    │                        │   │
│  │                    │   LabRole (data)     │                        │   │
│  │                    └──────────────────────┘                        │   │
│  │                             │                                       │   │
│  └─────────────────────────────┼───────────────────────────────────────┘   │
│                                 │                                           │
│                                 │ PostgreSQL :5432                         │
│                                 │ (apenas SG EC2)                          │
│                                 ▼                                           │
│  ┌─────────────────────────────────────────────────────────────────────┐   │
│  │                Subnet Privada AZ-A (us-west-2a)                     │   │
│  │                CIDR: 10.0.2.0/24                                    │   │
│  │                                                                     │   │
│  │  ┌─────────────────────────────────────────────────────────────┐   │   │
│  │  │      Security Group: moodle-rds-sg                          │   │   │
│  │  │  Ingress: TCP 5432 (SG EC2 only)                            │   │   │
│  │  │  Egress: Todos os protocolos                                │   │   │
│  │  └─────────────────────────────────────────────────────────────┘   │   │
│  │                             │                                       │   │
│  │                             ▼                                       │   │
│  │                    ┌──────────────────────┐                        │   │
│  │                    │   RDS PostgreSQL 15  │                        │   │
│  │                    │   db.t3.micro        │                        │   │
│  │                    │   20 GB gp2          │                        │   │
│  │                    │   publicly_accessible=false              │   │   │
│  │                    └──────────────────────┘                        │   │
│  └─────────────────────────────────────────────────────────────────────┘   │
│                                                                             │
│  ┌─────────────────────────────────────────────────────────────────────┐   │
│  │                Subnet Privada AZ-B (us-west-2b)                     │   │
│  │                CIDR: 10.0.3.0/24                                    │   │
│  │                (apenas para DB Subnet Group)                        │   │
│  └─────────────────────────────────────────────────────────────────────┘   │
│                                                                             │
│  ┌─────────────────────────────────────────────────────────────────────┐   │
│  │                  Internet Gateway (IGW)                             │   │
│  │                  Route Table: 0.0.0.0/0 → IGW                       │   │
│  └─────────────────────────────────────────────────────────────────────┘   │
└─────────────────────────────────────────────────────────────────────────────┘
```

## Decisões de Design

| Componente | Escolha | Justificativa |
|---|---|---|
| Tipo de instância EC2 | `t3.medium` | 2 vCPUs e 4 GB RAM suficientes para Moodle em carga educacional; tipo t3 disponível no AWS Learn Lab; oferece bom balanceamento entre custo e performance |
| Engine do banco de dados | RDS PostgreSQL 15 | Compatibilidade com ambiente Docker local (postgres:15); versão estável e amplamente suportada; gerenciado pela AWS reduz operação |
| Classe da instância RDS | `db.t3.micro` | Menor classe disponível, custo mínimo compatível com AWS Learn Lab; suficiente para carga de estudo/avaliação |
| AMI da EC2 | Amazon Linux 2023 | AMI oficial mantida pela AWS; suporte nativo a Docker via dnf; atualizada com patches de segurança |
| Topologia de rede | 1 subnet pública + 2 privadas | EC2 pública para acesso HTTP/SSH; RDS privada por segurança; 2 AZs distintas exigidas pelo aws_db_subnet_group |
| Acesso IAM na EC2 | `LabInstanceProfile` (role `LabRole`) via data source | O Learn Lab fornece o instance profile; Terraform consulta o perfil sem criar recursos IAM |

## Componentes

### VPC

A VPC (`10.0.0.0/16`) é a camada de rede principal que isola todos os recursos AWS. DNS hostnames estão habilitados para permitir resolução de nomes DNS internos. A VPC usa 3 subnets: uma pública (para EC2) e duas privadas (para RDS, em AZs distintas como exigido pelo subnet group).

### Subnets

| Nome | Tipo | CIDR | AZ | Recurso |
|---|---|---|---|---|
| moodle-challenge-public | Pública | 10.0.1.0/24 | us-west-2a | Instância EC2 Moodle |
| moodle-challenge-private-a | Privada | 10.0.2.0/24 | us-west-2a | RDS (subnet group) |
| moodle-challenge-private-b | Privada | 10.0.3.0/24 | us-west-2b | RDS (subnet group) |

A subnet pública tem `map_public_ip_on_launch = true` para que a EC2 receba IP público automaticamente. As subnets privadas não têm acesso direto à internet.

### Internet Gateway e Route Table

O Internet Gateway (IGW) conecta a VPC à internet. A Route Table pública contém a rota `0.0.0.0/0 → IGW`, permitindo que a instância EC2 receba tráfego externo e acesse a internet (necessário para baixar Docker e imagens do Moodle).

### Security Group — EC2

O security group da EC2 permite:
- **Ingresso TCP 80** (HTTP) de qualquer.origem (0.0.0.0/0) — acesso ao Moodle
- **Ingresso TCP 22** (SSH) do CIDR configurado (ssh_cidr) — acesso administrativo restrito
- **Egresso** todo o tráfego (0.0.0.0/0) — download de pacotes e Docker images

### Security Group — RDS

O security group do RDS permite apenas tráfego PostgreSQL (TCP 5432) proveniente do security group da EC2. Esta configuração garante que apenas a instância Moodle possa acessar o banco de dados, mesmo que ambas estejam na mesma VPC.

### Instância EC2

A instância `t3.medium` rodando Amazon Linux 2023:
- Está na subnet pública com IP público atribuído
- Usa o instance profile `LabInstanceProfile` (role `LabRole`), consultado por data source
- Recebe `user_data.sh` no boot que:
  1. Instala Docker e Docker Compose v5.7.2
  2. Cria `/home/ec2-user/moodle` e grava as variáveis privadas de banco/admin
  3. Gera `compose.yaml` apontando para o RDS PostgreSQL
  4. Executa `docker compose up -d` para inicializar o Moodle

### RDS PostgreSQL

A instância RDS (`db.t3.micro`):
- Engine: PostgreSQL 15.17
- Armazenamento: 20 GB gp2
- Criptografia em repouso e backups automáticos estão desativados nesta instância pré-existente do Learn Lab; use uma configuração criptografada e retenção de backup para qualquer ambiente com dados que precisem ser preservados.
- `publicly_accessible = false` — acesso exclusivo via VPC
- Subnet group envolve as 2 subnets privadas (AZs distintas)
- Porta: 5432 (acessível apenas via SG EC2)

## Segurança

As seguintes medidas de segurança foram implementadas:

- **Isolamento de rede**: O RDS está em subnet privada, sem IP público e sem rota para a internet. Apenas a EC2 pode acessar a porta 5432.
- **Security Group least privilege**: O SG do RDS permite tráfego 5432 apenas do SG da EC2, não de CIDR IP específico.
- **Gerenciamento de credenciais**: Todas as senhas são definidas via variáveis sensíveis (`sensitive = true`) no Terraform e via `terraform.tfvars` (não commitado).
- **Acesso SSH restrito**: A porta 22 é liberada apenas para o CIDR configurado (`ssh_allowed_cidr`), não `0.0.0.0/0`.
- **Perfil preexistente do laboratório**: `LabInstanceProfile` fornece a role `LabRole`; o Terraform só consulta o perfil por data source.
- **Metadados protegidos**: A EC2 tem `http_tokens = required` (IMDSv2 obrigatório) e `http_put_response_hop_limit = 1`.

## Escalabilidade

**Limitações atuais do AWS Learn Lab**:
- EC2 single AZ (sem Auto Scaling)
- RDS `db.t3.micro` (sem Multi-AZ)
- Sem Load Balancer (acesso direto pelo DNS EC2)
- Sem certificado SSL (HTTP na porta 80)

**Escalabilidade para produção**:

| Recurso | Mudanças necessárias no Terraform |
|---|---|
| Auto Scaling Group | Criar `aws_autoscaling_group` + `aws_launch_template` com multiple AZs |
| Multi-AZ RDS | Definir `multi_az = true` no `aws_db_instance` e adicionar subnet em mais AZs |
| Load Balancer | Criar `aws_lb` + `aws_lb_target_group` + `aws_lb_listener` |
| HTTPS | Criar `aws_acm_certificate` + `aws_cloudfront_distribution` (não disponível no Learn Lab) |
| Banco de dados principal | Usar Aurora PostgreSQL ou Multi-AZ RDS |
| Backend Terraform | Configurar backend S3 + DynamoDB para lock remoto |

## Custo Estimado

| Serviço | Tipo/Configuração | Custo estimado (USD/mês) |
|---|---|---|
| EC2 | `t3.medium`, On-Demand, 730h | ~$32.00 |
| RDS PostgreSQL | `db.t3.micro`, 20 GB SSD, 730h | ~$17.45 |
| Armazenamento EBS (EC2) | 8 GB gp3 | ~$0.80 |
| Transferência de dados | 100 GB saída | ~$9.00 |
| **Total estimado** | | **~$59.25/mês** |

> Referência: [AWS Pricing Calculator](https://calculator.aws/) — valores aproximados para região us-west-2. O custo real pode variar conforme uso e promoções. O RDS do laboratório existente usa gp2, sem criptografia em repouso e sem backups automáticos.
