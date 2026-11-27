# Design de Arquitetura — Moodle na AWS (Learn Lab)

**Aluno:** Marcos Eduardo dos Santos Sousa · **RA:** 6325127 · **Disciplina:** DevOps — UniFAAT 2026.2

---

## Visão Geral

A solução publica o **Moodle 4.1** na AWS (região `us-east-1`, AWS Learn Lab) usando apenas **Infrastructure as Code**. Todo o ambiente é criado por Terraform a partir de `terraform/`, com três módulos: `networking` (VPC, subnets, Internet Gateway, rotas e security groups), `database` (RDS PostgreSQL) e `compute` (EC2 + `user_data.sh`). O `main.tf` da raiz liga os módulos nesta ordem: o `networking` entrega os IDs de subnets e SGs ao `database`, e o endpoint do RDS segue para o `compute`.

O Moodle roda na mesma imagem Docker do ambiente local (`docker/Dockerfile`, PHP 8.1 + Apache). No boot, o `user_data.sh` da EC2 instala o Docker, o Docker Compose v2 e o plugin buildx. Em seguida ele clona este repositório, gera um `docker/.env` com o endpoint e as credenciais do RDS e roda `docker compose up -d --build --no-deps moodle`. O `--no-deps` impede que o contêiner `db` local suba, porque na nuvem o banco é o **RDS PostgreSQL 15**. Um `docker-compose.override.yml` publica o Moodle na porta 80.

O banco fica em **subnets privadas sem rota para a internet** e só aceita conexões na porta 5432 vindas do security group da EC2. A EC2 fica na subnet pública e é o único ponto de entrada: HTTP aberto e SSH restrito a um IP/32.

As decisões de alto nível seguiram as restrições do Learn Lab. Nenhum recurso IAM é criado: o `LabInstanceProfile` é usado via data source. Também não há Route 53, ACM ou CloudFront, então o acesso é por HTTP no DNS público da EC2. Onde foi possível, priorizei o menor custo (Single-AZ, `db.t3.micro`, sem NAT Gateway). O ambiente foi validado com `terraform apply` e com o `scripts/health-check.sh` (evidências em [`evidencias/aula-11/`](../evidencias/aula-11/)), e depois destruído com `terraform destroy`.

## Diagrama de Arquitetura

![Diagrama de arquitetura da solução](img/architecture-design.png)

> Fonte editável do diagrama: [`img/architecture-design.svg`](img/architecture-design.svg).

**Fluxo de acesso:** ① o usuário na Internet chega ao **Internet Gateway** → ② a route table pública (`0.0.0.0/0 → IGW`) entrega o tráfego HTTP :80 à **EC2** na subnet pública, permitido pelo SG da EC2 → ③ o contêiner Moodle conecta ao **RDS** pela rota local da VPC na porta 5432, permitido apenas porque a origem é o SG da EC2. As subnets privadas não têm rota para o IGW, então o RDS não é alcançável da internet.

## Decisões de Design

