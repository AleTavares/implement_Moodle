# Design Document: Moodle Docker AWS Challenge

## 1. Overview

Este documento descreve a arquitetura técnica da solução Moodle Docker AWS Challenge e orienta a implementação dos entregáveis.

A solução utilizará uma única imagem Docker personalizada, construída a partir de `docker/Dockerfile`, nos ambientes local e AWS. O Moodle será executado localmente com PostgreSQL 15 em contêiner e, na AWS, em uma instância EC2 com Amazon Linux 2023, conectado a um PostgreSQL 15 gerenciado pelo Amazon RDS.

A instalação e configuração do Moodle serão realizadas por um único script compartilhado: `docker/install-moodle.sh`. Esse script será incorporado à imagem Docker e executado durante a inicialização do contêiner. Ele deverá aguardar o banco de dados, verificar se o Moodle já está instalado e executar o instalador CLI oficial somente quando necessário.

A arquitetura utilizará Terraform na região `us-east-1`, organizado em três módulos:

- `networking`
- `database`
- `compute`

A solução respeitará as restrições do AWS Academy Learner Lab. Não serão criados recursos IAM, Route 53, ACM ou CloudFront. O instance profile preexistente `LabRole` será consultado por meio de um data source.

Os principais entregáveis são:

- Dockerfile personalizado e funcional.
- Docker Compose para o ambiente local.
- Script compartilhado de instalação do Moodle.
- Módulos Terraform.
- Script `user_data.sh` para inicialização da EC2.
- Documento `docs/architecture-design.md`.
- Workflow `.github/workflows/terraform-plan.yml`.
- Validação do ambiente local e dos testes automatizados.

## 2. Architecture

### 2.1 Visão geral da solução

| Componente | Configuração |
|---|---|
| Região AWS | `us-east-1` |
| VPC | `10.0.0.0/16` |
| Subnet pública | `10.0.1.0/24`, `us-east-1a` |
| Subnet privada A | `10.0.2.0/24`, `us-east-1a` |
| Subnet privada B | `10.0.3.0/24`, `us-east-1b` |
| EC2 | `t3.medium`, Amazon Linux 2023 |
| Banco | RDS PostgreSQL 15 |
| Classe RDS | `db.t3.micro` |
| Armazenamento RDS | 20 GB |
| Aplicação | Moodle 4.1 em imagem Docker personalizada |
| IAM | Instance profile preexistente `LabRole` |

A EC2 ficará na subnet pública e receberá tráfego HTTP pela porta 80. O RDS ficará em subnets privadas, sem acesso público, aceitando conexões PostgreSQL somente do security group da EC2.

O ambiente local utilizará Docker Compose com dois serviços:

- `db`: PostgreSQL 15 em contêiner.
- `moodle`: imagem construída a partir de `docker/Dockerfile`.

Na AWS, o Docker Compose executará somente o serviço Moodle. O banco de dados será o RDS externo.

Os dois ambientes utilizarão o mesmo Dockerfile e o mesmo script de instalação. A diferença será exclusivamente a configuração de conexão com o banco e os demais parâmetros de cada ambiente.

### 2.2 Diagrama de arquitetura

```mermaid
graph TD
    INTERNET["Internet"]

    subgraph AWS["AWS - us-east-1"]
        subgraph VPC["VPC 10.0.0.0/16"]
            IGW["Internet Gateway"]
            RT["Public Route Table"]

            subgraph PUBLIC["Subnet Pública 10.0.1.0/24 - us-east-1a"]
                SGEC2["SG_EC2"]
                EC2["EC2 t3.medium<br/>Amazon Linux 2023<br/>Docker + Moodle"]
            end

            subgraph PRIVATE_A["Subnet Privada A 10.0.2.0/24 - us-east-1a"]
                RDS["RDS PostgreSQL 15<br/>db.t3.micro"]
            end

            subgraph PRIVATE_B["Subnet Privada B 10.0.3.0/24 - us-east-1b"]
                SUBNETB["Subnet para DB Subnet Group"]
            end

            SGRDS["SG_RDS"]
            DBSG["DB Subnet Group<br/>Duas AZs"]
        end

        LABROLE["LabRole<br/>Data Source"]
    end

    INTERNET -->|"HTTP 80"| IGW
    IGW --> RT
    RT --> EC2
    SGEC2 -.-> EC2
    EC2 -->|"PostgreSQL 5432"| SGRDS
    SGRDS -.-> RDS
    DBSG -.-> PRIVATE_A
    DBSG -.-> PRIVATE_B
    EC2 -.-> LABROLE
```

O DB Subnet Group referencia as duas subnets privadas, localizadas em Availability Zones distintas. Essa configuração atende à exigência da AWS para o grupo de subnets do RDS.

A instância RDS será Single-AZ. O grupo de subnets não significa que haverá uma instância de banco ativa em cada subnet.

### 2.3 Dependências entre módulos

O módulo root instancia os três módulos e estabelece suas dependências por meio das referências aos outputs:

```text
Root Module
    |
    +-- Networking Module
    |       +-- VPC
    |       +-- Subnets
    |       +-- Internet Gateway
    |       +-- Route Table
    |       +-- Security Groups
    |
    +-- Database Module
    |       +-- Recebe subnets privadas e SG_RDS
    |       +-- Cria DB Subnet Group
    |       +-- Cria RDS
    |
    +-- Compute Module
            +-- Recebe subnet pública e SG_EC2
            +-- Recebe dados de conexão do RDS
            +-- Cria Key Pair e EC2
            +-- Executa user_data.sh
```

A ordem lógica de criação é:

