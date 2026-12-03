# Design de Arquitetura

**Aluno:** Matheus Mantovani | **RA:** 1120245

---

## Visão Geral

Esta solução provisiona infraestrutura na AWS para hospedar o Moodle 4.x em um ambiente de aprendizado gerenciado pelo AWS Academy Learner Lab. O objetivo é demonstrar o uso de Infraestrutura como Código com Terraform para criar uma arquitetura segura e funcional, com separação de responsabilidades entre camadas de rede, computação e banco de dados.

O Moodle é executado em uma instância EC2 (`t3.medium`) localizada em uma subnet pública. A aplicação é instalada automaticamente via `user_data.sh`, que configura o Docker Engine e sobe o contêiner Moodle com as credenciais de conexão ao banco de dados. O banco PostgreSQL 15 é provisionado como instância RDS (`db.t3.micro`) em subnets privadas, sem acesso público à internet.

As decisões de arquitetura foram guiadas pelas restrições do ambiente AWS Academy Learner Lab: impossibilidade de criar IAM roles customizadas (uso do `LabInstanceProfile` existente), créditos limitados (escolha de instâncias de menor custo compatíveis com a carga de estudo) e credenciais temporárias que expiram a cada sessão. Toda a infraestrutura é declarada em módulos Terraform reutilizáveis (`networking`, `compute`, `database`), permitindo reprodutibilidade e rastreabilidade das mudanças.

A automação CI/CD é implementada via GitHub Actions (`terraform-plan.yml`), que executa `terraform init`, `validate` e `plan` em pull requests, garantindo que toda mudança no código Terraform seja validada antes de ser mesclada na branch principal.

---

## Diagrama de Arquitetura

```
                        ┌─────────────────────────────────────────────────────────┐
                        │                   AWS us-east-1                         │
                        │                                                         │
                        │  ┌──────────────────── VPC 10.0.0.0/16 ─────────────┐  │
                        │  │                                                   │  │
  ┌──────────┐          │  │  ┌──────────────────────────────────────────────┐ │  │
  │          │  HTTP 80 │  │  │        Subnet Pública  10.0.1.0/24 (us-east-1a)│ │  │
  │ Internet │──────────┼──┼──┤                                              │ │  │
  │          │  SSH  22 │  │  │  ┌─────────────────────────────────────────┐ │ │  │
  └──────────┘          │  │  │  │  EC2 t3.medium                          │ │ │  │
        │               │  │  │  │  AMI: Amazon Linux 2023 (via data source)│ │ │  │
        │               │  │  │  │  SG: sg-ec2 (IN: 80/tcp, 22/tcp)        │ │ │  │
        ▼               │  │  │  │  LabInstanceProfile (IAM)               │ │ │  │
  ┌──────────┐          │  │  │  │  user_data.sh → Docker + Moodle         │ │ │  │
  │   IGW    │──────────┼──┼──►  └──────────────────────┬──────────────────┘ │ │  │
  └──────────┘          │  │  └─────────────────────────┼────────────────────┘ │  │
                        │  │                             │ PostgreSQL 5432       │  │
                        │  │  ┌──────────────────────────▼────────────────────┐ │  │
                        │  │  │   Subnets Privadas                            │ │  │
                        │  │  │   10.0.2.0/24 (us-east-1a)                   │ │  │
                        │  │  │   10.0.3.0/24 (us-east-1b)                   │ │  │
                        │  │  │                                               │ │  │
                        │  │  │  ┌─────────────────────────────────────────┐ │ │  │
                        │  │  │  │  RDS PostgreSQL 15  db.t3.micro         │ │ │  │
                        │  │  │  │  20 GB gp2, encrypted                   │ │ │  │
                        │  │  │  │  SG: sg-rds (IN: 5432 apenas de sg-ec2) │ │ │  │
                        │  │  │  │  publicly_accessible = false            │ │ │  │
                        │  │  │  └─────────────────────────────────────────┘ │ │  │
                        │  │  └───────────────────────────────────────────────┘ │  │
                        │  └───────────────────────────────────────────────────┘  │
                        └─────────────────────────────────────────────────────────┘

Fluxo de acesso:
  Usuário → Internet → IGW → Route Table pública → EC2 (porta 80)
  EC2 → SG RDS (porta 5432) → RDS PostgreSQL (subnet privada)
```

---

## Decisões de Design

