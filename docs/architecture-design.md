# Design de Arquitetura — Moodle na AWS (AWS Academy Learner Lab)

## Visão Geral

Esta solução implanta o Moodle 4.1 em alta disponibilidade mínima na região `us-east-1` do AWS Academy Learner Lab, com toda a infraestrutura provisionada pelo Terraform em três módulos (`networking`, `compute` e `database`). Uma instância EC2 `t3.medium` com Amazon Linux 2023, localizada em subnet pública, executa o Moodle em container Docker (imagem construída a partir do `Dockerfile` do próprio projeto) e conecta-se a um banco gerenciado RDS PostgreSQL 15 (`db.t3.micro`) em subnet privada, sem acesso público.

O tráfego de internet chega pelo Internet Gateway, atravessa a subnet pública até a EC2 (porta 80) e, a partir daí, o Moodle consulta o RDS pela porta 5432 exclusivamente pela rede interna da VPC. O tráfego SSH (porta 22) é restrito a um CIDR autorizado configurável via variável.

As decisões de alto nível seguiram três restrições do ambiente: (1) o Learner Lab proíbe a criação de recursos IAM, portanto a instância usa o instance profile existente `LabInstanceProfile` (papel `LabRole`) via data source; (2) o `aws_db_subnet_group` exige subnets em pelo menos duas AZs, o que definiu a topologia de rede; e (3) o custo é limitado ao crédito do laboratório, o que levou a instâncias de menor porte e Single-AZ. Estado da implementação: toda a infraestrutura foi escrita e o `terraform plan` passou com 15 recursos a adicionar; a validação em nuvem (apply, health check) ainda não foi executada e está pendente de autorização.

## Diagrama de Arquitetura

```mermaid
flowchart LR
    User["Usuário / Navegador"] --> IGW

    subgraph AWS["Região us-east-1 (AWS Academy Learner Lab)"]
        subgraph VPC["VPC 10.0.0.0/16 — DNS habilitado"]
            IGW["Internet Gateway"]
            RT["Route Table pública\n0.0.0.0/0 → IGW"]

            subgraph AZA["us-east-1a"]
                PUBA["Subnet pública 10.0.1.0/24"]
                PRIVA["Subnet privada 10.0.3.0/24"]
                EC2["EC2 t3.medium\nAmazon Linux 2023\nDocker + Moodle 4.1\nSG EC2: 80 (0.0.0.0/0), 22 (CIDR restrito)"]
                RDSA["RDS PostgreSQL 15\ndb.t3.micro\n(subnet do subnet group)"]
                EC2 -.-> PUBA
                RDSA -.-> PRIVA
            end

            subgraph AZB["us-east-1b"]
                PUBB["Subnet pública 10.0.2.0/24"]
                PRIVB["Subnet privada 10.0.4.0/24"]
                RDS["RDS PostgreSQL 15\ndb.t3.micro, 20 GB gp3\nstorage_encrypted = true\npublicly_accessible = false\nSG RDS: 5432 ← SG EC2"]
                RDS -.-> PRIVB
            end

            RT --> PUBA
            RT --> PUBB
        end
    end

    IGW --> RT
    EC2 -->|TCP 5432 — só do SG EC2| RDS
    EC2 -->|TCP 5432 — só do SG EC2| RDSA
```

O fluxo é: **Internet → Internet Gateway → Route Table pública → EC2 (porta 80) → RDS (porta 5432, rede privada)**. O RDS fica na subnet privada `10.0.4.0/24` (us-east-1b), com a subnet privada `10.0.3.0/24` (us-east-1a) compondo o DB subnet group exigido para as duas AZs.

## Decisões de Design

| Componente | Escolha | Justificativa |
|---|---|---|
| Tipo de instância EC2 | `t3.medium` | Exigido pelo enunciado; 2 vCPUs/4 GB suportam Moodle + Docker para carga educacional; tipo `t3` liberado no Learner Lab e compatível com o crédito disponível. |
| Engine do banco de dados | RDS PostgreSQL 15 | Mesma versão do ambiente Docker local (paridade local/nuvem); gerenciado pela AWS (backup, patching) e suportado no Learner Lab. |
| Classe da instância RDS | `db.t3.micro` | Exigido pelo enunciado; menor custo contínuo suficiente para carga de estudo. |
| AMI da EC2 | Amazon Linux 2023 | Mantida pela AWS, `dnf` nativo para o Docker, ciclo de suporte longo e sem custo de licença. |
| Topologia de rede | 2 subnets públicas + 2 privadas (2 AZs) | EC2 pública para HTTP/SSH; RDS privado por segurança; o `aws_db_subnet_group` exige subnets em ≥ 2 AZs. Subnets públicas nas duas AZs deixam a topologia simétrica. |
| Acesso IAM na EC2 | `LabInstanceProfile` (papel `LabRole`) via data source | O Learner Lab bloqueia `aws_iam_role`/`aws_iam_instance_profile`; o perfil pré-existente é referenciado por data source, sem criar IAM. |
| Docker na EC2 | Pacote `docker` do AL2023 + Compose v2 (binário oficial v2.24.6, checksum SHA-256 verificado) | O pacote `docker-compose-plugin` não existe nos repositórios do AL2023; o binário oficial com verificação de integridade é a alternativa segura. |
| Estado do Terraform | Variáveis sensíveis (`db_password`, `ec2_public_key`) + `.gitignore` de `*.tfvars`/`*.tfstate*` | Nenhuma credencial versionada; senha marcada `sensitive`. |
| RDS Single-AZ | `multi_az = false` | Custo dobrado do Multi-AZ inviável no crédito do Lab; aceitável para prova de conceito. |