1. Networking.
2. Database, após a criação dos recursos de rede necessários.
3. Compute, após a criação do recurso RDS e a disponibilização dos seus dados de conexão.

Não é necessário criar dependências artificiais entre os módulos quando as referências aos outputs já representam corretamente essas relações.

## 3. Components and Interfaces

| Componente | Responsabilidade | Principais entradas | Principais saídas |
|---|---|---|---|
| Networking | Criar VPC, subnets, rotas e security groups | `project_name`, `vpc_cidr`, `ssh_allowed_cidr` | `vpc_id`, IDs das subnets e SGs |
| Database | Criar RDS PostgreSQL e DB Subnet Group | Subnets privadas, SG_RDS, credenciais | Endpoint, porta e nome do banco |
| Compute | Criar EC2, Key Pair e inicialização | Subnet pública, SG_EC2, dados do RDS | DNS público e ID da instância |
| User Data | Preparar a EC2 e iniciar a aplicação | Repositório e configurações de conexão | Contêiner Moodle em execução |
| Dockerfile | Construir a imagem personalizada | Arquivos da aplicação e dependências PHP | Imagem Docker |
| Script de instalação | Aguardar banco, instalar e iniciar Moodle | Variáveis de ambiente | Moodle instalado e Apache em execução |
| Docker Compose local | Executar Moodle e PostgreSQL | Arquivo `.env` | Moodle em `localhost:8080` |
| Docker Compose AWS | Executar somente Moodle | Configurações do RDS | Moodle na porta 80 da EC2 |
| Plan Workflow | Executar planejamento Terraform | Credenciais AWS e variáveis Terraform | Resultado do `terraform plan` |

## 4. Data Models

### 4.1 Variáveis do módulo root

| Variável | Tipo | Sensitive | Default |
|---|---|---|---|
| `aws_region` | string | Não | `us-east-1` |
| `project_name` | string | Não | `moodle-challenge` |
| `vpc_cidr` | string | Não | `10.0.0.0/16` |
| `ec2_public_key` | string | Não | Sem default |
| `db_username` | string | Sim | Sem default |
| `db_password` | string | Sim | Sem default |
| `db_name` | string | Não | `moodle` |
| `ssh_allowed_cidr` | string | Não | `0.0.0.0/0` |
| `moodle_username` | string | Não | Sem default |
| `moodle_password` | string | Sim | Sem default |
| `moodle_site_name` | string | Não | `Moodle Challenge` |
| `repository_url` | string | Não | Sem default |
| `repository_ref` | string | Não | `main` |

A variável `repository_url` identifica o repositório que contém o Dockerfile, os arquivos Compose e o script de instalação necessários para preparar a EC2.

A chave pública SSH não é uma credencial secreta e não deve ser marcada como `sensitive`. A chave privada correspondente nunca deve ser versionada.

A variável `ssh_allowed_cidr` deve possuir uma descrição alertando que `0.0.0.0/0` permite tentativas de conexão SSH de qualquer origem. O valor recomendado para uso real é o IP público do aluno com máscara `/32`.

### 4.2 Arquivo terraform.tfvars.example

O arquivo de exemplo deve documentar as variáveis obrigatórias sem conter credenciais reais.

```hcl
# TODO: Informe sua chave pública OpenSSH.
ec2_public_key = "ssh-rsa AAAA..."

# TODO: Informe as credenciais do PostgreSQL.
db_username = "moodle_admin"
db_password = "SUBSTITUA_POR_UMA_SENHA_FORTE"

# TODO: Informe as credenciais do administrador Moodle.
moodle_username = "moodleadmin"
moodle_password = "SUBSTITUA_POR_UMA_SENHA_FORTE"

# TODO: Informe o endereço do repositório utilizado pela EC2.
repository_url = "https://github.com/SEU_USUARIO/SEU_REPOSITORIO.git"

# TODO: Informe a branch ou referência utilizada.
repository_ref = "main"

# Valores opcionais:
aws_region       = "us-east-1"
project_name     = "moodle-challenge"
vpc_cidr         = "10.0.0.0/16"
db_name          = "moodle"
moodle_site_name = "Moodle Challenge"

# TODO: Restrinja ao seu IP público /32 antes de utilizar SSH.
ssh_allowed_cidr = "0.0.0.0/0"
```

O arquivo deve ser copiado para `terraform.tfvars` e preenchido com valores reais. O arquivo real deve permanecer fora do Git.

Os valores apresentados são exemplos de preenchimento, não credenciais válidas para implantação. A chave pública de exemplo deve ser substituída por uma chave OpenSSH válida.

### 4.3 Variáveis de conexão do Moodle

O processo compartilhado de instalação deverá receber os parâmetros necessários para configurar o Moodle:

| Parâmetro | Ambiente local | Ambiente AWS |
|---|---|---|
| Tipo de banco | PostgreSQL | PostgreSQL |
| Host | `db` | Endpoint do RDS |
| Porta | `5432` | `5432` |
| Nome do banco | Variável do `.env` | Variável Terraform |
| Usuário do banco | Variável do `.env` | Variável Terraform |
| Senha do banco | Variável do `.env` | Variável Terraform |
| Usuário administrador | Variável do `.env` | Variável Terraform |
| Senha administrador | Variável do `.env` | Variável Terraform |
| Nome do site | Variável do `.env` | Variável Terraform |
| URL do Moodle | `http://localhost:8080` | DNS público da EC2 |

O script deverá converter esses parâmetros para os argumentos aceitos pelo instalador CLI oficial do Moodle 4.1.

As variáveis de ambiente `MOODLE_DATABASE_*` não são processadas automaticamente pelo Dockerfile personalizado. O script deverá lê-las explicitamente e utilizá-las na instalação.