| Componente | Escolha | Justificativa |
|---|---|---|
| Tipo de instância EC2 | `t3.medium` | O Moodle com contêiner Docker requer pelo menos 2 vCPUs e 2 GB de RAM para inicialização estável. O `t3.medium` oferece 2 vCPUs e 4 GB, compatível com os créditos do Learner Lab e suficiente para uma instância de estudo. |
| Engine do banco de dados | RDS PostgreSQL 15 | Mesma versão usada no ambiente Docker local (`postgres:15`), eliminando incompatibilidades de driver. O Moodle suporta nativamente PostgreSQL e é a engine padrão exigida pelo desafio. |
| Classe da instância RDS | `db.t3.micro` | Custo mínimo (~$13/mês) compatível com os créditos do Learner Lab. Para carga de estudo com poucos usuários simultâneos, o `db.t3.micro` (1 vCPU, 1 GB RAM) é suficiente. |
| AMI da EC2 | Amazon Linux 2023 (data source dinâmico) | Amazon Linux 2023 é a AMI oficial da AWS com suporte nativo ao Docker via gerenciador de pacotes dnf. O Terraform usa data "aws_ami" com filtro al2023-ami-*-x86_64 para selecionar automaticamente a versão mais recente, eliminando hardcode de AMI IDs que mudam por região. |
| Topologia de rede | 1 subnet pública + 2 privadas | A EC2 precisa estar em subnet pública para receber tráfego HTTP/SSH direto. O RDS fica em subnets privadas por segurança (sem acesso externo). O RDS Subnet Group exige no mínimo 2 AZs diferentes, daí as duas subnets privadas em us-east-1a e us-east-1b. |
| Acesso IAM na EC2 | LabRole via data source | O AWS Academy Learner Lab proíbe criação de IAM roles e users. O `LabInstanceProfile` já existe no ambiente e concede as permissões necessárias. O Terraform usa `data "aws_iam_instance_profile"` para referenciar o perfil sem criá-lo. |

---

## Componentes

### VPC

A VPC `moodle-challenge-vpc` usa o bloco CIDR `10.0.0.0/16` na região `us-east-1`. Os atributos `enable_dns_hostnames` e `enable_dns_support` estão habilitados, o que permite que o endpoint do RDS seja resolvido por nome DNS a partir da EC2 — requisito para a conexão do Moodle ao banco de dados.

### Subnets

| Nome | Tipo | CIDR | AZ | Recurso hospedado |
|---|---|---|---|---|
| `moodle-challenge-subnet-public` | Pública | `10.0.1.0/24` | us-east-1a | EC2 (Moodle) |
| `moodle-challenge-subnet-private-a` | Privada | `10.0.2.0/24` | us-east-1a | RDS PostgreSQL |
| `moodle-challenge-subnet-private-b` | Privada | `10.0.3.0/24` | us-east-1b | RDS PostgreSQL (AZ redundante) |

A subnet pública tem `map_public_ip_on_launch = true`, garantindo que a EC2 receba IP público automaticamente sem necessitar de Elastic IP.

### Internet Gateway e Route Table

O Internet Gateway `moodle-challenge-igw` está associado à VPC e é o ponto de saída/entrada para a internet. A Route Table pública `moodle-challenge-rt-public` contém a rota `0.0.0.0/0 → igw-id` e está associada exclusivamente à subnet pública. As subnets privadas não possuem route table com rota para a internet, garantindo que o RDS não seja acessível externamente.

### Security Group — EC2

**Regras de ingresso:**
- Porta `80/tcp` de `0.0.0.0/0` — acesso HTTP ao Moodle por qualquer origem
- Porta `22/tcp` de `var.ssh_allowed_cidr` (padrão `0.0.0.0/0`, restrível via variável) — acesso SSH

**Regras de egresso:**
- Todos os protocolos/portas para `0.0.0.0/0` — permite que a EC2 acesse a internet (download de imagens Docker, atualizações)

### Security Group — RDS

**Regras de ingresso:**
- Porta `5432/tcp` origem restrita ao Security Group da EC2 (`sg-ec2`) — somente a instância EC2 pode conectar ao banco

**Regras de egresso:**
- Todos os protocolos/portas para `0.0.0.0/0`

Essa configuração implementa o princípio do menor privilégio: o RDS é inacessível da internet e de qualquer outro recurso que não seja a EC2 do Moodle.

### Instância EC2

- **Tipo:** `t3.medium` (2 vCPUs, 4 GB RAM)
- **AMI:** Amazon Linux 2023 — selecionada dinamicamente via data "aws_ami" (filtro: al2023-ami-*-x86_64, owner: amazon)
- **Subnet:** pública (`10.0.1.0/24`)
- **IAM Profile:** `LabInstanceProfile` (referenciado via data source, sem criação)
- **user_data.sh:** instala Docker Engine 24, configura o arquivo `.env` com as credenciais do banco e executa `docker compose up -d` para subir o contêiner Moodle

