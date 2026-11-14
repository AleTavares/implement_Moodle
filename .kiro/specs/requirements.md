# Requisitos — Moodle Docker AWS Challenge

Formato EARS (Easy Approach to Requirements Syntax).  
Categorias: **Ubíquo** (sem condição), **Orientado a evento** (When…, the system shall…), **Orientado a estado** (While…, the system shall…), **Opcional** (Where…, the system shall…).

---

## 1. Ambiente Docker local

**REQ-1.1 (Ubíquo)**  
O repositório deve conter o arquivo `docker/docker-compose.yml` sintaticamente válido que orquestre os serviços `moodle` e `db`.

**REQ-1.2 (Orientado a evento)**  
Quando o operador executar `docker compose up -d` a partir do diretório `docker/`, o sistema deve iniciar os contêineres `moodle` e `db` com estado `running` em até 5 minutos, sem intervenção manual adicional além de copiar o `.env.example` para `.env`.

**REQ-1.3 (Orientado a evento)**  
Quando os contêineres estiverem em execução, o sistema deve responder com HTTP 200 em `http://localhost:8080` e conter a string `Moodle` no corpo da resposta.

**REQ-1.4 (Orientado a evento)**  
Quando o operador executar `docker compose restart` seguido de nova verificação, os dados inseridos antes do reinício devem persistir nos volumes nomeados `db_data`, `moodle_data` e `moodle_www`.

**REQ-1.5 (Ubíquo)**  
O serviço `db` deve usar a imagem `postgres:15` e o serviço `moodle` deve usar `php:8.1-apache` como base do `Dockerfile`, instalando as extensões PHP obrigatórias para o Moodle 4.1+: `mbstring`, `curl`, `zip`, `simplexml`, `intl`, `pdo_pgsql`, `gd`, `opcache` e `sodium`.

**REQ-1.6 (Orientado a estado)**  
Enquanto o serviço `db` não satisfizer seu healthcheck (`pg_isready`), o serviço `moodle` não deve iniciar (cláusula `depends_on: condition: service_healthy`).

**REQ-1.7 (Orientado a evento)**  
Quando o operador executar `./scripts/health-check.sh http://localhost:8080`, o script deve retornar exit 0 com as três verificações aprovadas: HTTP 200 na raiz, HTTP 200 em `/login/index.php` e presença de `Moodle` no corpo.

---

## 2. Infraestrutura Terraform — estrutura e versões

**REQ-2.1 (Ubíquo)**  
O arquivo `terraform/versions.tf` deve declarar `required_version = ">= 1.5"` e o provider AWS com `source = "hashicorp/aws"` e `version = "~> 5.0"`.

**REQ-2.2 (Ubíquo)**  
A estrutura de diretórios `terraform/` deve conter, no mínimo: `main.tf`, `variables.tf`, `outputs.tf`, `versions.tf`, `terraform.tfvars.example` e os três subdiretórios `modules/networking/`, `modules/compute/` e `modules/database/`.

**REQ-2.3 (Ubíquo)**  
Cada módulo (`networking`, `compute`, `database`) deve conter os arquivos `main.tf`, `variables.tf` e `outputs.tf`.

**REQ-2.4 (Orientado a evento)**  
Quando o operador executar `terraform validate` no diretório `terraform/`, o comando deve retornar exit 0 sem nenhum erro de sintaxe ou referência.

**REQ-2.5 (Orientado a evento)**  
Quando o operador executar `terraform plan` com credenciais válidas do AWS Learn Lab, o plano deve listar recursos a criar sem nenhum erro de permissão originado de tipos de recurso proibidos.

**REQ-2.6 (Ubíquo)**  
O código Terraform deve passar em `terraform fmt -check -recursive` sem diferenças de formatação.

---

## 3. Módulo networking

**REQ-3.1 (Ubíquo)**  
O módulo `networking` deve provisionar uma VPC com CIDR `10.0.0.0/16`, `enable_dns_hostnames = true` e `enable_dns_support = true` na região `us-east-1`.

**REQ-3.2 (Ubíquo)**  
O módulo `networking` deve provisionar uma subnet pública (`10.0.1.0/24`, `us-east-1a`, `map_public_ip_on_launch = true`), uma subnet privada AZ-A (`10.0.2.0/24`, `us-east-1a`) e uma subnet privada AZ-B (`10.0.3.0/24`, `us-east-1b`).