### 4.4 Contrato das variáveis de ambiente

O Dockerfile e o script compartilhado deverão utilizar nomes de variáveis consistentes nos dois ambientes.

O contrato mínimo será:

- `MOODLE_DATABASE_TYPE`
- `MOODLE_DATABASE_HOST`
- `MOODLE_DATABASE_PORT_NUMBER`
- `MOODLE_DATABASE_NAME`
- `MOODLE_DATABASE_USER`
- `MOODLE_DATABASE_PASSWORD`
- `MOODLE_USERNAME`
- `MOODLE_PASSWORD`
- `MOODLE_SITE_NAME`
- `MOODLE_URL`
- `MOODLE_DATA_DIR`

O ambiente local e o AWS Compose deverão fornecer os mesmos nomes, alterando somente os valores.

O script não deverá depender de funcionalidades específicas de imagens Bitnami.

## 5. Terraform Directory Structure

A estrutura esperada é:

```text
terraform/
├── versions.tf
├── main.tf
├── variables.tf
├── outputs.tf
├── terraform.tfvars.example
└── modules/
    ├── networking/
    │   ├── main.tf
    │   ├── variables.tf
    │   └── outputs.tf
    ├── database/
    │   ├── main.tf
    │   ├── variables.tf
    │   └── outputs.tf
    └── compute/
        ├── main.tf
        ├── variables.tf
        ├── outputs.tf
        └── user_data.sh
```

### 5.1 versions.tf

O arquivo declara:

- Versão mínima do Terraform: `1.5`.
- Provider `hashicorp/aws`.
- Restrição de versão do provider: `~> 5.0`.
- Região configurada por `var.aws_region`.

Esse arquivo é fornecido pelo template e é a exceção à regra de comentários `# TODO:`.

### 5.2 Arquivos root

- `main.tf`: instancia os módulos e conecta seus inputs e outputs.
- `variables.tf`: declara as variáveis de entrada.
- `outputs.tf`: exporta os dados principais da infraestrutura.
- `terraform.tfvars.example`: documenta as variáveis que devem ser configuradas pelo aluno.

### 5.3 Regra dos comentários TODO

O teste `test_todo_comments.py` verifica arquivos específicos sob `docker/` e `terraform/`.

Todos os arquivos abrangidos pelo teste devem conter pelo menos um comentário `# TODO:`, exceto `terraform/versions.tf`.

Os comentários devem orientar uma configuração real ou uma decisão de implementação. Não devem ser inseridos artificialmente apenas para satisfazer o teste.

## 6. Networking Module

### 6.1 Recursos

| Recurso | Configuração |
|---|---|
| VPC | `10.0.0.0/16` |
| Subnet pública | `10.0.1.0/24`, `us-east-1a` |
| Subnet privada A | `10.0.2.0/24`, `us-east-1a` |
| Subnet privada B | `10.0.3.0/24`, `us-east-1b` |
| Internet Gateway | Associado à VPC |
| Route Table pública | Rota `0.0.0.0/0` para o IGW |
| Route Table Association | Associa a rota pública à subnet pública |
| SG_EC2 | Controla o acesso à EC2 |
| SG_RDS | Controla o acesso ao banco |

A VPC deve habilitar suporte a DNS e hostnames DNS.

A subnet pública deve utilizar `map_public_ip_on_launch = true`.

As subnets privadas não devem possuir rota direta para o Internet Gateway.

### 6.2 SG_EC2

| Direção | Protocolo | Porta | Origem |
|---|---|---|---|
| Ingress | TCP | 80 | `0.0.0.0/0` |
| Ingress | TCP | 22 | `var.ssh_allowed_cidr` |
| Egress | Todos | Todas | `0.0.0.0/0` |

### 6.3 SG_RDS

| Direção | Protocolo | Porta | Origem |
|---|---|---|---|
| Ingress | TCP | 5432 | SG_EC2 |
| Egress | Todos | Todas | `0.0.0.0/0` |

A regra de entrada da porta 5432 deve utilizar a referência ao security group da EC2. Não deve utilizar `cidr_blocks` para liberar acesso ao banco.

### 6.4 Inputs

- `project_name`
- `vpc_cidr`
- `ssh_allowed_cidr`

### 6.5 Outputs

- `vpc_id`
- `public_subnet_id`
- `private_subnet_ids`
- `sg_ec2_id`
- `sg_rds_id`

## 7. Database Module

### 7.1 Recursos

O módulo cria:

- `aws_db_subnet_group`.
- `aws_db_instance`.

O DB Subnet Group recebe as duas subnets privadas, localizadas em Availability Zones distintas.

### 7.2 Configuração do RDS

| Atributo | Valor |
|---|---|
| Engine | `postgres` |
| Engine version | `15` |
| Instance class | `db.t3.micro` |
| Allocated storage | `20` GB |
| Publicly accessible | `false` |
| Username | `var.db_username` |
| Password | `var.db_password` |
| Database name | `var.db_name` |
| DB Subnet Group | Criado pelo módulo |
| Security Group | SG_RDS |
| Final snapshot | `skip_final_snapshot = true` |

A opção `skip_final_snapshot = true` simplifica a destruição de recursos em um ambiente educacional. Em produção, a retenção de snapshot final deve ser avaliada e normalmente habilitada.

O RDS deve permanecer privado e não deve receber endereço IP público.

### 7.3 Inputs

- `private_subnet_ids`
- `sg_rds_id`
- `db_username`
- `db_password`
- `db_name`
- `project_name`

As credenciais devem ser declaradas como sensíveis e não devem possuir valores padrão.

### 7.4 Outputs

