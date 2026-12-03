
# Design de Arquitetura — Moodle na AWS

## Visão Geral

A solução executa a plataforma Moodle em uma infraestrutura AWS provisionada com Terraform, utilizando uma instância EC2 para hospedar a aplicação em contêineres Docker e um banco de dados Amazon RDS PostgreSQL 15.

A infraestrutura é organizada em uma VPC na região `us-east-1`, com duas subnets públicas distribuídas em zonas de disponibilidade distintas e duas subnets privadas destinadas ao RDS. A instância EC2 utiliza uma das subnets públicas, enquanto o banco permanece isolado nas subnets privadas.

O acesso externo à aplicação ocorre por HTTP na porta 80, por meio do Internet Gateway. A comunicação entre a EC2 e o RDS ocorre pela rede privada, utilizando a porta 5432.

A aplicação Moodle é inicializada pelo script `user_data.sh` durante a inicialização da EC2. O script instala Docker e Docker Compose, configura as variáveis necessárias e inicia os contêineres da aplicação.

A implementação respeita as restrições do AWS Academy Learner Lab, utilizando o instance profile preexistente `LabInstanceProfile`, sem criar novas roles ou usuários IAM.

## Diagrama de Arquitetura

```mermaid
flowchart TB
    INTERNET["Internet"]
    IGW["Internet Gateway"]
    subgraph VPC["VPC 10.0.0.0/16 — us-east-1"]
        RT["Route Table pública<br/>0.0.0.0/0 → IGW"]
        subgraph PUBLICA["Subnets públicas"]
            subgraph PUBLICA_A["us-east-1a — 10.0.1.0/24"]
                EC2["EC2 t3.micro<br/>Amazon Linux 2023<br/>Docker + Moodle"]
            end
            subgraph PUBLICA_B["us-east-1b — 10.0.4.0/24"]
                PUB_B["Subnet pública adicional"]
            end
        end
        subgraph PRIVADAS["Subnets privadas"]
            subgraph PRIVATE_A["us-east-1a — 10.0.2.0/24"]
                RDS["RDS PostgreSQL 15<br/>db.t3.micro"]
            end
            subgraph PRIVATE_B["us-east-1b — 10.0.3.0/24"]
                PRIV_B["Subnet privada adicional<br/>para DB Subnet Group"]
            end
        end
        SGEC2["Security Group EC2<br/>HTTP 80 / SSH 22 restrito"]
        SGRDS["Security Group RDS<br/>TCP 5432 somente do SG EC2"]
    end
    INTERNET --> IGW
    IGW --> RT
    RT --> EC2
    EC2 -->|"TCP 5432 — rede privada"| RDS
    SGEC2 -.-> EC2
    SGRDS -.-> RDS
    PUB_B -.-> RT
    PRIV_B -.-> RDS
```

## Decisões de Design

| Componente | Escolha | Justificativa |
|---|---|---|
| Tipo de instância EC2 | `t3.micro` | Instância de baixo custo para o ambiente acadêmico. |
| Engine do banco de dados | RDS PostgreSQL 15 | Compatibilidade com a aplicação Moodle. |
| Classe da instância RDS | `db.t3.micro` | Baixo custo para testes acadêmicos. |
| AMI da EC2 | Amazon Linux 2023 | Suporte ao gerenciamento de pacotes via `dnf`. |
| Topologia de rede | 2 subnets públicas + 2 privadas | EC2 acessível pela Internet e RDS isolado em duas zonas de disponibilidade. |
| Acesso IAM na EC2 | `LabInstanceProfile` via data source | Utiliza o perfil preexistente permitido no AWS Academy Learner Lab. |

## Componentes

### VPC

VPC com CIDR `10.0.0.0/16`, na região `us-east-1`, com suporte a DNS e DNS hostnames habilitados.

### Subnets

| Nome | Tipo | CIDR | AZ | Finalidade |
|---|---|---|---|---|
| moodle-public-a | Pública | 10.0.1.0/24 | us-east-1a | Hospedagem da EC2 |
| moodle-private-a | Privada | 10.0.2.0/24 | us-east-1a | DB Subnet Group do RDS |
| moodle-private-b | Privada | 10.0.3.0/24 | us-east-1b | DB Subnet Group do RDS |
| moodle-public-b | Pública | 10.0.4.0/24 | us-east-1b | Subnet pública adicional |