**REQ-3.3 (Ubíquo)**  
O módulo `networking` deve provisionar um Internet Gateway associado à VPC e uma Route Table pública com rota `0.0.0.0/0 → IGW`, associada à subnet pública.

**REQ-3.4 (Ubíquo)**  
O módulo `networking` deve provisionar um Security Group para a EC2 que permita ingresso TCP na porta 80 de `0.0.0.0/0`, ingresso TCP na porta 22 de um CIDR configurável via variável `ssh_allowed_cidr`, e egresso irrestrito.

**REQ-3.5 (Ubíquo)**  
O módulo `networking` deve provisionar um Security Group para o RDS que permita ingresso TCP na porta 5432 exclusivamente originado do Security Group da EC2, usando `source_security_group_id`. Nenhuma regra de ingresso para a porta 5432 deve usar `cidr_blocks`.

**REQ-3.6 (Ubíquo)**  
O módulo `networking` deve exportar os outputs: `vpc_id`, `public_subnet_id`, `private_subnet_ids` (lista com as duas subnets privadas), `ec2_security_group_id` e `rds_security_group_id`.

---

## 4. Módulo compute

**REQ-4.1 (Ubíquo)**  
O módulo `compute` deve provisionar uma instância EC2 do tipo `t3.medium` usando a AMI mais recente do Amazon Linux 2023 na subnet pública.

**REQ-4.2 (Ubíquo)**  
O módulo `compute` deve referenciar o instance profile `LabRole` exclusivamente via `data "aws_iam_instance_profile" "lab_role" { name = "LabRole" }`. Nenhum bloco `resource "aws_iam_role"`, `resource "aws_iam_role_policy"` ou `resource "aws_iam_instance_profile"` deve existir em qualquer módulo.

**REQ-4.3 (Ubíquo)**  
O módulo `compute` deve provisionar um `aws_key_pair` usando a chave pública fornecida pela variável `ec2_public_key` e associá-lo à instância EC2.

**REQ-4.4 (Ubíquo)**  
O módulo `compute` deve injetar o script `user_data.sh` na instância via `templatefile()`, passando as variáveis de conexão ao RDS (`db_host`, `db_port`, `db_name`, `db_user`, `db_password`).

**REQ-4.5 (Orientado a evento)**  
Quando a instância EC2 inicializar pela primeira vez, o `user_data.sh` deve instalar o Docker Engine 24+, o Docker Compose v2 como plugin, habilitar e iniciar o serviço Docker via `systemctl`, criar o arquivo `.env` com as variáveis do RDS em `/opt/moodle/` e executar `docker compose up -d`, de modo que o Moodle fique acessível na porta 80 da EC2 após a conclusão do boot.

**REQ-4.6 (Ubíquo)**  
O módulo `compute` deve exportar os outputs: `ec2_public_dns` e `ec2_instance_id`.

---

## 5. Módulo database

**REQ-5.1 (Ubíquo)**  
O módulo `database` deve provisionar um `aws_db_subnet_group` cobrindo as duas subnets privadas (AZ-A e AZ-B) passadas como variável `private_subnet_ids`.

**REQ-5.2 (Ubíquo)**  
O módulo `database` deve provisionar uma instância `aws_db_instance` com `engine = "postgres"`, `engine_version = "15"`, `instance_class = "db.t3.micro"`, `allocated_storage = 20`, `publicly_accessible = false` e `skip_final_snapshot = true`.

**REQ-5.3 (Ubíquo)**  
O módulo `database` deve associar ao RDS o Security Group fornecido pela variável `rds_security_group_id`, proveniente do módulo `networking`.

**REQ-5.4 (Ubíquo)**  
As variáveis `db_username` e `db_password` do módulo `database` devem ser declaradas com `sensitive = true`.

**REQ-5.5 (Ubíquo)**  
O módulo `database` deve exportar os outputs: `rds_endpoint` e `rds_port`.

---

## 6. Segurança e boas práticas

**REQ-6.1 (Ubíquo)**  
Nenhum arquivo rastreado pelo Git deve conter senhas, tokens de sessão ou access keys AWS em texto literal. Arquivos `.env`, `*.tfvars`, `*.pem` e `*.key` devem estar cobertos pelo `.gitignore`.