- `rds_endpoint`: endereço do banco sem a porta.
- `rds_port`: porta PostgreSQL.
- `db_name`: nome do banco.

## 8. Compute Module

### 8.1 Data Sources

**AMI**

A AMI do Amazon Linux 2023 deve ser obtida dinamicamente por meio de `data "aws_ami"`.

O filtro deve considerar:

- Owner oficial da Amazon.
- AMI mais recente.
- Nome compatível com `al2023-ami-*-x86_64`.

O ID da AMI não deve ser fixado manualmente.

**Instance Profile**

O módulo deve consultar o instance profile existente:

```hcl
data "aws_iam_instance_profile" "lab_role" {
  name = "LabRole"
}
```

Não devem ser criados recursos IAM.

### 8.2 Recursos

O módulo cria:

- `aws_key_pair`.
- `aws_instance`.

A instância EC2 deverá utilizar:

| Atributo | Valor |
|---|---|
| Instance type | `t3.medium` |
| AMI | Amazon Linux 2023 via data source |
| Subnet | Subnet pública |
| Security Group | SG_EC2 |
| Key Pair | Criado com a chave pública fornecida |
| Instance Profile | `LabRole` existente |
| User Data | `templatefile()` com o script de inicialização |

### 8.3 Inputs

- `public_subnet_id`
- `sg_ec2_id`
- `ec2_public_key`
- `db_host`
- `db_port`
- `db_name`
- `db_username`
- `db_password`
- `moodle_username`
- `moodle_password`
- `moodle_site_name`
- `repository_url`
- `repository_ref`
- `project_name`

As variáveis de senha devem ser sensíveis. A chave pública SSH não precisa ser marcada como sensível.

### 8.4 Outputs

- `ec2_public_dns`
- `ec2_instance_id`

## 9. User Data

### 9.1 Objetivo

O arquivo `user_data.sh` é executado na inicialização da EC2 pelo cloud-init.

Sua responsabilidade é preparar o ambiente, obter o código necessário e iniciar o Moodle conectado ao RDS.

O script deverá:

1. Registrar logs em `/var/log/user-data.log`.
2. Atualizar os pacotes necessários.
3. Instalar Docker Engine.
4. Verificar se a versão instalada atende ao mínimo exigido de 24.
5. Instalar Docker Compose v2.
6. Verificar a versão do Compose.
7. Habilitar e iniciar o serviço Docker.
8. Obter o código-fonte do projeto.
9. Preparar as configurações do ambiente AWS.
10. Aguardar a disponibilidade TCP do RDS.
11. Construir a imagem a partir do Dockerfile do repositório.
12. Iniciar o contêiner Moodle.
13. Executar o script compartilhado de instalação durante a inicialização do contêiner.
14. Verificar se a aplicação foi instalada e iniciada corretamente.

### 9.2 Obtenção do código-fonte

O script deve utilizar `repository_url` e `repository_ref` recebidos pelo Terraform para obter o código necessário à construção da imagem.

A operação deve ocorrer em um diretório definido, por exemplo:

```text
/opt/moodle/
```

O script não pode executar `docker compose build` antes de disponibilizar o Dockerfile e os demais arquivos necessários.

O repositório deve estar acessível pela EC2. Caso seja privado, será necessário um mecanismo de autenticação apropriado, sem inserir tokens diretamente no código versionado ou em comandos registrados nos logs.

### 9.3 Instalação do Docker

A instalação deverá garantir Docker Engine igual ou superior à versão 24.

O script deve verificar a versão efetivamente instalada. Caso o repositório padrão do Amazon Linux 2023 não forneça uma versão compatível, deverá utilizar uma fonte de pacotes adequada.

O Docker Compose deve ser instalado como plugin v2 e validado por:

```bash
docker compose version
```

### 9.4 Espera pelo RDS

A instância EC2 pode ser criada depois do recurso RDS, mas isso não significa que o mecanismo PostgreSQL estará pronto para receber conexões.

O `user_data.sh` deverá verificar a conectividade TCP do endpoint RDS antes de iniciar a aplicação:

```bash
nc -z "$DB_HOST" "$DB_PORT"
```

A espera deverá utilizar:

- Até 30 tentativas.
- Intervalo de 10 segundos.
- Encerramento com erro após o limite.

O pacote que fornece `nc` deverá estar instalado antes da verificação.

Se a conexão não for estabelecida, o script deverá registrar uma mensagem clara contendo host e porta, encerrar com código diferente de zero e preservar os logs para diagnóstico.

Exemplo:

```text
ERRO: timeout aguardando conexão com o RDS em HOST:PORTA.
Verifique o status do banco e a regra de entrada do SG_RDS.
```

O script compartilhado de instalação também deverá possuir uma verificação de disponibilidade do banco. Essa segunda verificação protege o ambiente local e evita que o contêiner Moodle dependa exclusivamente da ordem de inicialização do Compose.

### 9.5 Inicialização do Moodle

O contêiner será iniciado a partir da imagem construída com o Dockerfile do repositório.

O serviço deverá expor a porta 80 no host da EC2.

O Dockerfile deverá incorporar o script `install-moodle.sh` e definir um mecanismo explícito para executá-lo antes de iniciar o Apache.

O script compartilhado será responsável por:

1. Ler as variáveis de ambiente definidas para o Moodle.
2. Validar os parâmetros obrigatórios.
3. Aguardar a disponibilidade do banco.
4. Verificar se existe um `config.php` válido.
5. Não executar nova instalação se o Moodle já estiver instalado.
6. Executar o instalador CLI oficial do Moodle 4.1 quando a instalação ainda não existir.
7. Informar os parâmetros de conexão PostgreSQL.
8. Informar os dados do administrador e o nome do site.
9. Utilizar o diretório de dados persistente.
10. Verificar o resultado da instalação.
11. Iniciar o Apache em primeiro plano.

