# Design de Arquitetura — Moodle na AWS

Documento da solução entregue no desafio Moodle Docker AWS. Todos os valores citados vêm do código do repositório (`terraform/`, `docker/`, `.github/workflows/`). Spec: `.kiro/specs/docs-arquitetura/`.

---

## Visão Geral

A infraestrutura publica o Moodle 4.1 na AWS, dentro da conta do AWS Learn Lab (região `us-east-1`), e é inteiramente provisionada com Terraform. Um único `terraform apply` cria 13 recursos, organizados em três módulos: `networking` (VPC, subnets, Internet Gateway, route table e security groups), `database` (RDS PostgreSQL 15 e seu subnet group) e `compute` (EC2, key pair e script de boot). Ao final, o output `ec2_public_dns` dá o endereço do Moodle: `http://<ec2_public_dns>`.

O Moodle roda em um contêiner Docker na EC2 (`t3.medium`, Amazon Linux 2023), na subnet pública. No primeiro boot, o `user_data.sh` instala o Docker e os plugins Compose v2 e buildx, grava em `/opt/moodle/` o `Dockerfile` e o `docker-compose.prod.yml` do repositório e um `.env` com os dados do RDS, constrói a imagem (`php:8.1-apache` com as extensões PHP do Moodle) e sobe o contêiner na porta 80. Em seguida, espera o RDS aceitar conexões e executa o instalador de linha de comando do Moodle (`admin/cli/install.php`), que cria as tabelas no banco e o usuário administrador.

O banco é um RDS PostgreSQL 15 (`db.t3.micro`) em subnets privadas, sem IP público. Ele só aceita conexões na porta 5432 vindas do security group da EC2, e o Moodle o acessa pelo endereço interno da VPC (`aws_db_instance.address`).

As decisões de alto nível foram: (1) **banco isolado** da internet e gerenciado pela AWS, em vez de um contêiner de banco na EC2; (2) **tudo como código**: rede, servidor, banco, instalação do Moodle e até este diagrama; não há passo manual depois do `apply`; (3) **respeitar as restrições do Learn Lab**: sem criar IAM, sem HTTPS/Route 53, credenciais temporárias; e (4) **mesma imagem Docker** no ambiente local e na AWS.

## Diagrama de Arquitetura

![Diagrama de arquitetura](img/arquitetura.png)

Fluxo de uma requisição: o navegador do usuário envia HTTP para a porta 80 do DNS público da EC2. O tráfego entra na VPC pelo Internet Gateway, segue a route table pública (`0.0.0.0/0 → IGW`) até a subnet `10.0.1.0/24` e passa pelo security group da EC2 até o Apache dentro do contêiner do Moodle. Para montar a página, o PHP consulta o RDS na porta 5432 pela rede interna da VPC; o security group do RDS só aceita essa conexão porque ela vem do security group da EC2.

A imagem é gerada por código: `docs/diagrams/arquitetura.py` (biblioteca Python `diagrams`, ícones oficiais da AWS). O cabeçalho do script explica como regenerá-la.

## Decisões de Design

