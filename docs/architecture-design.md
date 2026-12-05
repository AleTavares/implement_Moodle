
# Design de Arquitetura â€” Moodle na AWS

## VisÃ£o Geral

A soluÃ§Ã£o executa a plataforma Moodle em uma infraestrutura AWS provisionada com Terraform, utilizando uma instÃ¢ncia EC2 para hospedar a aplicaÃ§Ã£o em contÃªineres Docker e um banco de dados Amazon RDS PostgreSQL 15.

A infraestrutura Ã© organizada em uma VPC na regiÃ£o `us-east-1`, com uma subnet pÃºblica e duas subnets privadas distribuÃ­das em zonas de disponibilidade distintas destinadas ao RDS. A instÃ¢ncia EC2 utiliza uma das subnets pÃºblicas, enquanto o banco permanece isolado nas subnets privadas.

O acesso externo Ã  aplicaÃ§Ã£o ocorre por HTTP na porta 80, por meio do Internet Gateway. A comunicaÃ§Ã£o entre a EC2 e o RDS ocorre pela rede privada, utilizando a porta 5432.

A aplicaÃ§Ã£o Moodle Ã© inicializada pelo script `user_data.sh` durante a inicializaÃ§Ã£o da EC2. O script instala Docker e Docker Compose, configura as variÃ¡veis necessÃ¡rias e inicia os contÃªineres da aplicaÃ§Ã£o.

A implementaÃ§Ã£o respeita as restriÃ§Ãµes do AWS Academy Learner Lab, utilizando o instance profile preexistente `LabInstanceProfile`, sem criar novas roles ou usuÃ¡rios IAM.

## Diagrama de Arquitetura

```mermaid
flowchart TB
    INTERNET["Internet"]
    IGW["Internet Gateway"]
    subgraph VPC["VPC 10.0.0.0/16 â€” us-east-1"]
        RT["Route Table pÃºblica<br/>0.0.0.0/0 â†’ IGW"]
        subgraph PUBLICA["Subnet pÃºblica"]
            subgraph PUBLICA_A["us-east-1a â€” 10.0.1.0/24"]
                EC2["EC2 t3.medium<br/>Amazon Linux 2023<br/>Docker + Moodle"]
            end
        end
        subgraph PRIVADAS["Subnets privadas"]
            subgraph PRIVATE_A["us-east-1a â€” 10.0.2.0/24"]
                RDS["RDS PostgreSQL 15<br/>db.t3.micro"]
            end
            subgraph PRIVATE_B["us-east-1b â€” 10.0.3.0/24"]
                PRIV_B["Subnet privada adicional<br/>para DB Subnet Group"]
            end
        end
        SGEC2["Security Group EC2<br/>HTTP 80 / SSH 22 restrito"]
        SGRDS["Security Group RDS<br/>TCP 5432 somente do SG EC2"]
    end
    INTERNET --> IGW
    IGW --> RT
    RT --> EC2
    EC2 -->|"TCP 5432 â€” rede privada"| RDS
    SGEC2 -.-> EC2
    SGRDS -.-> RDS
    PRIV_B -.-> RDS
```

## DecisÃµes de Design

| Componente | Escolha | Justificativa |
|---|---|---|
| Tipo de instÃ¢ncia EC2 | `t3.medium` | InstÃ¢ncia de baixo custo para o ambiente acadÃªmico. |
| Engine do banco de dados | RDS PostgreSQL 15 | Compatibilidade com a aplicaÃ§Ã£o Moodle. |
| Classe da instÃ¢ncia RDS | `db.t3.micro` | Baixo custo para testes acadÃªmicos. |
| AMI da EC2 | Amazon Linux 2023 | Suporte ao gerenciamento de pacotes via `dnf`. |
| Topologia de rede | 1 subnet pÃºblica + 2 privadas | EC2 acessÃ­vel pela Internet e RDS isolado em duas zonas de disponibilidade. |
| Acesso IAM na EC2 | `LabInstanceProfile` via data source | Utiliza o perfil preexistente permitido no AWS Academy Learner Lab. |

## Componentes

### VPC

VPC com CIDR `10.0.0.0/16`, na regiÃ£o `us-east-1`, com suporte a DNS e DNS hostnames habilitados.

### Subnets

| Nome | Tipo | CIDR | AZ | Finalidade |
|---|---|---|---|---|
| moodle-public-a | PÃºblica | 10.0.1.0/24 | us-east-1a | Hospedagem da EC2 |
| moodle-private-a | Privada | 10.0.2.0/24 | us-east-1a | DB Subnet Group do RDS |
| moodle-private-b | Privada | 10.0.3.0/24 | us-east-1b | DB Subnet Group do RDS |

A subnet pÃºblica utiliza a Route Table pÃºblica. As duas subnets privadas sÃ£o utilizadas pelo DB Subnet Group do RDS.

### Internet Gateway e Route Table

Internet Gateway associado Ã  VPC. A Route Table pÃºblica possui a rota `0.0.0.0/0` direcionada ao Internet Gateway e estÃ¡ associada Ã  subnet pÃºblica.

### Security Group â€” EC2