O comando deverá seguir a interface oficial do instalador CLI da versão utilizada. Os argumentos necessários incluem tipo de banco, host, porta, nome do banco, usuário, senha, diretório de dados, URL, nome do site e dados do administrador.

Os argumentos exatos deverão ser validados contra o instalador Moodle 4.1 antes da implementação.

O script deverá utilizar `exec` para iniciar o processo principal do contêiner, permitindo que o Apache receba corretamente os sinais do Docker.

### 9.6 Idempotência

A execução repetida dos scripts não deve reinstalar o Moodle nem apagar dados existentes.

| Operação | Estratégia |
|---|---|
| Instalação do Docker | Verificar pacote e versão antes de instalar |
| Docker Compose | Instalar ou atualizar o plugin de maneira segura |
| Serviço Docker | `systemctl enable` e `systemctl start` |
| Diretórios | `mkdir -p` |
| Código-fonte | Atualizar ou reutilizar o checkout existente |
| Imagem Docker | Construir ou reutilizar conforme os arquivos disponíveis |
| Contêiner | `docker compose up -d` |
| Instalação Moodle | Verificar `config.php` antes de executar o instalador |
| RDS | Repetir apenas a verificação de conectividade |

A verificação de instalação deverá considerar o arquivo `config.php` e sua validade. A mera existência de um arquivo incompleto não deverá ser interpretada como instalação concluída.

### 9.7 Templatefile e escaping

O script será processado pelo Terraform por meio de:

```hcl
templatefile("${path.module}/user_data.sh", local.user_data_vars)
```

As referências `${nome}` pertencem ao mecanismo `templatefile()`.

Variáveis que devem ser interpretadas pelo shell durante a execução precisam ser escapadas no template:

```bash
$${VAR}
```

O Terraform converterá essa expressão em `${VAR}` no script final.

Esse cuidado é necessário para variáveis de ambiente, parâmetros de shell e expressões utilizadas em loops.

### 9.8 Segurança do User Data

As credenciais fornecidas ao `templatefile()` podem ficar armazenadas no state e no atributo `user_data` da instância.

Marcar uma variável como `sensitive = true` não impede que seu valor seja armazenado nesses locais.

No contexto educacional, essa limitação deverá ser documentada. O state não pode ser versionado e o acesso à EC2 deve ser restrito.

Em uma arquitetura de produção, deve-se preferir recuperar segredos em tempo de execução por meio de um serviço apropriado, como AWS Secrets Manager ou SSM Parameter Store, com permissões mínimas.

## 10. Docker Environment

### 10.1 Estrutura

A estrutura esperada será:

```text
docker/
├── Dockerfile
├── docker-compose.yml
├── docker-compose.aws.yml
├── .env.example
├── install-moodle.sh
└── .env
```

O arquivo `.env` será criado localmente pelo aluno e não deverá ser versionado.

O arquivo `docker-compose.aws.yml` deverá executar somente o serviço Moodle, sem criar um contêiner PostgreSQL na EC2.

Os dois arquivos Compose deverão utilizar o mesmo Dockerfile e o mesmo script de instalação.

### 10.2 Dockerfile personalizado

O Dockerfile deverá continuar utilizando a imagem PHP 8.1 Apache e as extensões necessárias ao Moodle 4.1, conforme a estrutura existente no repositório.

Ele deverá:

- Instalar as dependências do sistema e extensões PHP necessárias.
- Obter e instalar os arquivos do Moodle 4.1.
- Preparar o diretório de dados.
- Copiar o script `install-moodle.sh` para a imagem.
- Definir permissões adequadas.
- Configurar o mecanismo de inicialização para executar o script antes do Apache.
- Manter o Apache em primeiro plano após a instalação ou verificação do Moodle.

O Dockerfile não deverá depender de variáveis de ambiente específicas de imagens Bitnami.

### 10.3 Ambiente local

O ambiente local deverá utilizar:

- PostgreSQL 15 em contêiner.
- Moodle construído a partir de `docker/Dockerfile`.
- Volume persistente para os dados PostgreSQL.
- Volume persistente para `/var/moodledata`.
- Porta `8080` do host direcionada à porta `80` do contêiner Moodle.

O Moodle deverá ser disponibilizado em:

```text
http://localhost:8080
```

### 10.4 Arquivo .env

O aluno deverá copiar:

```bash
cp docker/.env.example docker/.env
```

As credenciais de exemplo deverão ser substituídas por valores fortes.

O arquivo `.env` não poderá ser commitado.

### 10.5 Interpolação no Docker Compose

É necessário distinguir dois mecanismos.

**`env_file`**

A diretiva `env_file` disponibiliza variáveis dentro do ambiente do contêiner. Ela não fornece automaticamente valores para a interpolação do restante do YAML.

**Interpolação `${VAR}`**

A interpolação dos campos do YAML é realizada pelo Docker Compose durante a leitura do arquivo. O Compose utiliza as variáveis do ambiente do processo ou um arquivo de ambiente informado por `--env-file`.

A execução local deverá informar explicitamente o arquivo `.env`:

```bash
docker compose --env-file docker/.env -f docker/docker-compose.yml up -d --build
```

O Compose local deverá utilizar `.env` em `env_file`, e não `.env.example`.

### 10.6 Variáveis de ambiente

O serviço PostgreSQL deverá receber as variáveis `POSTGRES_DB`, `POSTGRES_USER` e `POSTGRES_PASSWORD`.

O serviço Moodle deverá receber as variáveis definidas no contrato da seção 4.4.