| Componente | Escolha | Justificativa |
|---|---|---|
| Tipo de instância EC2 | `t3.medium` | 2 vCPU e 4 GiB de RAM. O boot compila extensões PHP no build da imagem, e o Apache + PHP do Moodle precisam de memória para vários processos; com 1–2 GiB o build e as primeiras páginas ficam no limite. É uma instância *burstable* (acumula créditos de CPU quando ociosa), adequada para o uso baixo de um ambiente de estudo, e é permitida no Learn Lab. Fica na variável `ec2_instance_type` (default `t3.medium`) para trocar sem editar o módulo. |
| Engine do banco de dados | RDS PostgreSQL 15 | É o mesmo engine do `docker-compose.yml` local, então a imagem, a extensão `pdo_pgsql` e o instalador funcionam igual nos dois ambientes. Sendo RDS (gerenciado), a AWS cuida de patches e backups; um contêiner de banco na EC2 perderia os dados se a instância fosse recriada. |
| Classe da instância RDS | `db.t3.micro` | Uma das menores classes que rodam PostgreSQL 15 (2 vCPU *burstable*, 1 GiB). Suficiente para poucos usuários simultâneos e com o menor custo por hora; disponível no Learn Lab. |
| AMI da EC2 | Amazon Linux 2023 | Buscada pelo `data "aws_ami"` (`most_recent`, owner `amazon`, nome `al2023-ami-2023.*-x86_64`): cada instância nova sai com os patches mais recentes, sem ID fixo que muda entre regiões e envelhece. O Docker Engine está no repositório `dnf` oficial, e a AMI já vem preparada para IMDSv2. |
| Topologia de rede | 1 subnet pública + 2 privadas | A EC2 precisa de IP público e rota para o Internet Gateway (HTTP e SSH). O RDS fica em subnets sem rota para a internet. O DB subnet group exige subnets em **pelo menos duas AZs**, mesmo com `multi_az = false`; por isso há `10.0.2.0/24` em `us-east-1a` e `10.0.3.0/24` em `us-east-1b`. |
| Acesso IAM na EC2 | `LabInstanceProfile` via data source | O Learn Lab proíbe criar IAM: `aws_iam_role` ou `aws_iam_instance_profile` dariam `AccessDenied` no `apply`. O `data "aws_iam_instance_profile"` apenas lê o profile que o Lab já fornece, que entrega a `LabRole` à EC2. |
| Entrega dos arquivos à EC2 | `Dockerfile` e `docker-compose.prod.yml` embutidos no `user_data` via `templatefile()` | O repositório é privado: clonar exigiria um token de acesso dentro do `user_data`, visível no console. O Terraform lê os dois arquivos com `file()` e o script os grava em `/opt/moodle/`. Um `replace(…, "\r", "")` remove finais de linha CRLF caso o checkout tenha sido feito no Windows. |
| Instalação do Moodle | `install.php --non-interactive` automático e idempotente | Nenhum passo manual no navegador. Roda como `www-data` dentro do contêiner e **só se `config.php` não existir**; o volume `moodle_html` guarda o `config.php`, então um reinício não reinstala. Antes, o script espera o RDS aceitar conexões na 5432 (até 60 × 10 s = 10 min), porque o RDS costuma ficar pronto depois da EC2. |
| Metadados da instância | IMDSv2 obrigatório (`http_tokens = "required"`) | Sem um token obtido por `PUT`, o endpoint de metadados não responde. Isso bloqueia o roubo das credenciais da instância por SSRF (uma requisição forjada que a aplicação faz para `169.254.169.254`). O próprio script usa token para ler o `public-hostname`, que vira o `wwwroot` do Moodle. |
| Tamanho do `user_data` | `user_data_base64 = base64gzip(...)` | O `user_data` carrega o Dockerfile e o compose inteiros; comprimido com gzip, fica bem abaixo do limite de 16 KB da AWS. O cloud-init descompacta sozinho. Com `user_data_replace_on_change = true`, mudar o script recria a instância, porque o `user_data` só roda no primeiro boot. |
| Plugins do Docker | Compose `v2.40.3` e buildx `v0.39.1` dos releases oficiais | O pacote `docker` do AL2023 não traz o plugin Compose, e `docker compose build` exige o buildx. Os binários são baixados do GitHub da Docker para `/usr/local/lib/docker/cli-plugins/`, com versões fixas para o boot ser reproduzível. |
| Disco raiz da EC2 | 20 GB `gp3` | Os 8 GB padrão da AMI não comportam com folga o Docker, as camadas da imagem do Moodle e os volumes. `gp3` tem desempenho base (3.000 IOPS) melhor que `gp2` com preço menor por GB. |
| Compose de produção | `docker-compose.prod.yml` só com o serviço `moodle` | O banco é o RDS, então não há serviço `db`. Porta `80:80`, `env_file: .env` e volumes nomeados (`moodle_html`, `moodle_data`). O `docker-compose.yml` local (Moodle + PostgreSQL) continua intacto, e os dois ambientes são independentes. |
| Workflow de plan | `terraform-plan.yml` só com `workflow_dispatch`; tfplan nunca vira artifact | As credenciais do Lab expiram em ~4 h: um plan automático em cada push falharia com token expirado. O arquivo `tfplan` guarda as variáveis, inclusive as senhas, em texto puro; como artifact, qualquer pessoa com leitura no repositório poderia baixá-lo. Ele existe só dentro do runner, destruído ao fim do job. |
| Lint do Dockerfile | hadolint `--failure-threshold warning --ignore DL3008` | O CI falha em avisos de nível *warning* ou maior, não só em erros. A regra DL3008 (fixar a versão de cada pacote `apt`) é ignorada porque versões fixas quebram o build quando o Debian remove a versão antiga do repositório. A DL3059 (nível *info*) continua aparecendo no log, sem bloquear. |