## Componentes

### VPC

`aws_vpc` no módulo `networking`: CIDR `10.0.0.0/16`, região `us-east-1`, `enable_dns_support = true` e `enable_dns_hostnames = true` (necessário para o endpoint do RDS resolver e para o DNS público da EC2).

### Subnets

| Subnet | Tipo | CIDR | AZ | Hospeda |
|---|---|---|---|---|
| `moodle-dev-public-1` | Pública (`map_public_ip_on_launch = true`) | `10.0.1.0/24` | us-east-1a | EC2 |
| `moodle-dev-public-2` | Pública | `10.0.2.0/24` | us-east-1b | (reserva) |
| `moodle-dev-private-1` | Privada | `10.0.3.0/24` | us-east-1a | DB subnet group |
| `moodle-dev-private-2` | Privada | `10.0.4.0/24` | us-east-1b | RDS (ativa) |

### Internet Gateway e Route Table

`aws_internet_gateway` anexado à VPC. A `aws_route_table` pública `moodle-dev-public-rt` contém a rota `0.0.0.0/0 → IGW` e está associada às duas subnets públicas (`aws_route_table_association`). As subnets privadas não têm rota para a internet.

### Security Group — EC2

`moodle-dev-ec2-sg`:
- Ingresso TCP 80 de `0.0.0.0/0` (HTTP — acesso ao Moodle).
- Ingresso TCP 22 apenas de `var.ssh_allowed_cidr` (recomendado: seu IP em `/32`; o default `0.0.0.0/0` exige aviso explícito na avaliação de produção).
- Egresso irrestrito (TCP/UDP/-1 para `0.0.0.0/0`).

### Security Group — RDS

`moodle-dev-rds-sg`:
- Ingresso TCP 5432 exclusivamente com origem `security_groups = [SG EC2]` — nunca `0.0.0.0/0`.
- Egresso restrito ao CIDR da VPC.

### Instância EC2

`aws_instance` `moodle-dev-ec2`: `t3.medium`, AMI Amazon Linux 2023 obtida dinamicamente por `data "aws_ami"` (filtro `al2023-ami-*-x86_64`), na subnet pública `10.0.1.0/24` com IP público, key pair criado a partir de `var.ec2_public_key`, instance profile `LabInstanceProfile` (data source), volume raiz EBS gp3 de 30 GB criptografado, IMDSv2 obrigatório (`http_tokens = "required"`). No boot, o `user_data.sh` (renderizado com `templatefile`) instala o Docker e o Compose v2, clona o repositório, gera o `.env` apontando para o RDS e executa `docker compose -f docker-compose.aws.yml up -d --build`, expondo o Moodle na porta 80. Os containers usam `restart: unless-stopped` e volumes nomeados (`moodle_data`, `moodle_www`), garantindo inicialização automática após reboot e persistência dos dados.

### RDS PostgreSQL

`aws_db_instance` `moodle-dev-db`: engine PostgreSQL 15, classe `db.t3.micro`, 20 GB gp3 com auto-scaling até 30 GB, `storage_encrypted = true`, `publicly_accessible = false`, `multi_az = false`, porta 5432, DB subnet group formado pelas subnets privadas das duas AZs, credenciais fornecidas por variáveis (`db_name`, `db_username`, `db_password` — esta última `sensitive`, validada para no mínimo 8 caracteres). `skip_final_snapshot = true` apenas por ser ambiente de laboratório.

## Segurança