**REQ-6.2 (Ubíquo)**  
Toda variável Terraform que carregue dado secreto (senha de banco, usuário de banco) deve ser declarada com `sensitive = true`.

**REQ-6.3 (Ubíquo)**  
Nenhum bloco `resource` dos tipos `aws_iam_role`, `aws_iam_role_policy`, `aws_iam_instance_profile`, `aws_iam_user`, `aws_route53_*`, `aws_acm_*` ou `aws_cloudfront_*` deve existir em nenhum arquivo `.tf` do projeto.

**REQ-6.4 (Ubíquo)**  
A instância RDS deve ter `publicly_accessible = false`.

**REQ-6.5 (Ubíquo)**  
A variável `ssh_allowed_cidr` deve ter valor padrão diferente de `0.0.0.0/0` no `terraform.tfvars.example`; se usada com `0.0.0.0/0`, o código deve conter comentário de aviso explícito.

---

## 7. Documento de arquitetura

**REQ-7.1 (Ubíquo)**  
O arquivo `docs/architecture-design.md` deve existir no repositório entregue; sua ausência causa desclassificação automática independentemente da pontuação nas demais categorias.

**REQ-7.2 (Ubíquo)**  
O arquivo `docs/architecture-design.md` deve conter as seções com exatamente os títulos: `## Visão Geral`, `## Diagrama de Arquitetura`, `## Decisões de Design`, `## Componentes`, `## Segurança`, `## Escalabilidade` e `## Custo Estimado`, além das subseções de Componentes: `### VPC`, `### Subnets`, `### Internet Gateway e Route Table`, `### Security Group — EC2`, `### Security Group — RDS`, `### Instância EC2` e `### RDS PostgreSQL`.

**REQ-7.3 (Ubíquo)**  
O arquivo `docs/architecture-design.md` não deve conter nenhuma ocorrência de `<!-- TODO`.

**REQ-7.4 (Ubíquo)**  
A seção `## Diagrama de Arquitetura` deve incluir um diagrama que cubra, no mínimo: VPC com CIDR, subnets pública e privadas, Internet Gateway, Route Table, EC2, RDS, Security Groups e o fluxo Internet → IGW → EC2 → RDS.

**REQ-7.5 (Ubíquo)**  
A seção `## Custo Estimado` deve conter valores numéricos em USD/mês para EC2 `t3.medium`, RDS `db.t3.micro` e armazenamento EBS, e um link para a estimativa gerada na AWS Pricing Calculator.

---

## 8. Workflow terraform-plan.yml

**REQ-8.1 (Ubíquo)**  
O arquivo `.github/workflows/terraform-plan.yml` deve declarar `on: workflow_dispatch` como gatilho, com um input opcional `terraform_dir` com default `terraform`.

**REQ-8.2 (Ubíquo)**  
O workflow deve conter os steps: checkout do repositório (`actions/checkout@v4`), configuração de credenciais AWS (`aws-actions/configure-aws-credentials@v4`) consumindo os secrets `AWS_ACCESS_KEY_ID`, `AWS_SECRET_ACCESS_KEY` e `AWS_SESSION_TOKEN`, instalação do Terraform CLI (`hashicorp/setup-terraform@v3`), `terraform init -backend=false` e `terraform plan`.

**REQ-8.3 (Orientado a evento)**  
Quando o operador acionar o workflow via `workflow_dispatch` com secrets válidos, o job deve completar com exit 0 após o `terraform plan`.

**REQ-8.4 (Ubíquo)**  
O workflow não deve conter o bloco `if: false` nem o job `placeholder` do stub original.

---

## 9. Outputs raiz do Terraform

**REQ-9.1 (Ubíquo)**  
O arquivo `terraform/outputs.tf` deve exportar, no mínimo: `ec2_public_dns` (do módulo compute), `rds_endpoint` (do módulo database) e `vpc_id` (do módulo networking).

**REQ-9.2 (Orientado a evento)**  
Quando o operador executar `terraform output ec2_public_dns` após um `apply` bem-sucedido, o comando deve retornar o DNS público da instância EC2 no formato `ec2-X-X-X-X.compute-1.amazonaws.com`.