## Componentes

Os 13 recursos são criados por três módulos chamados em `terraform/main.tf`. Os nomes usam o prefixo `var.project_name`.

### VPC

- **Recurso:** `aws_vpc.main` (módulo `networking`), tag `Name = <project_name>-vpc`.
- **Configuração:** CIDR `10.0.0.0/16`, região `us-east-1`, `enable_dns_hostnames = true`.
- **Papel:** rede isolada que contém todos os recursos. O DNS hostnames habilitado faz a EC2 receber um nome público (`ec2-…compute-1.amazonaws.com`), usado como endereço do Moodle e como `wwwroot`.

### Subnets

| Recurso | Tipo | CIDR | AZ | Hospeda |
|---|---|---|---|---|
| `aws_subnet.public` | pública (`map_public_ip_on_launch = true`) | `10.0.1.0/24` | `us-east-1a` | EC2 do Moodle |
| `aws_subnet.private_a` | privada | `10.0.2.0/24` | `us-east-1a` | RDS (via subnet group) |
| `aws_subnet.private_b` | privada | `10.0.3.0/24` | `us-east-1b` | RDS (via subnet group; segunda AZ exigida) |

### Internet Gateway e Route Table

- **`aws_internet_gateway.main`:** anexado à VPC; é a porta de entrada e saída da internet.
- **`aws_route_table.public`:** rota `0.0.0.0/0 → Internet Gateway` (além da rota local `10.0.0.0/16`, automática).
- **`aws_route_table_association.public`:** associa a route table à subnet pública.
- As subnets privadas não têm associação explícita: usam a route table principal da VPC, que só tem a rota local. Por isso nada nelas é alcançável pela internet.

### Security Group — EC2

`aws_security_group.ec2` (`<project_name>-ec2-sg`):

| Direção | Protocolo/porta | Origem/destino | Motivo |
|---|---|---|---|
| Entrada | TCP 80 | `0.0.0.0/0` | acesso público ao Moodle por HTTP (o Lab não permite HTTPS/ACM) |
| Entrada | TCP 22 | `var.ssh_allowed_cidr` (IP do aluno com `/32`) | SSH só para administração, a partir de um único IP |
| Saída | todos | `0.0.0.0/0` | instalar pacotes (`dnf`), baixar plugins, imagem base e Moodle, e falar com o RDS |

### Security Group — RDS

`aws_security_group.rds` (`<project_name>-rds-sg`):

| Direção | Protocolo/porta | Origem | Motivo |
|---|---|---|---|
| Entrada | TCP 5432 | **security group da EC2** (`security_groups = [aws_security_group.ec2.id]`) | só a instância do Moodle pode abrir conexão com o banco |

A origem é uma referência ao security group, não um CIDR: a regra continua valendo se o IP da EC2 mudar, e nenhuma outra máquina da subnet pública é autorizada. Não há regras de saída declaradas; o RDS só responde às conexões que recebe.

### Instância EC2

`aws_instance.moodle` (módulo `compute`), tag `<project_name>-ec2`:

- **Tipo:** `var.ec2_instance_type` = `t3.medium`.
- **AMI:** `data.aws_ami.al2023` (Amazon Linux 2023 x86_64 mais recente).
- **Rede:** subnet pública `10.0.1.0/24`, security group da EC2, IP público automático.
- **Acesso:** key pair `aws_key_pair.moodle`; instance profile `LabInstanceProfile`.
- **Metadados:** `http_endpoint = "enabled"`, `http_tokens = "required"` (IMDSv2).
- **Disco raiz:** 20 GB `gp3`.
- **`user_data`:** `templatefile("user_data.sh", …)` comprimido com `base64gzip`; `user_data_replace_on_change = true`.

O que o `user_data.sh` executa no primeiro boot (log em `/var/log/user-data.log`, com `set -euo pipefail` para parar no primeiro erro):

1. `dnf install -y docker` e `systemctl enable --now docker`.
2. Baixa os plugins Compose `v2.40.3` e buildx `v0.39.1` para `/usr/local/lib/docker/cli-plugins/`.
3. Grava `/opt/moodle/Dockerfile`, `/opt/moodle/docker-compose.yml` (o conteúdo de `docker-compose.prod.yml`) e `/opt/moodle/.env` (host, porta, nome, usuário e senha do RDS e senha do admin), com `chmod 600` no `.env`.
4. Lê o DNS público da instância pelo IMDSv2 e acrescenta `MOODLE_WWWROOT=http://<dns>` ao `.env`.
5. `docker compose up -d --build`: constrói a imagem e sobe o contêiner na porta 80.
6. Espera o RDS aceitar conexões na porta 5432 (até 10 min).
7. Se não existir `config.php`, roda `php admin/cli/install.php --non-interactive --agree-license --lang=en` como `www-data` no contêiner, com `--dbtype=pgsql` e os dados do RDS.

### RDS PostgreSQL

`aws_db_instance.moodle` (módulo `database`), identificador `<project_name>-db`:

| Configuração | Valor |
|---|---|
| Engine / versão | `postgres` / `15` |
| Classe | `db.t3.micro` |
| Armazenamento | 20 GB `gp2` |
| `publicly_accessible` | `false` |
| `multi_az` | `false` |
| `skip_final_snapshot` | `true` (permite `terraform destroy` sem snapshot ao fim de cada sessão do Lab) |
| Subnet group | `aws_db_subnet_group.main` |
| Security group | SG do RDS |
| Credenciais / banco | `var.db_username`, `var.db_password`, `var.db_name` |

O Moodle usa `aws_db_instance.address` (só o hostname, sem `:5432`) como host do banco; a porta vai separada (`rds_port`). O output raiz `rds_endpoint` expõe esse hostname.

### DB Subnet Group

`aws_db_subnet_group.main` (`<project_name>-db-subnet-group`) reúne as subnets privadas `10.0.2.0/24` (`us-east-1a`) e `10.0.3.0/24` (`us-east-1b`). A AWS exige pelo menos duas AZs no grupo; o RDS Single-AZ fica em uma delas, e a outra já está pronta para um futuro Multi-AZ.

### Key Pair

`aws_key_pair.moodle` (`<project_name>-key`) registra na AWS a chave **pública** de `var.ec2_public_key` (formato OpenSSH). A chave privada nunca sai da máquina do aluno nem passa pelo Terraform.

### Data sources (AMI e LabInstanceProfile)

Data sources só **leem** recursos que já existem; não criam nada e não entram na contagem de 13 recursos.

- `data.aws_ami.al2023`: AMI Amazon Linux 2023 x86_64 mais recente publicada pela Amazon (o padrão do nome exclui a variante *minimal*).
- `data.aws_iam_instance_profile.lab`: o `LabInstanceProfile` que o Learn Lab já fornece.

## Segurança

**Rede**

- O RDS fica em subnets privadas, sem rota para a internet, com `publicly_accessible = false`: não tem IP público.
- Security groups com menor privilégio: a porta 5432 só é aceita a partir do security group da EC2 (referência por SG, nunca CIDR); da internet, só a porta 80.
- SSH (porta 22) restrito a `var.ssh_allowed_cidr`. A variável tem duas `validation`: o valor precisa ser um CIDR IPv4 válido e **não pode ser `0.0.0.0/0`**; o `plan` falha antes de abrir o SSH para o mundo.