Permite TCP 80 para acesso HTTP e TCP 22 somente a partir do CIDR autorizado na variÃ¡vel `ssh_allowed_cidr`. A saÃ­da permite a comunicaÃ§Ã£o necessÃ¡ria para atualizaÃ§Ãµes e acesso ao banco.

### Security Group â€” RDS

Permite TCP 5432 exclusivamente com origem no Security Group da EC2. NÃ£o permite acesso direto pela Internet.

### InstÃ¢ncia EC2

InstÃ¢ncia `t3.medium`, com Amazon Linux 2023, localizada na subnet pÃºblica. Utiliza Key Pair fornecido por variÃ¡vel e o instance profile existente `LabInstanceProfile`.

O script `user_data.sh` instala Docker e Docker Compose, configura as variÃ¡veis de ambiente do Moodle e inicia os contÃªineres utilizando o arquivo `docker-compose.aws.yml`.

A infraestrutura tambÃ©m disponibiliza os outputs `public_ip` e `public_dns` para identificar o endereÃ§o pÃºblico da instÃ¢ncia.

### RDS PostgreSQL

Banco PostgreSQL 15, classe `db.t3.micro`, armazenamento de 20 GB, implantaÃ§Ã£o Single-AZ e `publicly_accessible = false`.

O DB Subnet Group utiliza as duas subnets privadas, distribuÃ­das em zonas de disponibilidade distintas.

## SeguranÃ§a

O banco permanece em subnets privadas, sem exposiÃ§Ã£o pÃºblica. O Security Group do RDS aceita conexÃµes somente na porta 5432, originadas pelo Security Group da EC2.

O SSH Ã© restrito a um CIDR especÃ­fico por meio da variÃ¡vel `ssh_allowed_cidr`. O acesso HTTP Ã  aplicaÃ§Ã£o ocorre pela porta 80.

O acesso IAM da EC2 utiliza o perfil `LabInstanceProfile` existente, sem criaÃ§Ã£o de novos usuÃ¡rios ou roles.

As credenciais sÃ£o fornecidas por variÃ¡veis sensÃ­veis do Terraform e nÃ£o devem ser armazenadas diretamente no cÃ³digo. O arquivo `terraform.tfvars` deve permanecer fora do Git, protegido pelo `.gitignore`.

**ObservaÃ§Ã£o de seguranÃ§a:** marcar uma variÃ¡vel como `sensitive` oculta seu valor em determinadas saÃ­das do Terraform, mas nÃ£o impede que ele seja armazenado no estado do Terraform ou em metadados de inicializaÃ§Ã£o da instÃ¢ncia. Em um ambiente de produÃ§Ã£o, recomenda-se avaliar o uso de um serviÃ§o de gerenciamento de segredos, como AWS Secrets Manager ou Systems Manager Parameter Store, conforme as permissÃµes disponÃ­veis.

As credenciais temporÃ¡rias da AWS devem incluir access key, secret key e session token. Nenhuma credencial deve ser publicada no repositÃ³rio.

## Escalabilidade

A soluÃ§Ã£o inicial utiliza uma EC2 e um RDS Single-AZ, adequados ao ambiente acadÃªmico, mas limitados em capacidade e disponibilidade.

Em produÃ§Ã£o, seria possÃ­vel utilizar Auto Scaling Group, Application Load Balancer, mÃºltiplas instÃ¢ncias EC2 em zonas diferentes e RDS Multi-AZ.

Essas melhorias exigiriam alteraÃ§Ãµes nos mÃ³dulos Terraform de compute e database, alÃ©m da inclusÃ£o de recursos de balanceamento de carga e escalabilidade. A implantaÃ§Ã£o dependeria das permissÃµes disponÃ­veis no ambiente AWS.

## Custo Estimado

Estimativa preliminar para `us-east-1`, considerando 730 horas mensais. Os valores sÃ£o aproximados e devem ser conferidos na AWS Pricing Calculator antes de qualquer implantaÃ§Ã£o.

| ServiÃ§o | Tipo/ConfiguraÃ§Ã£o | Custo estimado (USD/mÃªs) |
|---|---|---:|
| EC2 | `t3.medium`, On-Demand, 730h | 30.37 |
| RDS PostgreSQL | `db.t3.micro`, 20 GB, 730h | 15.44 |
| Armazenamento EBS (EC2) | 20 GB gp3 | 1.60 |
| TransferÃªncia de dados | Depende do trÃ¡fego e da franquia aplicÃ¡vel | VariÃ¡vel |
| IPv4 pÃºblico | 1 endereÃ§o, 730h | 3.65 |
| **Total parcial estimado** | **Estimativa parcial** | **51.06** |

Os valores sÃ£o aproximados e podem variar conforme a utilizaÃ§Ã£o, armazenamento, IPv4 pÃºblico, backups, transferÃªncia de dados e alteraÃ§Ãµes nos preÃ§os da AWS. A estimativa nÃ£o representa uma cotaÃ§Ã£o oficial nem inclui todos os possÃ­veis encargos.

ReferÃªncia: https://calculator.aws/#/estimate?utm_source=chatgpt.com&id=1ff447ed72719dbc00f46ca6efc1fc71f18c53b6

A estimativa acima nÃ£o Ã© um link compartilhÃ¡vel gerado pela calculadora oficial.