As duas subnets públicas utilizam a Route Table pública. As duas subnets privadas são utilizadas pelo DB Subnet Group do RDS.

### Internet Gateway e Route Table

Internet Gateway associado à VPC. A Route Table pública possui a rota `0.0.0.0/0` direcionada ao Internet Gateway e está associada às duas subnets públicas.

### Security Group — EC2

Permite TCP 80 para acesso HTTP e TCP 22 somente a partir do CIDR autorizado na variável `ssh_allowed_cidr`. A saída permite a comunicação necessária para atualizações e acesso ao banco.

### Security Group — RDS

Permite TCP 5432 exclusivamente com origem no Security Group da EC2. Não permite acesso direto pela Internet.

### Instância EC2

Instância `t3.micro`, com Amazon Linux 2023, localizada na subnet pública. Utiliza Key Pair fornecido por variável e o instance profile existente `LabInstanceProfile`.

O script `user_data.sh` instala Docker e Docker Compose, configura as variáveis de ambiente do Moodle e inicia os contêineres utilizando o arquivo `docker-compose.aws.yml`.

A infraestrutura também disponibiliza os outputs `public_ip` e `public_dns` para identificar o endereço público da instância.

### RDS PostgreSQL

Banco PostgreSQL 15, classe `db.t3.micro`, armazenamento de 20 GB, implantação Single-AZ e `publicly_accessible = false`.

O DB Subnet Group utiliza as duas subnets privadas, distribuídas em zonas de disponibilidade distintas.

## Segurança

O banco permanece em subnets privadas, sem exposição pública. O Security Group do RDS aceita conexões somente na porta 5432, originadas pelo Security Group da EC2.

O SSH é restrito a um CIDR específico por meio da variável `ssh_allowed_cidr`. O acesso HTTP à aplicação ocorre pela porta 80.

O acesso IAM da EC2 utiliza o perfil `LabInstanceProfile` existente, sem criação de novos usuários ou roles.

As credenciais são fornecidas por variáveis sensíveis do Terraform e não devem ser armazenadas diretamente no código. O arquivo `terraform.tfvars` deve permanecer fora do Git, protegido pelo `.gitignore`.

**Observação de segurança:** marcar uma variável como `sensitive` oculta seu valor em determinadas saídas do Terraform, mas não impede que ele seja armazenado no estado do Terraform ou em metadados de inicialização da instância. Em um ambiente de produção, recomenda-se avaliar o uso de um serviço de gerenciamento de segredos, como AWS Secrets Manager ou Systems Manager Parameter Store, conforme as permissões disponíveis.

As credenciais temporárias da AWS devem incluir access key, secret key e session token. Nenhuma credencial deve ser publicada no repositório.

## Escalabilidade

A solução inicial utiliza uma EC2 e um RDS Single-AZ, adequados ao ambiente acadêmico, mas limitados em capacidade e disponibilidade.

Em produção, seria possível utilizar Auto Scaling Group, Application Load Balancer, múltiplas instâncias EC2 em zonas diferentes e RDS Multi-AZ.

Essas melhorias exigiriam alterações nos módulos Terraform de compute e database, além da inclusão de recursos de balanceamento de carga e escalabilidade. A implantação dependeria das permissões disponíveis no ambiente AWS.

## Custo Estimado

Estimativa preliminar para `us-east-1`, considerando 730 horas mensais. Os valores são aproximados e devem ser conferidos na AWS Pricing Calculator antes de qualquer implantação.

| Serviço | Tipo/Configuração | Custo estimado (USD/mês) |
|---|---|---:|
| EC2 | `t3.micro`, On-Demand, 730h | 7.59 |
| RDS PostgreSQL | `db.t3.micro`, 20 GB, 730h | 15.44 |
| Armazenamento EBS (EC2) | 20 GB gp3 | 1.60 |
| Transferência de dados | Depende do tráfego e da franquia aplicável | Variável |
| IPv4 público | 1 endereço, 730h | 3.65 |
| **Total parcial estimado** | **Sem transferência de dados** | **28.28** |

Os valores são aproximados e podem variar conforme a utilização, armazenamento, IPv4 público, backups, transferência de dados e alterações nos preços da AWS. A estimativa não representa uma cotação oficial nem inclui todos os possíveis encargos.

Referência: https://calculator.aws/

A estimativa acima não é um link compartilhável gerado pela calculadora oficial.