**Credenciais**

- `db_username`, `db_password`, `ec2_public_key` e `moodle_admin_password` são `sensitive = true` (o Terraform não as mostra no `plan`/`apply`) e **não têm `default`**: nenhuma senha fica escrita no código.
- As senhas têm `validation`: a do RDS segue as regras da AWS (8–41 caracteres, sem `/`, `@`, `"` e espaço) e a do admin segue a política do Moodle; as duas recusam `'`, que quebraria o `.env`.
- O `.gitignore` exclui `terraform.tfvars`/`*.tfvars`, `*.tfstate*`, `tfplan`, `.terraform/`, `.env`/`.env.*`, `*.pem` e `*.key`. O repositório só tem o `terraform.tfvars.example`, com placeholders.
- Na EC2, `/opt/moodle/.env` (senhas do banco e do admin) é criado com `chmod 600`: só o root lê.

**Instância**

- IMDSv2 obrigatório (`http_tokens = "required"`), contra roubo de credenciais via SSRF.
- Nenhum recurso de IAM é criado: a EC2 usa o `LabInstanceProfile` já existente, lido por data source.
- A EC2 não guarda token do GitHub: os arquivos chegam pelo `user_data`, e nada é clonado.

**CI/CD**

- O `terraform-plan.yml`, único workflow que acessa a AWS, declara `permissions: contents: read`: o `GITHUB_TOKEN` só lê o código.
- Senhas e credenciais da AWS ficam em GitHub Secrets (mascarados nos logs) e chegam ao Terraform como `TF_VAR_*`, sem `terraform.tfvars` no runner.
- O `tfplan` não é publicado como artifact (contém as senhas em texto puro).

**Limitação conhecida (assumida por causa do Learn Lab)**

As senhas do banco e do admin do Moodle são interpoladas no `user_data`. `sensitive = true` só esconde o valor na saída do Terraform: o `user_data` fica legível para quem tem acesso à conta (nas configurações da instância no console da EC2, ou pelo endpoint de metadados de dentro da instância), e os valores também ficam no state local (`terraform.tfstate`, fora do Git). Em produção, as senhas ficariam no **AWS Secrets Manager** ou no **SSM Parameter Store** (`SecureString`), e o script de boot as leria com a role da instância; isso exige criar uma política IAM, o que o Lab não permite.

## Escalabilidade

**Limites atuais (ambiente AWS Learn Lab)**

- Uma única EC2 em uma única AZ (`us-east-1a`): é ponto único de falha, e não há escala horizontal.
- RDS `db.t3.micro` Single-AZ (`multi_az = false`), 20 GB, sem réplicas de leitura.
- Arquivos do Moodle (`moodledata`) e o `config.php` em volumes Docker locais da EC2.
- A imagem Docker é construída na própria EC2 a cada instância nova (alguns minutos de boot).
- State do Terraform local, sem lock; o plan do CI começa sempre com o state vazio.
- Credenciais da AWS temporárias (~4 h) e sem HTTPS, Route 53 ou CloudFront.
- O Lab proíbe criar IAM, ACM, Route 53 e CloudFront, o que inviabiliza parte das melhorias abaixo **dentro do Lab**. Elas são o caminho para uma conta de produção.

**Caminho para produção**