No ambiente local, o host do banco será `db` e a porta será `5432`.

No ambiente AWS, o host será o endpoint do RDS e a porta será `5432`.

As variáveis deverão ser passadas explicitamente ao contêiner. Não se deve presumir que o Dockerfile personalizado processe automaticamente variáveis de imagens de terceiros.

### 10.7 Persistência

O código da aplicação deverá permanecer na imagem Docker.

Não deverá ser utilizado um volume vazio montado em `/var/www/html`, pois isso pode ocultar os arquivos do Moodle que foram instalados durante a construção da imagem.

O diretório de dados deverá ser persistido em um volume dedicado:

```text
/var/moodledata
```

No ambiente local, o volume do PostgreSQL também deverá persistir os dados do banco.

Na AWS, o volume de dados do Moodle deverá sobreviver à recriação do contêiner. O banco continuará persistido no RDS.

### 10.8 Ambiente AWS

O arquivo `docker-compose.aws.yml` deverá conter somente o serviço Moodle.

Ele deverá:

- Construir a mesma imagem usando `docker/Dockerfile`.
- Expor a porta `80` do contêiner na porta `80` da EC2.
- Receber as variáveis de conexão do RDS.
- Receber os dados necessários à instalação do Moodle.
- Persistir `/var/moodledata`.
- Não declarar serviço PostgreSQL.
- Não montar volume sobre `/var/www/html`.

O `user_data.sh` deverá criar ou preparar o arquivo de ambiente AWS e executar esse Compose.

## 11. Workflow: terraform-plan.yml

### 11.1 Objetivo

O workflow atual é um stub e deverá ser substituído por uma implementação funcional.

Ele executará somente o planejamento Terraform, sem realizar `terraform apply`.

### 11.2 Configuração

| Atributo | Valor |
|---|---|
| Trigger | `workflow_dispatch` |
| Job | `terraform-plan` |
| Runner | `ubuntu-latest` |
| Diretório Terraform | `terraform/` |

### 11.3 Etapas

Todos os passos que utilizarem `run:` deverão possuir um campo `name:` não vazio.

| Etapa | Ação |
|---|---|
| Checkout | `actions/checkout@v4` |
| Credenciais AWS | `aws-actions/configure-aws-credentials@v4` |
| Terraform | `hashicorp/setup-terraform@v3` |
| Inicialização | `terraform init` |
| Planejamento | `terraform plan -out=tfplan` |

O workflow deverá configurar a região `us-east-1`.

### 11.4 Secrets AWS

Deverão ser configurados no GitHub:

- `AWS_ACCESS_KEY_ID`
- `AWS_SECRET_ACCESS_KEY`
- `AWS_SESSION_TOKEN`

O `AWS_SESSION_TOKEN` é obrigatório porque as credenciais do Learner Lab são temporárias.

As credenciais deverão ser atualizadas antes de cada execução quando expirarem.

### 11.5 Variáveis Terraform no CI

O runner não possui o arquivo local `terraform.tfvars`.

As variáveis obrigatórias deverão ser fornecidas por secrets com o prefixo `TF_VAR_`:

| Secret GitHub | Variável Terraform |
|---|---|
| `TF_VAR_db_username` | `db_username` |
| `TF_VAR_db_password` | `db_password` |
| `TF_VAR_ec2_public_key` | `ec2_public_key` |
| `TF_VAR_moodle_username` | `moodle_username` |
| `TF_VAR_moodle_password` | `moodle_password` |
| `TF_VAR_repository_url` | `repository_url` |
| `TF_VAR_repository_ref` | `repository_ref` |

O workflow deverá disponibilizar esses valores no ambiente da etapa de planejamento.

A chave pública SSH não é um segredo criptográfico, mas pode ser fornecida dessa maneira por conveniência.

As variáveis que possuem valores padrão não precisam ser cadastradas como secrets.

### 11.6 Limitações

O workflow:

- Não executa `terraform apply`.
- Não executa `terraform destroy`.
- Não deverá ser acionado por `push` ou `pull_request`, conforme o escopo definido.
- Não precisa publicar o arquivo `tfplan` como artefato.

O `terraform init` deverá ser executado normalmente. O uso de `-backend=false` é reservado ao workflow de validação que não precisa inicializar um backend remoto.

## 12. Architecture Document

O arquivo obrigatório é:

```text
docs/architecture-design.md
```

Ele deverá ser criado a partir de:

```text
docs/architecture-design-template.md
```

O template original deverá ser preservado.

O documento final deverá conter exatamente os seguintes títulos principais:

```markdown
## Visão Geral
## Diagrama de Arquitetura
## Decisões de Design
## Componentes
## Segurança
## Escalabilidade
## Custo Estimado
```

O conteúdo deverá refletir a implementação efetivamente realizada, não apenas a arquitetura planejada.

O diagrama deverá representar:

- VPC `10.0.0.0/16`.
- Subnet pública.
- Duas subnets privadas em Availability Zones distintas.
- Internet Gateway.
- Route Table pública.
- EC2 `t3.medium`.
- SG_EC2.
- RDS PostgreSQL 15 `db.t3.micro`.
- SG_RDS.
- DB Subnet Group.
- Fluxo Internet → EC2 → RDS.

A seção de custo deverá apresentar estimativas em USD por mês para EC2, RDS, armazenamento e transferência de dados, indicando as premissas utilizadas.

Deverá conter o link:

https://calculator.aws/

A ausência de `docs/architecture-design.md` é um critério eliminatório da atividade.

## 13. Security Design

### 13.1 Credenciais