| Componente | Escolha | Justificativa |
|---|---|---|
| Tipo de instância EC2 | `t3.medium` | 2 vCPU e 4 GB de RAM. O Moodle (PHP + Apache com opcache de 256 MB) e o build da imagem Docker no boot precisam de mais de 1 GB, e uma `t3.micro` ficaria sem memória. É também a maior instância de uso geral permitida com folga no orçamento do Learn Lab. |
| Engine do banco de dados | RDS PostgreSQL 15 | É a mesma engine e versão do `docker-compose.yml` local (`postgres:15`). Assim o Moodle usa o mesmo driver (`pgsql`/`pdo_pgsql`) nos dois ambientes, sem diferenças de comportamento. Como serviço gerenciado, o RDS cuida de backups automáticos, patches e criptografia. |
| Classe da instância RDS | `db.t3.micro` | Menor classe disponível no Learn Lab, suficiente para um ambiente de estudo com poucos usuários. Custa menos da metade de uma `db.t3.small`. |
| AMI da EC2 | Amazon Linux 2023 | AMI oficial da AWS, com patches de segurança e o Docker nos repositórios via `dnf`. Ela é buscada pelo data source `aws_ami` (`most_recent`), sem ID fixo no código, então o Terraform sempre usa a versão mais recente. |
| Topologia de rede | 1 subnet pública + 2 privadas | A EC2 precisa de IP público para servir HTTP. O RDS fica em subnets privadas para não ter exposição. O `aws_db_subnet_group` exige subnets em pelo menos 2 AZs, daí a segunda subnet privada em `us-east-1b`. Não há NAT Gateway (cerca de US$ 32/mês) porque só a EC2 precisa de saída para a internet, e ela já está na subnet pública. |
| Acesso IAM na EC2 | LabRole via data source | O Learn Lab bloqueia `aws_iam_role`/`aws_iam_instance_profile`. `data "aws_iam_instance_profile" "lab"` referencia o `LabInstanceProfile` existente, que dá à EC2 credenciais temporárias pelo metadata service, sem chaves no disco. |
| Implantação do Moodle | `user_data.sh` + Docker Compose | Reaproveita o mesmo `Dockerfile`/`docker-compose.yml` validados localmente. O ambiente local e o de nuvem diferem só no `.env`, que aponta para o RDS. O `user_data_replace_on_change = true` recria a EC2 quando o script muda, para que o boot seja sempre reproduzível. |
| Versão do buildx | Fixada (`v0.39.1`) | O Docker do AL2023 não traz o buildx, exigido pelo `compose build`. Buscar a versão "latest" com `curl \| grep -m1` quebrava o script com `set -o pipefail`. A versão fixa também evita mudanças inesperadas no boot. |
| Estado do Terraform | Local (por enquanto) | Projeto individual. Um backend remoto S3 + DynamoDB está planejado (ver [Escalabilidade](#escalabilidade)). |

## Componentes

### VPC

- **Nome:** `moodle-challenge-vpc` (`aws_vpc.main`, módulo `networking`).
- **CIDR:** `10.0.0.0/16`, região `us-east-1`.
- `enable_dns_support = true` e `enable_dns_hostnames = true`. O segundo é necessário para a EC2 receber o DNS público `ec2-x-x-x-x.compute-1.amazonaws.com`, e ambos são necessários para que a EC2 resolva o endpoint do RDS.
- Todos os recursos recebem as tags `Project=moodle-challenge`, `ManagedBy=Terraform` e `Course=DevOps-UniFAAT` (via `default_tags` do provider).

### Subnets

| Nome | Tipo | CIDR | AZ | Hospeda |
|---|---|---|---|---|
| `moodle-challenge-public-a` | Pública (`map_public_ip_on_launch = true`) | `10.0.1.0/24` | `us-east-1a` | EC2 do Moodle |
| `moodle-challenge-private-0` | Privada | `10.0.2.0/24` | `us-east-1a` | RDS (instância primária) |
| `moodle-challenge-private-1` | Privada | `10.0.3.0/24` | `us-east-1b` | Segunda AZ do DB subnet group |

As subnets privadas ficam na route table principal da VPC, que só tem a rota `local`.

### Internet Gateway e Route Table

- **Internet Gateway:** `moodle-challenge-igw`, anexado à VPC.
- **Route Table pública:** `moodle-challenge-public-rt`, com as rotas `10.0.0.0/16 → local` e `0.0.0.0/0 → igw`. Ela está associada **apenas** à subnet pública (`aws_route_table_association.public`).

### Security Group — EC2

`moodle-challenge-ec2-sg`. As regras usam os recursos `aws_vpc_security_group_*_rule`, uma regra por recurso:

| Direção | Protocolo/Porta | Origem/Destino | Motivo |
|---|---|---|---|
| Entrada | TCP 80 | `0.0.0.0/0` | Acesso público ao Moodle |
| Entrada | TCP 22 | `var.ssh_allowed_cidr` (IP do admin `/32`) | Administração; uma `validation` no Terraform rejeita `0.0.0.0/0` |
| Saída | Todos | `0.0.0.0/0` | `dnf`, download do Compose/buildx, `git clone`, imagens Docker e conexão com o RDS |

### Security Group — RDS

`moodle-challenge-rds-sg`:

| Direção | Protocolo/Porta | Origem | Motivo |
|---|---|---|---|
| Entrada | TCP 5432 | **SG da EC2** (`referenced_security_group_id`) | Só a instância do Moodle conecta ao banco |

Não existe regra por CIDR. Mesmo outro recurso dentro da VPC não alcança o banco se não estiver no SG da EC2.

### Instância EC2

- **Nome:** `moodle-challenge-ec2` (`aws_instance.moodle`, módulo `compute`).
- **Tipo e imagem:** `t3.medium`, AMI Amazon Linux 2023 x86_64 (data source `aws_ami`).
- **Rede:** subnet `moodle-challenge-public-a`, SG `moodle-challenge-ec2-sg`.
- **IAM:** `LabInstanceProfile` (data source).
- **Key pair:** opcional. Só é criado se `ec2_public_key` for informado. Sem ele, o diagnóstico é feito via `aws ec2 get-console-output`.
- **Disco raiz:** 30 GB gp3, encriptado.
- **Metadata:** IMDSv2 obrigatório (`http_tokens = "required"`).
- **`user_data.sh`**, renderizado com `templatefile` para receber endpoint, usuário e senhas do RDS. No boot ele:
  1. instala `docker` e `git` via `dnf` e ativa o serviço do Docker;
  2. instala os plugins Docker Compose v2 e buildx `v0.39.1`;
  3. clona o repositório em `/opt/moodle`;
  4. gera `docker/.env` com `umask 077`, apontando `MOODLE_DATABASE_HOST` para o RDS;
  5. cria o override da porta 80 e roda `docker compose up -d --build --no-deps moodle`.

  O log fica em `/var/log/user-data.log`. Na validação, o Moodle respondeu cerca de 4–5 minutos depois da criação da instância.

### RDS PostgreSQL

- **Nome:** `moodle-challenge-db` (`aws_db_instance.moodle`, módulo `database`).
- **Engine e classe:** `postgres` versão `15`, classe `db.t3.micro`.
- **Armazenamento:** 20 GB gp2, `storage_encrypted = true`.
- **Disponibilidade:** `multi_az = false` (Single-AZ, `us-east-1a`).
- **Acesso:** `publicly_accessible = false`.
- **Subnet group:** `moodle-challenge-db-subnets` (as duas subnets privadas, AZs a e b).
- **Banco:** `moodle`. Usuário e senha vêm de variáveis `sensitive`.
- **Backups e Lab:** `backup_retention_period = 1`, `skip_final_snapshot = true` (permite `destroy` no Lab) e `apply_immediately = true`.
- **Outputs:** `rds_endpoint` (hostname) e `rds_port`, consumidos pelo módulo `compute`.

## Segurança

- **Isolamento de rede:** o RDS está em subnets privadas sem rota para o IGW e com `publicly_accessible = false`. Isso foi confirmado no console (`PubliclyAccessible: False`, print 7 das evidências).
- **Menor privilégio nos Security Groups:** a porta 5432 do RDS aceita apenas o SG da EC2 como origem, nunca um CIDR (print 6). A EC2 expõe só a porta 80 publicamente.
- **SSH restrito:** `ssh_allowed_cidr` não tem valor padrão. O bloco `validation` recusa `0.0.0.0/0` e CIDRs inválidos, então quem roda o Terraform precisa informar o próprio IP `/32`.
- **Credenciais fora do código:**
  - `db_username`, `db_password` e `moodle_admin_password` são variáveis `sensitive = true`, definidas em `terraform.tfvars`. O `.gitignore` ignora `*.tfvars`, e o repositório só tem `terraform.tfvars.example`.
  - Na EC2, o `.env` é gerado com `umask 077`, legível apenas pelo root.
  - Localmente, o Docker usa `docker/.env`, que também é ignorado.
- **Arquivos sensíveis do Terraform:**
  - O `.gitignore` também ignora `terraform.tfstate*`.
  - Adicionei `**/.terraform/` e `tfplan`, porque o plano salvo guarda as senhas em texto puro.
- **IAM sem criação de identidades:** o `LabInstanceProfile` é usado via data source, e não existem usuários IAM nem chaves de acesso na instância. As credenciais AWS do pipeline ficam em GitHub Secrets (`AWS_ACCESS_KEY_ID`, `AWS_SECRET_ACCESS_KEY`, `AWS_SESSION_TOKEN`).
- **Criptografia e hardening:**
  - Disco EBS da EC2 e storage do RDS encriptados.
  - IMDSv2 obrigatório, o que reduz o risco de roubo de credenciais via SSRF.

## Escalabilidade

**Limitações atuais (impostas pelo Learn Lab ou pelo custo):**
- **EC2 única em uma AZ:** é um ponto único de falha. Se a instância ou a AZ `us-east-1a` cair, o Moodle fica fora do ar.
- **Moodledata local:** o `moodledata` fica em volume Docker no disco da própria EC2, então não pode ser compartilhado entre instâncias.
- **RDS pequeno e sem failover:** `db.t3.micro` Single-AZ, com créditos de CPU burstable.
- **Sem HTTPS nem domínio próprio:** o Learn Lab não permite ACM nem Route 53.
- **Boot lento:** a imagem é construída no boot (cerca de 4–5 min), o que atrasa a substituição de instâncias.
- **Sessão do Lab:** as credenciais expiram em cerca de 4h e o Lab encerra os recursos ao final da sessão.

**Como escalar em produção:**
1. **Imagem pronta:** publicar a imagem do Moodle no **ECR** pelo CI. O `user_data` passa a só fazer `docker pull`, e o boot cai para menos de 1 minuto.
2. **Moodledata compartilhado:** mover o `moodledata` para o **EFS**, com mount targets nas duas AZs, para que várias instâncias compartilhem os arquivos.
3. **Várias instâncias da aplicação:** usar um **Launch Template + Auto Scaling Group** nas duas AZs, atrás de um **Application Load Balancer**. A EC2 vai para subnets privadas, e as públicas ficam só com o ALB e um **NAT Gateway** por AZ. Health check do ALB em `/login/index.php`.
4. **Banco resiliente:** RDS **Multi-AZ** com failover automático, classe `db.t3.medium` ou maior (ou Aurora PostgreSQL) e read replica para relatórios.
5. **Cache:** **ElastiCache Redis** para sessões e MUC do Moodle.
6. **HTTPS:** certificado **ACM** no ALB, **Route 53** para o domínio e **CloudFront** para arquivos estáticos.

**Mudanças necessárias no Terraform:**
- **`networking`:** subnet pública por AZ (lista com `count`), subnets privadas de aplicação, `aws_nat_gateway` + `aws_eip` e route tables privadas. SG do ALB e SG da EC2 aceitando só o SG do ALB.
- **`compute`:** trocar `aws_instance` por `aws_launch_template` + `aws_autoscaling_group` + `aws_lb`/`aws_lb_target_group`/`aws_lb_listener`. Adicionar `aws_efs_file_system`/`aws_efs_mount_target`.
- **`database`:** `multi_az = true`, `instance_class` maior, `backup_retention_period` de 7+ dias, `deletion_protection = true` e `skip_final_snapshot = false`.
- **Estado:** backend `s3` com lock em DynamoDB (ou `use_lockfile`) para trabalho em equipe e pipelines.

## Custo Estimado

Preços On-Demand na região `us-east-1` (US East — N. Virginia), considerando uso contínuo de **730 h/mês**, com a configuração exata do Terraform:

| Serviço | Tipo/Configuração | Custo estimado (USD/mês) |
|---|---|---|
| EC2 | `t3.medium`, On-Demand, Linux, 730h (US$ 0,0416/h) | 30,37 |
| RDS PostgreSQL | `db.t3.micro`, Single-AZ, 730h (US$ 0,018/h) + 20 GB gp2 (US$ 0,115/GB) | 13,14 + 2,30 = 15,44 |
| Armazenamento EBS (EC2) | 30 GB gp3 (US$ 0,08/GB) | 2,40 |
| IPv4 público | 1 IP público da EC2, 730h (US$ 0,005/h) | 3,65 |
| Transferência de dados | 10 GB saída para a internet (dentro dos 100 GB/mês gratuitos) | 0,00 |
| **Total estimado** | | **≈ 51,86** |

**Conferência com o AWS Pricing Calculator:** a estimativa gerada dá **US$ 48,21/mês** (US$ 578,52 em 12 meses): EC2 + EBS = US$ 32,77 e RDS for PostgreSQL = US$ 15,44. Os valores coincidem com a tabela acima. A diferença de US$ 3,65 é o IPv4 público, cobrado à parte pela VPC e não incluído nos serviços da calculadora.

Na calculadora, usei *Sob demanda* (ela vem com Compute Savings Plans marcado por padrão) e, no RDS, Single-AZ, com RDS Proxy, Database Insights e Suporte estendido desligados. Essas opções vêm ligadas por padrão, mas não existem no Terraform, e com elas o RDS passaria de US$ 80/mês.

Observações:
- O backup automático do RDS (até 20 GB, igual ao tamanho do banco) não tem custo adicional. O tráfego entre EC2 e RDS na mesma AZ também é gratuito.
- No Learn Lab, o custo real é bem menor: o ambiente só fica ligado durante a sessão e é destruído com `terraform destroy` depois da validação. Uma sessão de 4h custa cerca de US$ 0,30.
- Não incluí NAT Gateway, ALB nem Multi-AZ. Em produção, como descrito em [Escalabilidade](#escalabilidade), o NAT Gateway (cerca de US$ 32,85) mais o ALB (cerca de US$ 16,43) mais o RDS Multi-AZ (que dobra o custo da instância e do storage) levariam o total para cerca de US$ 120/mês.

> Referência: [AWS Pricing Calculator](https://calculator.aws/) — use o link para obter valores atualizados e gerar um link compartilhável da sua estimativa.

**Estimativa no AWS Pricing Calculator:** https://calculator.aws/#/estimate?id=83b44311eac60f9c3c6f872c7e8f41e4fa144fe3 (região Leste dos EUA (N. da Virgínia): EC2 `t3.medium` On-Demand + EBS 30 GB gp3, RDS for PostgreSQL `db.t3.micro` Single-AZ On-Demand + 20 GB gp2).

![Estimativa no AWS Pricing Calculator](img/pricing-calculator.png)