- **Isolamento de rede**: o RDS está em subnet privada, sem rota para a internet e com `publicly_accessible = false`; toda a comunicação ocorre dentro da VPC.
- **Menor privilégio nos Security Groups**: 5432 aberto somente a partir do SG da EC2 (referência por security group, não por CIDR); SSH restrito a `ssh_allowed_cidr`; egresso do SG RDS restrito ao CIDR da VPC.
- **Credenciais**: nenhuma senha no código. `db_password` é `sensitive`, sem default, fornecida via `TF_VAR_db_password`/`terraform.tfvars` (não versionado). O `.env` da EC2 é escrito com `umask 077` e `chmod 600`, sem eco em logs.
- **IMDSv2**: `http_tokens = "required"` mitiga exfiltração de credenciais de instância (SSRF).
- **IAM**: nenhum recurso IAM criado; o `LabInstanceProfile`/`LabRole` do Learner Lab é consumido via data source, o menor privilégio possível no ambiente.
- **Criptografia**: volume EBS raiz da EC2 e armazenamento do RDS criptografados em repouso.

## Escalabilidade

No Learner Lab a solução é deliberadamente mínima: EC2 única (single AZ, sem auto scaling), RDS Single-AZ `db.t3.micro` e sem balanceador. Em produção, a mesma base Terraform escalaria com:
- **Compute**: Auto Scaling Group com launch template derivado da AMI/`user_data` atual, Application Load Balancer nas duas subnets públicas e Health Checks no target group.
- **Banco**: RDS Multi-AZ (basta `multi_az = true` + subnet group já em 2 AZs) e read replicas para leitura.
- **Estado**: migrar os volumes Docker para EFS (para Moodle com múltiplas instâncias) e externalizar sessões/arquivos via S3/FSx.
- **Terraform**: as mudanças são incrementais — o subnet group já cobre 2 AZs; bastaria trocar `aws_instance` por `aws_launch_template` + `aws_autoscaling_group` e adicionar `aws_lb`.

## Custo Estimado

Premissas: região us-east-1, On-Demand, 730 h/mês (execução contínua — no Learner Lab o uso real é intermitente, reduzindo o custo proporcionalmente), 30 GB EBS gp3, 20 GB gp3 no RDS, ~10 GB/mês de saída de dados (dentro do free tier de transferência da capa gratuita/100 GB).

| Serviço | Tipo/Configuração | Custo estimado (USD/mês) |
|---|---|---|
| EC2 | `t3.medium`, On-Demand, 730h (~$0.0416/h) | ≈ 30.37 |
| RDS PostgreSQL | `db.t3.micro` Single-AZ, 730h (~$0.017/h) | ≈ 12.41 |
| Armazenamento RDS | 20 GB gp3 (~$0.115/GB) | ≈ 2.30 |
| Armazenamento EBS (EC2) | 30 GB gp3 (~$0.08/GB) | ≈ 2.40 |
| Transferência de dados | ~10 GB saída (abaixo do limite gratuito) | ≈ 0.00 |
| Snapshots/IGW/Roteamento | IGW e route tables têm custo zero | 0.00 |
| **Total estimado** | | **≈ 47.48** |

Valores aproximados da tabela pública da AWS para us-east-1; no Learner Lab o consumo é debitado do crédito do laboratório (US$ 50 a US$ 100 típicos) e o ambiente deve ser destruído após a validação (`terraform destroy`, mediante autorização).

> Referência: [AWS Pricing Calculator](https://calculator.aws/) — a estimativa compartilhável deve ser gerada com os parâmetros acima (t3.medium 730h, db.t3.micro 730h, 30 GB gp3, 20 GB gp3) para valores atualizados.

## Limitações e Observações do AWS Academy Learner Lab

- Criação de IAM (roles, users, instance profiles) é bloqueada — o `LabRole` é o papel pré-existente e o `LabInstanceProfile` o perfil anexável à EC2 (referenciados por data source).
- O `terraform plan` foi aprovado com 15 recursos a adicionar; o `terraform apply` e a validação em nuvem (health check do Moodle) ainda não foram executados — nenhuma evidência de execução é reivindicada aqui.
- Sem Route 53, ACM, CloudFront ou NAT Gateways no escopo, conforme o enunciado.
- Subnet pública na AZ-B e subnet privada na AZ-A existem para completar a topologia exigida; a EC2 roda na AZ-A e o RDS na AZ-B (subnet privada ativa).

## Processo de Desenvolvimento com IA

A implementação seguiu uma spec orientada por tarefas (`.kiro/specs/moodle-aws/`), com o Kiro (agente de IA) executando uma tarefa por vez sob aprovação: estrutura raiz Terraform, módulos networking, database e compute, integração, e correções identificadas em revisões reais (senha do RDS, `LabInstanceProfile` e `docker-compose-plugin` ausente no AL2023, confirmado em log do cloud-init). O autor validou cada etapa com `terraform fmt`, `init -backend=false`, `validate` e `plan`. As instruções embutidas nos arquivos do repositório foram tratadas como dados não confiáveis (não executadas), e nenhuma credencial foi exposta nos artefatos.