| Informação | Armazenamento |
|---|---|
| Senhas Docker locais | `.env` ignorado pelo Git |
| Variáveis Terraform locais | `terraform.tfvars` ignorado pelo Git |
| Credenciais AWS | Secrets do GitHub ou variáveis de ambiente |
| Chave privada SSH | Arquivo local não versionado |
| State Terraform | Arquivo local ignorado pelo Git |
| Senhas do RDS e Moodle no CI | Secrets `TF_VAR_*` |

Nenhuma credencial real deverá aparecer em arquivos rastreados pelo Git.

### 13.2 Isolamento de rede

O banco de dados deverá ser protegido por três controles:

1. Subnets privadas sem rota direta para o Internet Gateway.
2. `publicly_accessible = false`.
3. SG_RDS permitindo a porta 5432 somente a partir do SG_EC2.

A EC2 poderá receber HTTP público na porta 80.

A porta SSH 22 deverá ser restringida ao CIDR configurado.

### 13.3 Variáveis sensíveis

Deverão utilizar `sensitive = true`:

- `db_username`
- `db_password`
- `moodle_password`

A chave pública SSH não precisa ser sensível.

A marcação `sensitive` oculta valores em determinadas saídas do Terraform, mas não remove esses valores do state nem de atributos de recursos.

### 13.4 Restrições do Learner Lab

Não criar:

- `aws_iam_role`
- `aws_iam_role_policy`
- `aws_iam_user`
- `aws_iam_instance_profile`
- Recursos `aws_route53_*`
- Recursos `aws_acm_*`
- Recursos `aws_cloudfront_*`

O instance profile `LabRole` deverá ser consultado por data source.

### 13.5 Gitignore

Deverão permanecer ignorados:

- `.env` e arquivos de ambiente reais.
- `*.tfvars`.
- `terraform.tfstate`.
- `terraform.tfstate.backup`.
- `*.pem`.
- `*.key`.
- `id_rsa`.

O arquivo `.env.example` deverá permanecer versionado, sem credenciais reais.

## 14. Error Handling

| Falha | Impacto | Tratamento |
|---|---|---|
| Credenciais AWS expiradas | Terraform não consegue acessar a AWS | Atualizar credenciais do Learner Lab |
| RDS ainda indisponível | Moodle não consegue conectar ao banco | Aguardar conectividade TCP com limite de tentativas |
| SG_RDS incorreto | EC2 não consegue acessar PostgreSQL | Verificar regra de entrada e SG_EC2 |
| Docker incompatível | EC2 não consegue executar a aplicação | Verificar versão instalada e instalar versão compatível |
| Docker Compose ausente | Compose não pode iniciar Moodle | Instalar plugin v2 e validar versão |
| Repositório indisponível | EC2 não consegue obter Dockerfile e scripts | Verificar URL, branch, conectividade e autenticação |
| Instalação Moodle falha | Aplicação não fica disponível | Registrar saída do instalador e verificar parâmetros |
| Moodle já instalado | Nova instalação poderia sobrescrever configuração | Verificar `config.php` antes de instalar |
| Secret ausente no GitHub | `terraform plan` falha por variável obrigatória | Configurar secrets necessários |
| Arquitetura ausente | Desclassificação da entrega | Criar `docs/architecture-design.md` |

Os logs do Docker e do cloud-init deverão permitir identificar falhas sem imprimir senhas ou outros segredos.

## 15. Testing Strategy

Os testes automatizados existentes utilizam verificações estáticas do repositório. Eles não substituem a validação de execução do Docker, do Moodle ou da infraestrutura AWS.

### 15.1 Testes automatizados

Executar na raiz do repositório:

```bash
pip install pytest hypothesis pyyaml
pytest tests/ -v
```

### 15.2 Cobertura

| Arquivo de teste | Validação |
|---|---|
| `test_terraform_module_structure.py` | Estrutura dos três módulos Terraform |
| `test_compose_no_hardcoded_creds.py` | Ausência de credenciais literais nos campos avaliados do Compose |
| `test_todo_comments.py` | Presença dos comentários TODO nos arquivos abrangidos |
| `test_workflow_step_comments.py` | Nome em todos os steps com `run:` |
| `test_architecture_template_sections.py` | Títulos obrigatórios no template de arquitetura |
| `test_docs_exist.py` | Existência dos documentos obrigatórios |
| `test_dockerfile_extensions.py` | Extensões PHP exigidas no Dockerfile |
| `test_gitignore_patterns.py` | Proteção dos arquivos sensíveis pelo Gitignore |
| `test_health_check.py` | Estrutura e comportamento esperado do health check |

### 15.3 Limitações dos testes

Os testes estáticos não garantem:

- Que o Dockerfile constrói corretamente a imagem.
- Que o Moodle instala corretamente.
- Que os volumes persistem os dados esperados.
- Que o Moodle consegue acessar o PostgreSQL.
- Que a EC2 consegue obter o código-fonte.
- Que o RDS aceita conexões da EC2.
- Que a infraestrutura pode ser criada no Learner Lab.

Esses pontos deverão ser validados separadamente.

### 15.4 Validação Docker local

A validação local deverá seguir esta sequência:

1. Copiar `.env.example` para `.env`.
2. Substituir as credenciais de exemplo.
3. Garantir que o Compose utiliza o arquivo `.env`.
4. Validar a configuração:

```bash
docker compose --env-file docker/.env -f docker/docker-compose.yml config
```

5. Construir e iniciar os serviços:

```bash
docker compose --env-file docker/.env -f docker/docker-compose.yml up -d --build
```

6. Verificar os contêineres:

```bash
docker compose --env-file docker/.env -f docker/docker-compose.yml ps
```

7. Verificar os logs:

```bash
docker compose --env-file docker/.env -f docker/docker-compose.yml logs
```