| Melhoria | O que resolve | Mudança no Terraform/CI |
|---|---|---|
| Application Load Balancer + Auto Scaling Group | ponto único de falha; escala horizontal conforme a carga; HTTPS | novo módulo com `aws_lb`, `aws_lb_target_group` e `aws_lb_listener` (443 com `aws_acm_certificate`, 80 redirecionando para 443); `aws_launch_template` com o `user_data` atual e `aws_autoscaling_group` em subnets de 2 AZs (EC2 em subnets privadas + NAT Gateway); SG da EC2 aceitando 80 só do SG do ALB. O `moodledata` precisa ser compartilhado entre instâncias (`aws_efs_file_system` + `aws_efs_mount_target`) e as sessões/cache vão para ElastiCache (`aws_elasticache_cluster`) |
| RDS Multi-AZ | falha de uma AZ derruba o banco | no módulo `database`: `multi_az = true`, `storage_encrypted = true`, `backup_retention_period >= 7`, `deletion_protection = true` e `skip_final_snapshot = false`; classe maior (ex.: `db.t3.medium`) e, se preciso, réplica de leitura (`replicate_source_db`) |
| Imagem no Amazon ECR | build lento a cada instância nova; versão da imagem não rastreável | `aws_ecr_repository`; job no CI que faz `docker build`/`push` com tag do commit; compose com `image:` no lugar de `build:`; o `user_data` só faz `docker pull` |
| Backend S3 + DynamoDB | state só na máquina do aluno, sem lock; plan do CI sempre "13 to add" | descomentar o bloco `backend "s3"` de `terraform/main.tf`; bucket com versionamento e criptografia + tabela DynamoDB para o lock; `terraform init -migrate-state` |
| OIDC no GitHub Actions | chaves de acesso guardadas em secrets | `aws_iam_openid_connect_provider` para o GitHub + `aws_iam_role` com trust restrito ao repositório; workflow com `permissions: id-token: write` e `role-to-assume` no `configure-aws-credentials`, sem secrets de chave |
| Segredos fora do `user_data` | senhas visíveis no console | `aws_secretsmanager_secret` (ou `aws_ssm_parameter` `SecureString`) + política na role da EC2; o `user_data` lê o segredo no boot; no RDS, `manage_master_user_password = true` |

## Custo Estimado

Estimativa mensal na região `us-east-1`, com uso contínuo (730 horas/mês) e instâncias On-Demand, obtida no AWS Pricing Calculator.

| Serviço | Tipo/Configuração | Custo estimado (USD/mês) |
|---|---|---|
| EC2 | `t3.medium`, Linux, On-Demand, 730h (100% de uso) | 30,37 |
| RDS PostgreSQL | `db.t3.micro`, Single-AZ, 20 GB SSD (`gp2`), 730h | 15,44 |
| Armazenamento EBS (EC2) | 20 GB gp3 (3.000 IOPS / 125 MB/s, sem snapshots) | 1,60 |
| Transferência de dados | 30 GB/mês de saída da EC2 para a internet | 2,70 |
| **Total estimado** | | **50,11** |

Na calculadora, o EBS e a transferência de dados foram configurados dentro do serviço Amazon EC2, que aparece com 34,67 USD/mês (30,37 + 1,60 + 2,70). O custo total de 12 meses é 601,32 USD.

No AWS Learn Lab esses valores não são cobrados do aluno: os recursos consomem o crédito do Lab enquanto existem, por isso são destruídos (`terraform destroy`) ao fim de cada sessão (ver `docs/terraform-guide.md`, seção 7). A estimativa mostra quanto a mesma arquitetura custaria ligada o mês inteiro em uma conta comum.

> Estimativa no AWS Pricing Calculator (preços de 10/12/2026): <https://calculator.aws/#/estimate?id=df55659fe12940e8077f2172293e4513465ccc3f>. O link público expira em um ano.

## Validação

O que já foi verificado na conta do AWS Learn Lab e no GitHub:

- **`terraform plan`:** `Plan: 13 to add, 0 to change, 0 to destroy`, a mesma contagem de recursos descrita em Componentes.
- **`terraform apply`:** concluído com sucesso.
- **Health check:** `scripts/health-check.sh` contra `http://<ec2_public_dns>` terminou com exit code 0 cerca de 8 minutos após o `apply`. Esse tempo é o boot completo: instalação do Docker, build da imagem, espera do RDS e `install.php`.
- **CI:** o workflow `terraform-plan.yml` executou com sucesso no GitHub Actions (disparo manual).

### Evidências

Os prints (saída do `plan`/`apply`, health check e execução do workflow) serão anexados em `docs/img/`.