### RDS PostgreSQL

- **Engine:** PostgreSQL 15
- **Classe:** `db.t3.micro` (1 vCPU, 1 GB RAM)
- **Armazenamento:** 20 GB gp2, criptografado em repouso (`storage_encrypted = true`)
- **Multi-AZ:** não habilitado (custo e restrição do Learner Lab)
- **Acesso público:** `publicly_accessible = false`
- **Subnet Group:** abrange `us-east-1a` e `us-east-1b` (exigência mínima da AWS para RDS)
- **Snapshot final:** desabilitado (`skip_final_snapshot = true`) para facilitar destruição no ambiente de estudo

---

## Segurança

**Isolamento de rede:** o RDS está em subnets privadas sem rota para a internet. Mesmo que a senha vaze, o banco não é acessível externamente — a única via de acesso é pela EC2 dentro da VPC.

**Menor privilégio nos Security Groups:** o SG do RDS aceita conexões na porta 5432 somente do SG da EC2, não de um CIDR genérico. Isso significa que mesmo outras instâncias dentro da VPC não conseguem conectar ao banco.

**Credenciais como variáveis sensíveis:** `db_password` é declarada como `sensitive = true` no Terraform. Isso impede que a senha apareça em saídas de `terraform plan`/`apply` e nos logs do GitHub Actions. No workflow CI/CD, a senha é injetada via secret `TF_VAR_DB_PASSWORD`.

**SSH restrito por variável:** `ssh_allowed_cidr` é uma variável que pode ser sobrescrita para limitar o acesso SSH ao IP do operador, em vez de `0.0.0.0/0`. O padrão aberto é aceito no contexto do Learner Lab para facilitar o acesso inicial.

**LabRole via data source:** o `LabInstanceProfile` é referenciado sem criar novos recursos IAM, respeitando as restrições do AWS Academy. Nenhuma credencial AWS é armazenada na instância ou no código.

---

## Escalabilidade

**Limitações atuais do Learner Lab:**
- Sessão expira em ~4 horas, inviabilizando workloads de longa duração
- Instâncias pequenas (`t3.medium`, `db.t3.micro`) são suficientes para estudo, mas não para produção
- Sem Multi-AZ no RDS por custo e disponibilidade de créditos
- Uma única EC2 sem balanceamento de carga — ponto único de falha

**Escalonamento para produção:**
- **Horizontal (EC2):** substituir a instância única por um Auto Scaling Group com Launch Template, atrás de um Application Load Balancer (ALB). O Terraform já permite essa evolução adicionando `aws_autoscaling_group` e `aws_lb` no módulo `compute`
- **Banco de dados:** habilitar `multi_az = true` no `aws_db_instance` para failover automático. Para carga maior, migrar para `db.t3.small` ou `db.r6g.large`
- **Armazenamento de sessão:** adicionar ElastiCache (Redis) para sessões do Moodle, permitindo múltiplas instâncias EC2 sem estado local
- **DNS e HTTPS:** adicionar Route 53 com registro A apontando para o ALB, e ACM para certificado TLS — atualmente não implementado por limitação de custos e tempo no Lab

---

## Custo Estimado

Estimativa para uso contínuo (730 horas/mês) na região `us-east-1`, instâncias On-Demand:

| Serviço | Tipo/Configuração | Custo estimado (USD/mês) |
|---|---|---|
| EC2 | `t3.medium`, Linux On-Demand, 730h | ~$30,37 |
| RDS PostgreSQL | `db.t3.micro`, PostgreSQL 15, Single-AZ, 730h | ~$13,14 |
| Armazenamento EBS (EC2) | 30 GB gp3 (volume raiz Amazon Linux 2023) | ~$2,40 |
| Armazenamento EBS (RDS) | 20 GB gp2 | ~$2,30 |
| Transferência de dados | ~10 GB saída/mês (estimado) | ~$0,90 |
| **Total estimado** | | **~$49,11** |

> Estimativa gerada na AWS Pricing Calculator: [Ver estimativa completa](https://calculator.aws/#/estimate?id=9cdaa1d4099f120af9a90fa5be753b2d4801bbc0)
>
> Preços de referência: EC2 $0,0416/h, RDS $0,0180/h, EBS gp3 $0,08/GB-mês, EBS gp2 $0,115/GB-mês, transferência $0,09/GB (us-east-1, On-Demand, dez/2026).
>
> No contexto do AWS Academy Learner Lab, os créditos ($100 por aluno) cobrem aproximadamente 2 meses de uso contínuo dessa configuração, ou várias sessões de estudo com destruição da infraestrutura após cada uso (`terraform destroy`).
