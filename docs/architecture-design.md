# Design de Arquitetura — Moodle na AWS

## Visão Geral

A solução tem como objetivo executar a plataforma Moodle em uma infraestrutura AWS provisionada com Terraform, utilizando uma instância EC2 para hospedar a aplicação em contêineres Docker e um banco de dados Amazon RDS PostgreSQL 15.

A infraestrutura será organizada em uma VPC na região us-east-1, com uma subnet pública para a EC2 e duas subnets privadas em zonas de disponibilidade distintas para o RDS. O acesso externo à aplicação ocorrerá por HTTP na porta 80, passando pelo Internet Gateway.

A aplicação Moodle será inicializada pelo script user_data.sh durante a inicialização da EC2. O script instalará Docker e Docker Compose e configurará a aplicação para utilizar o endpoint privado do RDS.

A implementação respeita as restrições do AWS Academy Learner Lab, utilizando o instance profile LabRole existente e evitando a criação de recursos IAM não permitidos.

## Diagrama de Arquitetura

```mermaid
flowchart TB
    INTERNET["Internet"]
    IGW["Internet Gateway"]
    subgraph VPC["VPC 10.0.0.0/16 — us-east-1"]
        RT["Route Table pública<br/>0.0.0.0/0 → IGW"]
        subgraph PUBLIC["Subnet pública — us-east-1a<br/>10.0.1.0/24"]
            SGEC2["Security Group EC2<br/>HTTP 80 / SSH 22 restrito"]
            EC2["EC2 t3.medium<br/>Amazon Linux 2023<br/>Docker + Moodle"]
        end
        subgraph PRIVATEA["Subnet privada A — us-east-1a<br/>10.0.2.0/24"]
            RDS["RDS PostgreSQL 15<br/>db.t3.micro<br/>Acesso privado"]
        end
        subgraph PRIVATEB["Subnet privada B — us-east-1b<br/>10.0.3.0/24"]
            SUBNET2["Subnet adicional<br/>para o DB Subnet Group"]
        end
        SGRDS["Security Group RDS<br/>TCP 5432 somente do SG EC2"]
    end
    INTERNET --> IGW
    IGW --> RT
    RT --> EC2
    EC2 -->|"TCP 5432"| RDS
    SGEC2 -.-> EC2
    SGRDS -.-> RDS
    SUBNET2 -.-> RDS
```
## Decisões de Design

| Componente | Escolha | Justificativa |
|---|---|---|
| Tipo de instância EC2 | `t3.medium` | 2 vCPUs e 4 GiB de memória para o Moodle acadêmico. |
| Engine do banco de dados | RDS PostgreSQL 15 | Compatibilidade com a aplicação Moodle. |
| Classe da instância RDS | `db.t3.micro` | Baixo custo para testes acadêmicos. |
| AMI da EC2 | Amazon Linux 2023 | Suporte ao Docker via dnf. |
| Topologia de rede | 1 subnet pública + 2 privadas | EC2 acessível e RDS isolado em duas AZs. |
| Acesso IAM na EC2 | LabRole via data source | Respeita as restrições do AWS Learner Lab. |

## Componentes

### VPC

VPC com CIDR `10.0.0.0/16`, na região `us-east-1`, com suporte a DNS e DNS hostnames habilitados.

### Subnets

| Nome | Tipo | CIDR | AZ | Finalidade |
|---|---|---|---|---|
| moodle-public-a | Pública | 10.0.1.0/24 | us-east-1a | EC2 |
| moodle-private-a | Privada | 10.0.2.0/24 | us-east-1a | RDS |
| moodle-private-b | Privada | 10.0.3.0/24 | us-east-1b | RDS |

### Internet Gateway e Route Table

Internet Gateway associado à VPC. A Route Table pública possui a rota `0.0.0.0/0` direcionada ao IGW e está associada à subnet pública.

### Security Group — EC2

Permite TCP 80 para acesso HTTP e TCP 22 somente a partir do CIDR autorizado na variável `ssh_allowed_cidr`. A saída permite a comunicação necessária para atualizações e acesso ao banco.

### Security Group — RDS

Permite TCP 5432 exclusivamente com origem no Security Group da EC2. Não permite acesso direto pela Internet.

### Instância EC2

Instância `t3.medium`, Amazon Linux 2023, localizada na subnet pública. Utiliza Key Pair fornecido por variável e o instance profile existente `LabRole`. O script `user_data.sh` deverá instalar Docker e Docker Compose, configurar as variáveis do Moodle e iniciar os contêineres.

### RDS PostgreSQL

Banco PostgreSQL 15, classe `db.t3.micro`, armazenamento de 20 GB, implantação Single-AZ e `publicly_accessible = false`. O DB Subnet Group utiliza as duas subnets privadas.

## Segurança

O banco permanece em subnets privadas, sem exposição pública. O Security Group do RDS aceita conexões somente na porta 5432, originadas pelo Security Group da EC2.

As credenciais são fornecidas por variáveis sensíveis do Terraform e não devem ser armazenadas diretamente no código. O arquivo `terraform.tfvars` deve permanecer fora do Git.

O SSH é restrito a um CIDR específico. O acesso IAM da EC2 utiliza o perfil `LabRole` existente, sem criação de novos usuários ou roles.

As credenciais temporárias da AWS devem incluir access key, secret key e session token. Nenhuma credencial deve ser publicada no repositório.

## Escalabilidade

A solução inicial utiliza uma EC2 e um RDS Single-AZ, adequados ao ambiente acadêmico, mas limitados em capacidade e disponibilidade.

Em produção, seria possível utilizar Auto Scaling Group, Application Load Balancer, múltiplas instâncias EC2 em zonas diferentes e RDS Multi-AZ.

Essas melhorias exigiriam alterações nos módulos Terraform de compute e database, além da inclusão de recursos de balanceamento de carga e escalabilidade. A implantação dependeria das permissões disponíveis no ambiente AWS.

## Custo Estimado

Estimativa preliminar para `us-east-1`, considerando 730 horas mensais. Os valores precisam ser conferidos na AWS Pricing Calculator.

| Serviço | Tipo/Configuração | Custo estimado (USD/mês) |
|---|---|---:|
| EC2 | `t3.medium`, On-Demand, 730h | 30.37 |
| RDS PostgreSQL | `db.t3.micro`, 20 GB, 730h | 15.44 |
| Armazenamento EBS (EC2) | 20 GB gp3 | 1.60 |
| Transferência de dados | Estimativa de até 10 GB | 
| IPv4 público | 1 endereço, 730h | 3,65 |
| **Total estimado** | | **51,06** |


Os valores são aproximados e podem variar conforme a utilização, armazenamento, IPv4 público, backups e transferência de dados.

Referência: https://calculator.aws/

A estimativa acima não é um link compartilhável gerado pela calculadora oficial.