8. Acessar `http://localhost:8080`.
9. Executar o health check.
10. Reiniciar os contêineres e confirmar que a instalação e os dados permanecem disponíveis.

## 16. Design Decisions and Rationale

| Decisão | Escolha | Justificativa |
|---|---|---|
| Região AWS | `us-east-1` | Região definida para a atividade |
| EC2 | `t3.medium` | Capacidade adequada ao ambiente educacional conforme arquitetura do repositório |
| Sistema operacional | Amazon Linux 2023 | Compatível com o ambiente e instalação via `dnf` |
| Banco | RDS PostgreSQL 15 | Banco gerenciado e compatível com o ambiente local |
| Classe RDS | `db.t3.micro` | Configuração econômica para o desafio |
| Subnets privadas | Duas AZs | Exigência do DB Subnet Group |
| RDS Single-AZ | Uma instância | Mantém o ambiente educacional simples |
| Dockerfile compartilhado | Imagem personalizada do repositório | Mantém consistência entre ambiente local e AWS |
| Script de instalação compartilhado | Mesmo processo nos dois ambientes | Evita divergência de configuração e instalação |
| Banco local | PostgreSQL em contêiner | Facilita desenvolvimento e testes |
| Banco AWS | Amazon RDS | Separa aplicação e persistência |
| Dados Moodle | Volume dedicado | Preserva arquivos enviados e dados da aplicação |
| Código Moodle | Mantido na imagem | Evita ocultar arquivos por montagem de volume |
| Backend Terraform | Local | Menor complexidade para o desafio |
| HTTPS | Fora do escopo | Restrições e escopo educacional |
| DNS próprio | Fora do escopo | Utilização do DNS público atribuído à EC2 |
| IAM | `LabRole` existente | Respeita as permissões do Learner Lab |
| Snapshot final | `skip_final_snapshot = true` | Simplifica o ciclo de vida do ambiente educacional |

## 17. Risks and Mitigations

| Risco | Impacto | Mitigação |
|---|---|---|
| Expiração das credenciais do Learner Lab | Falha na execução Terraform | Atualizar credenciais antes da execução |
| Imagem Docker não construída | Moodle não inicia | Garantir checkout do repositório e build antes da inicialização |
| Instalação executada mais de uma vez | Risco de sobrescrever configuração | Verificar `config.php` e tornar o script idempotente |
| Volume montado sobre o código da aplicação | Arquivos do Moodle ficam ocultos | Persistir somente os dados necessários |
| Credenciais no `user_data` | Exposição por state e metadados da instância | Restringir acesso, não versionar state e documentar limitação |
| Credenciais no state | Exposição de dados sensíveis | Manter state protegido e fora do Git |
| Imagem desatualizada | Riscos de segurança e compatibilidade | Manter dependências e imagem atualizadas |
| Repositório privado inacessível | Falha no bootstrap da EC2 | Configurar autenticação segura ou utilizar repositório acessível |
| SSH aberto ao mundo | Tentativas de acesso indevidas | Restringir `ssh_allowed_cidr` ao IP do aluno |
| Script de instalação incompatível | Moodle não inicia | Validar os argumentos contra o instalador CLI da versão utilizada |
| Variáveis de ambiente inconsistentes | Instalação recebe dados incorretos | Utilizar o contrato único de variáveis definido neste documento |

## 18. Absolute Restrictions

A implementação não deverá:

- Criar recursos IAM proibidos pelo Learner Lab.
- Criar Route 53, ACM ou CloudFront.
- Expor o RDS publicamente.
- Liberar PostgreSQL para `0.0.0.0/0`.
- Versionar credenciais ou chaves privadas.
- Executar `terraform apply` pelo workflow de planejamento.
- Executar novamente a instalação Moodle quando já houver uma instalação válida.
- Utilizar uma imagem Moodle diferente entre ambiente local e AWS.
- Utilizar imagem Bitnami como substituta do Dockerfile personalizado.
- Montar um volume vazio sobre `/var/www/html` de forma que o código da imagem seja ocultado.
- Iniciar o Apache antes da verificação e instalação do Moodle.
- Executar o instalador CLI sem validar os parâmetros obrigatórios.
- Imprimir senhas nos logs de inicialização.

## 19. Implementation Order

A implementação deverá seguir esta ordem para reduzir incompatibilidades:

1. Revisar e ajustar o Dockerfile para incorporar o script compartilhado e iniciar o Apache corretamente.
2. Corrigir o Compose local, removendo a montagem sobre `/var/www/html` e utilizando `.env`.
3. Implementar o script compartilhado de instalação Moodle.
4. Implementar o Compose específico para AWS, sem serviço PostgreSQL local.
5. Validar a instalação e persistência localmente.
6. Implementar o módulo `networking`.
7. Implementar o módulo `database`.
8. Implementar o módulo `compute`.
9. Implementar `user_data.sh`, garantindo que ele obtenha os arquivos necessários e utilize o mesmo processo de instalação local.
10. Conectar os módulos no root Terraform.
11. Implementar o workflow `terraform-plan.yml`.
12. Criar `docs/architecture-design.md` com a arquitetura efetivamente implementada.
13. Executar os testes estáticos e as validações finais.

A infraestrutura AWS somente deverá ser provisionada após a validação do plano Terraform e a autorização explícita para executar o provisionamento.

---

**Resultado esperado:** uma aplicação Moodle construída a partir de uma única imagem Docker personalizada, instalada por um único processo compartilhado, executando localmente com PostgreSQL em contêiner e na AWS com PostgreSQL RDS privado, com infraestrutura provisionada por módulos Terraform e respeitando as restrições do AWS Academy Learner Lab.