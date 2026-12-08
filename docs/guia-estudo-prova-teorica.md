# 📚 Guia de Estudo — Prova Teórica DevOps/AWS

**Aluno:** Matheus Mantovani | **RA:** 1120245  
**Disciplina:** DevOps — ADS UniFAAT  
**Base:** Moodle Docker AWS Challenge (projeto prático implementado)

> Cada pergunta é do tipo que cai na prova. Tente responder antes de ler o gabarito.  
> Use `Ctrl+F` para buscar qualquer conceito rapidamente.

---

## Índice

1. [Docker e Containerização](#1-docker-e-containerização)
2. [AWS — Conceitos Fundamentais](#2-aws--conceitos-fundamentais)
3. [Terraform e IaC](#3-terraform-e-iac)
4. [EC2 e user_data](#4-ec2-e-user_data)
5. [RDS e Banco de Dados](#5-rds-e-banco-de-dados)
6. [CI/CD e GitHub Actions](#6-cicd-e-github-actions)
7. [Segurança](#7-segurança)
8. [Arquitetura Geral](#8-arquitetura-geral)
9. [Gabarito Rápido](#9-gabarito-rápido)

---

## 1. Docker e Containerização

### Pergunta 1
**Qual a diferença entre `docker compose up` e `docker compose up -d`?**

<details>
<summary>👉 Ver resposta</summary>

- `docker compose up` sobe os containers e **trava o terminal** mostrando os logs em tempo real. Pressionar `Ctrl+C` para o stack inteiro.
- `docker compose up -d` sobe em modo **detached** (background). O terminal fica livre e os containers continuam rodando.
- Em produção sempre usa `-d` para não depender de uma sessão de terminal aberta.

No nosso projeto: `docker compose -f docker/docker-compose.yml up -d`

</details>

---

### Pergunta 2
**O que é um `healthcheck` no Docker Compose? Como usamos no projeto?**

<details>
<summary>👉 Ver resposta</summary>

Um healthcheck é um comando que o Docker executa periodicamente para saber se o container está **funcionando corretamente** (não apenas rodando).

No nosso `docker-compose.yml`:
```yaml
healthcheck:
  test: ["CMD-SHELL", "pg_isready -U ${POSTGRES_USER} -d ${POSTGRES_DB}"]
  interval: 30s
  timeout: 10s
  retries: 5
  start_period: 30s
```

`pg_isready` é um utilitário do PostgreSQL que verifica se o banco aceita conexões.

Estados possíveis: `starting` → `healthy` ou `unhealthy`

</details>

---

### Pergunta 3
**O que é `depends_on: service_healthy`? Por que é importante?**

<details>
<summary>👉 Ver resposta</summary>

É uma condição que faz o container Moodle **aguardar** o PostgreSQL estar `healthy` antes de iniciar.

Sem isso: o Moodle tentaria conectar ao banco enquanto o PostgreSQL ainda estava inicializando → erro de conexão → Moodle falharia na subida.

```yaml
moodle:
  depends_on:
    db:
      condition: service_healthy
```

**Sem `condition: service_healthy`**, o `depends_on` apenas garante que o container `db` foi *criado*, não que está *pronto*.

</details>

---

### Pergunta 4
**Qual a diferença entre volume nomeado e bind mount?**

<details>
<summary>👉 Ver resposta</summary>

| | Volume Nomeado | Bind Mount |
|---|---|---|
| Sintaxe | `db_data:/var/lib/postgresql/data` | `./dados:/var/lib/postgresql/data` |
| Gerenciado por | Docker | Sistema operacional |
| Localização | `/var/lib/docker/volumes/` | Diretório especificado |
| Portabilidade | ✅ Alta | ❌ Depende do caminho no host |
| Uso ideal | Produção/dados persistentes | Desenvolvimento (hot reload) |

No nosso projeto usamos **volumes nomeados** (`db_data`, `moodle_data`, `moodle_www`) porque são mais portáveis e seguros.

</details>

---

### Pergunta 5
**O que é `docker compose down` vs `docker compose down -v`?**

<details>
<summary>👉 Ver resposta</summary>

- `docker compose down` → Para e **remove** containers e redes. Os **volumes permanecem** (dados persistem).
- `docker compose down -v` → Faz tudo acima **mais** remove os volumes nomeados. **Dados são perdidos permanentemente.**

Usamos `down -v` para partir do zero limpo (zerar o banco, reinstalar o Moodle do zero).

</details>

---

### Pergunta 6
**Qual a diferença entre `CMD` e `ENTRYPOINT` no Dockerfile?**

<details>
<summary>👉 Ver resposta</summary>

- `ENTRYPOINT` define o **processo principal** do container. Não pode ser facilmente sobrescrito.
- `CMD` define **argumentos padrão** para o ENTRYPOINT, ou o comando padrão se não houver ENTRYPOINT.

No nosso Dockerfile:
```dockerfile
ENTRYPOINT ["/usr/local/bin/moodle-entrypoint.sh"]
CMD ["apache2-foreground"]
```

O `moodle-entrypoint.sh` **sempre roda** (gera o `config.php`), depois passa o controle para `apache2-foreground` que inicia o servidor web.

</details>

---

### Pergunta 7
**O que é uma imagem base? Por que usamos `php:8.1-apache`?**

<details>
<summary>👉 Ver resposta</summary>

Uma imagem base é o ponto de partida de um Dockerfile (`FROM`). Ela já vem com um sistema operacional e software pré-instalado.

`php:8.1-apache` = Debian + PHP 8.1 + Apache 2 já configurados juntos.

Escolhemos essa porque:
- O Moodle 4.1 requer PHP 8.1+
- Apache é o servidor web recomendado pelo Moodle
- Evita instalar PHP + Apache manualmente (menos erros, imagem menor)

</details>

---

### Pergunta 8
**Por que o `docker-compose.yml` não deve ter senhas hardcoded?**

<details>
<summary>👉 Ver resposta</summary>

Porque o `docker-compose.yml` é **versionado no git**. Senhas no código = senhas visíveis para qualquer pessoa com acesso ao repositório (incluindo atacantes).

No nosso projeto as senhas ficam no **`docker/.env`** (não versionado — está no `.gitignore`) e são referenciadas via interpolação:

```yaml
env_file:
  - .env
```

O `.env.example` tem **placeholders** (`SUBSTITUA_POR_UMA_SENHA_FORTE`) para guiar sem expor valores reais.

</details>

---

## 2. AWS — Conceitos Fundamentais

### Pergunta 9
**O que é uma VPC? Para que serve o CIDR `10.0.0.0/16`?**

<details>
<summary>👉 Ver resposta</summary>

**VPC (Virtual Private Cloud)** é uma rede privada isolada dentro da AWS. É como ter seu próprio datacenter virtual.

**CIDR (Classless Inter-Domain Routing)** define o intervalo de endereços IP disponíveis:

- `10.0.0.0/16` = endereços de `10.0.0.0` até `10.0.255.255` = **65.536 endereços IP**
- O `/16` é a **máscara de sub-rede**: quanto maior o número, menor a rede

No nosso projeto dividimos em subnets menores:
- `/24` = 256 endereços por subnet (`10.0.1.0/24`, `10.0.2.0/24`, `10.0.3.0/24`)

</details>

---

### Pergunta 10
**Qual a diferença entre subnet pública e subnet privada?**

<details>
<summary>👉 Ver resposta</summary>

| | Subnet Pública | Subnet Privada |
|---|---|---|
| Acesso à internet | ✅ Via Internet Gateway | ❌ Sem rota para IGW |
| IP público | Atribuído automaticamente | Não recebe IP público |
| Uso típico | Web servers, load balancers | Bancos de dados, backends |

No nosso projeto:
- **EC2** na subnet pública `10.0.1.0/24` → recebe IP público, acessível pela internet
- **RDS** nas subnets privadas `10.0.2.0/24` e `10.0.3.0/24` → inacessível diretamente da internet

</details>

---

### Pergunta 11
**O que é um Internet Gateway? O que acontece sem ele?**

<details>
<summary>👉 Ver resposta</summary>

O **Internet Gateway (IGW)** é o componente que conecta a VPC à internet. É um roteador gerenciado pela AWS.

Sem ele:
- Nenhuma instância na VPC consegue acessar a internet
- Nenhum usuário externo consegue acessar as instâncias
- O Moodle ficaria inacessível

No Terraform:
```hcl
resource "aws_internet_gateway" "main" {
  vpc_id = aws_vpc.main.id
}
```

O IGW sozinho não basta — a Route Table também precisa ter a rota `0.0.0.0/0 → IGW`.

</details>

---

### Pergunta 12
**O que é uma Route Table? Qual rota adicionamos?**

<details>
<summary>👉 Ver resposta</summary>

Uma **Route Table** é uma tabela de roteamento que define para onde o tráfego de rede deve ser enviado.

Adicionamos:
```hcl
route {
  cidr_block = "0.0.0.0/0"       # todo tráfego de saída
  gateway_id = aws_internet_gateway.main.id  # vai para o IGW
}
```

Isso significa: "qualquer pacote com destino desconhecido (internet) → manda pelo IGW".

A Route Table foi **associada apenas à subnet pública**. As subnets privadas ficam sem essa rota → sem acesso à internet.

</details>

---

### Pergunta 13
**O que é um Security Group? Diferença para Network ACL?**

<details>
<summary>👉 Ver resposta</summary>

**Security Group**: Firewall **stateful** no nível da instância (EC2, RDS).
- Stateful = se você permitir entrada na porta 80, a resposta sai automaticamente
- Regras apenas de **permissão** (sem regras de negação explícita)
- Avaliado quando o pacote chega **na instância**

**Network ACL**: Firewall **stateless** no nível da subnet.
- Stateless = você precisa criar regras de entrada E saída separadamente
- Tem regras de **permissão e negação**
- Avaliado quando o pacote **entra/sai da subnet**

No nosso projeto usamos apenas Security Groups (mais simples e suficiente).

</details>

---

### Pergunta 14
**Por que o SG-RDS aceita porta 5432 apenas do SG-EC2 e não de `0.0.0.0/0`?**

<details>
<summary>👉 Ver resposta</summary>

**Princípio do menor privilégio**: dar apenas o acesso mínimo necessário.

Com `security_groups = [aws_security_group.ec2.id]`:
- Apenas instâncias com o SG-EC2 podem conectar na porta 5432
- Mesmo que alguém descubra o endpoint do RDS, não consegue conectar (bloqueado)
- Outros recursos na VPC também não conseguem (apenas a EC2)

Com `0.0.0.0/0`:
- Qualquer IP do mundo poderia tentar conectar na porta 5432
- Exposição desnecessária a ataques de força bruta

</details>

---

### Pergunta 15
**O que significa `publicly_accessible = false` no RDS?**

<details>
<summary>👉 Ver resposta</summary>

Com `publicly_accessible = false`:
- A AWS **não atribui** um IP público ao RDS
- O banco só aceita conexões de dentro da **mesma VPC**
- Nenhum acesso direto da internet é possível, mesmo que o Security Group permitisse

No nosso projeto, o único caminho para o banco é:
```
Usuário → EC2 (porta 80) → EC2 conecta ao RDS (porta 5432, dentro da VPC)
```

O usuário nunca fala diretamente com o banco.

</details>

---

### Pergunta 16
**O que é uma AZ? Por que o `aws_db_subnet_group` exige 2 AZs?**

<details>
<summary>👉 Ver resposta</summary>

**AZ (Availability Zone)**: datacenter físico independente dentro de uma região AWS. A região `us-east-1` tem 6 AZs: `us-east-1a`, `us-east-1b`, `us-east-1c`...

Cada AZ tem energia, refrigeração e rede independentes. Se uma falha, as outras continuam operando.

O `aws_db_subnet_group` exige **mínimo 2 AZs** porque:
- Permite que a AWS faça **failover automático** (Multi-AZ)
- É uma medida de alta disponibilidade obrigatória por design do RDS
- Mesmo sem Multi-AZ ativado, o subnet group precisa de 2 AZs

No nosso projeto: subnets em `us-east-1a` e `us-east-1b`.

</details>

---

### Pergunta 17
**O que é IAM? Por que não podemos criar `aws_iam_role` no Learn Lab?**

<details>
<summary>👉 Ver resposta</summary>

**IAM (Identity and Access Management)**: serviço da AWS que controla **quem pode fazer o quê**.

No AWS Academy Learn Lab, as permissões são restritas por motivos educacionais:
- Criar IAM roles daria acesso irrestrito potencialmente perigoso
- O ambiente tem créditos limitados e precisa ser controlado

**Solução**: O Learn Lab já criou um `LabInstanceProfile` (com a role `LabRole`) que tem permissões adequadas.

Referenciamos via **data source** (lê o que existe, sem criar):
```hcl
data "aws_iam_instance_profile" "lab_role" {
  name = "LabInstanceProfile"
}
```

</details>

---

### Pergunta 18
**O que é um data source no Terraform? Diferença de `resource`?**

<details>
<summary>👉 Ver resposta</summary>

| | `resource` | `data` |
|---|---|---|
| O que faz | **Cria** um novo recurso | **Lê** um recurso existente |
| Estado | Gerenciado pelo Terraform | Somente leitura |
| Exemplo | `resource "aws_vpc" "main"` | `data "aws_ami" "al2023"` |
| `terraform destroy` | Remove o recurso | Não faz nada |

No nosso projeto:
```hcl
# Cria uma instância EC2 (resource)
resource "aws_instance" "moodle" { ... }

# Lê a AMI mais recente do Amazon Linux 2023 (data)
data "aws_ami" "amazon_linux_2023" {
  most_recent = true
  owners      = ["amazon"]
  filter { name = "name", values = ["al2023-ami-*-x86_64"] }
}
```

</details>

---

## 3. Terraform e IaC

### Pergunta 19
**O que é IaC? Cite 3 vantagens.**

<details>
<summary>👉 Ver resposta</summary>

**IaC (Infrastructure as Code)**: gerenciar e provisionar infraestrutura usando arquivos de configuração versionados, em vez de interfaces manuais.

**3 vantagens:**

1. **Reprodutibilidade**: o mesmo código sempre cria a mesma infraestrutura. Sem "funcionou na minha mão"
2. **Versionamento**: histórico de mudanças no git. Sabe quem mudou o quê e quando
3. **Automação**: infraestrutura criada/destruída com um comando (`terraform apply` / `terraform destroy`). Sem cliques manuais no console

**Outras vantagens**: revisão de código, documentação viva, rollback fácil, colaboração em equipe.

</details>

---

### Pergunta 20
**Explique o ciclo `terraform init` → `terraform plan` → `terraform apply`.**

<details>
<summary>👉 Ver resposta</summary>

```
terraform init
```
- Baixa os **providers** (ex: `hashicorp/aws`)
- Inicializa os módulos
- Cria o diretório `.terraform/`
- **Não** faz nada na AWS

```
terraform plan
```
- Lê o estado atual (`.tfstate`) e o código `.tf`
- Calcula o **diff**: o que será criado, modificado ou destruído
- Mostra o plano sem executar nada
- `Plan: 13 to add, 0 to change, 0 to destroy`

```
terraform apply
```
- Executa o plano
- Faz chamadas reais à API da AWS
- Atualiza o `.tfstate` com os recursos criados
- Com `-auto-approve`, não pede confirmação

</details>

---

### Pergunta 21
**O que é o `terraform.tfstate`? Por que nunca deve ser commitado?**

<details>
<summary>👉 Ver resposta</summary>

O **tfstate** é um arquivo JSON que registra o **estado atual** da infraestrutura gerenciada pelo Terraform. Ele mapeia recursos do código para recursos reais na AWS (IDs, IPs, endpoints).

**Por que não commitar:**
1. Contém **dados sensíveis**: senhas do banco, chaves, IPs internos
2. Gera **conflitos em equipe**: dois devs com states diferentes = caos
3. Pode revelar a **estrutura interna** da infra para atacantes

**Solução em produção**: backend remoto com S3 + DynamoDB (lock de estado).

No nosso projeto está no `.gitignore` (`*.tfstate`).

</details>

---

### Pergunta 22
**O que é um módulo no Terraform? Por que dividimos em 3?**

<details>
<summary>👉 Ver resposta</summary>

Um **módulo** é um conjunto de arquivos `.tf` em um diretório que encapsula recursos relacionados. É como uma função em programação — tem entradas (variables) e saídas (outputs).

**Por que 3 módulos:**

```
networking/  → VPC, subnets, IGW, Route Tables, Security Groups
compute/     → EC2, key pair, IAM profile
database/    → RDS, subnet group
```

**Benefícios:**
- **Separação de responsabilidades**: cada módulo faz uma coisa
- **Reutilização**: o mesmo módulo de networking pode ser usado em produção e staging
- **Teste isolado**: `terraform plan -target=module.networking` valida só a rede
- **Legibilidade**: código organizado e navegável

</details>

---

### Pergunta 23
**Como o módulo `networking` passa o ID da VPC para o módulo `database`?**

<details>
<summary>👉 Ver resposta</summary>

Via **outputs** e **variables**:

**1. networking/outputs.tf** declara o valor:
```hcl
output "vpc_id" {
  value = aws_vpc.main.id
}
```

**2. database/variables.tf** declara a entrada esperada:
```hcl
variable "vpc_id" {
  type = string
}
```

**3. terraform/main.tf** (root module) conecta os dois:
```hcl
module "database" {
  source = "./modules/database"
  vpc_id = module.networking.vpc_id  # ← aqui a conexão
  ...
}
```

</details>

---

### Pergunta 24
**O que faz `templatefile()` no Terraform? Como usamos no `user_data.sh`?**

<details>
<summary>👉 Ver resposta</summary>

`templatefile(path, vars)` lê um arquivo e substitui variáveis do tipo `${variavel}` pelos valores fornecidos.

No nosso projeto:
```hcl
user_data = templatefile("${path.module}/user_data.sh", {
  db_host     = var.db_host      # "moodle-db.xxx.us-east-1.rds.amazonaws.com"
  db_port     = var.db_port      # "5432"
  db_name     = var.db_name      # "moodle"
  db_user     = var.db_user      # "moodle"
  db_password = var.db_password  # (sensitive)
})
```

No `user_data.sh`:
```bash
MOODLE_DATABASE_HOST=${db_host}   # substituído em tempo de plan
MOODLE_DATABASE_PASSWORD=${db_password}
```

**Resultado**: o script que chega na EC2 já tem os valores reais do RDS embutidos.

</details>

---

### Pergunta 25
**O que é `sensitive = true`? O que ele impede?**

<details>
<summary>👉 Ver resposta</summary>

Marca uma variável como sensível no Terraform.

**O que impede:**
- O valor **não aparece** no output de `terraform plan` ou `terraform apply`
- Aparece como `(sensitive value)` nos logs
- Evita que senhas apareçam em CI/CD logs (GitHub Actions)

```hcl
variable "db_password" {
  type      = string
  sensitive = true  # ← o valor fica oculto
}
```

**Importante**: não criptografa o valor no `.tfstate`. O state ainda contém o valor em texto plano — por isso o tfstate também deve ser protegido.

</details>

---

### Pergunta 26
**O que é o `terraform.tfvars`? Por que está no `.gitignore`?**

<details>
<summary>👉 Ver resposta</summary>

O `terraform.tfvars` é um arquivo que fornece **valores concretos** para as variáveis declaradas no `variables.tf`.

Exemplo:
```hcl
db_password      = "MinhaSenh@Forte123"
db_username      = "moodle"
allowed_ssh_cidr = "186.195.234.90/32"
public_key_material = "ssh-rsa AAAA..."
```

**Por que no `.gitignore`:**
- Contém **senhas reais** e **chaves privadas**
- Se commitado, essas credenciais ficam no histórico para sempre
- Usamos `terraform.tfvars.example` com placeholders como documentação segura

</details>

---

### Pergunta 27
**O que é o `versions.tf`? O que `~> 5.0` significa?**

<details>
<summary>👉 Ver resposta</summary>

O `versions.tf` define as **restrições de versão** de Terraform e providers.

```hcl
terraform {
  required_version = ">= 1.5"   # Terraform CLI mínimo
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"        # Provider AWS
    }
  }
}
```

**`~> 5.0` significa:**
- Aceita qualquer versão `>= 5.0` e `< 6.0`
- Ou seja: `5.0`, `5.1`, `5.100` ✅ mas `6.0` ❌
- Permite atualizações de patch/minor sem quebrar a compatibilidade

</details>

---

### Pergunta 28
**O que acontece no `terraform destroy`? Quando usar no Learn Lab?**

<details>
<summary>👉 Ver resposta</summary>

`terraform destroy` remove **todos os recursos** gerenciados pelo Terraform na ordem correta (dependências primeiro).

Lê o `.tfstate`, chama a API da AWS para deletar cada recurso e atualiza o state.

**No Learn Lab — usar SEMPRE ao encerrar a sessão:**
- As credenciais expiram em ~4h
- Recursos deixados ativos **consomem créditos** mesmo sem uso
- O RDS `db.t3.micro` custa ~$13/mês rodando parado
- Com `skip_final_snapshot = true`, o destroy não trava

```bash
cd terraform
terraform destroy -auto-approve
```

</details>

---

## 4. EC2 e user_data

### Pergunta 29
**O que é o `user_data`? Quando ele é executado?**

<details>
<summary>👉 Ver resposta</summary>

`user_data` é um script (bash ou cloud-init) que a EC2 executa **automaticamente no primeiro boot**, como root.

**Fluxo:**
1. `terraform apply` cria a instância e envia o `user_data`
2. EC2 inicia o sistema operacional
3. `cloud-init` detecta o `user_data` e executa o script
4. Script instala Docker, configura o ambiente, sobe o Moodle
5. Nunca mais executa (apenas no **primeiro boot**)

**Logs:** `/var/log/cloud-init-output.log` ou `/var/log/user-data.log`

</details>

---

### Pergunta 30
**O que faz `set -euo pipefail`?**

<details>
<summary>👉 Ver resposta</summary>

São opções de segurança do bash:

| Opção | Significado |
|---|---|
| `-e` | **Exit on error**: para o script se qualquer comando falhar (exit ≠ 0) |
| `-u` | **Unset variables**: erro se usar variável não definida |
| `-o pipefail` | **Pipe fail**: se qualquer comando em um pipe falhar, o pipe inteiro falha |

**Por que importante:**

Sem `-e`, se `dnf install docker` falhar, o script continua e tenta `docker compose up` → erro confuso.

Com `-e`, o script para imediatamente na primeira falha → fácil de debugar no log.

</details>

---

### Pergunta 31
**Por que `dnf` e não `apt-get`?**

<details>
<summary>👉 Ver resposta</summary>

Depende da **distribuição Linux**:

| Distro | Gerenciador |
|---|---|
| Amazon Linux 2023, RHEL, Fedora, CentOS | `dnf` (ou `yum`) |
| Ubuntu, Debian | `apt-get` |

O Amazon Linux 2023 é baseado em Fedora/RHEL → usa `dnf`.

Se usássemos Ubuntu (`apt-get`) e escolhêssemos a AMI do Amazon Linux, o script falharia na primeira linha.

**Por isso também usamos AMI via data source** (filtro `al2023-ami-*`) e não hardcoded — se mudarmos a AMI, o script precisa mudar junto.

</details>

---

### Pergunta 32
**O que é AMI? Por que usar data source em vez de ID hardcoded?**

<details>
<summary>👉 Ver resposta</summary>

**AMI (Amazon Machine Image)**: imagem de disco pré-configurada usada para criar instâncias EC2. Contém o SO, aplicações pré-instaladas, configurações.

**Por que data source:**
- IDs de AMI são **específicos por região**: `ami-0abc123` em `us-east-1` não existe em `us-west-2`
- AMIs são **atualizadas frequentemente** com patches de segurança
- Hardcodar o ID = usar uma imagem desatualizada com vulnerabilidades

```hcl
data "aws_ami" "amazon_linux_2023" {
  most_recent = true
  owners      = ["amazon"]
  filter { name = "name", values = ["al2023-ami-*-x86_64"] }
}
```

Sempre pega a versão mais recente, em qualquer região.

</details>

---

### Pergunta 33
**O que é o LabInstanceProfile? Por que a EC2 precisa dele?**

<details>
<summary>👉 Ver resposta</summary>

Um **IAM Instance Profile** é um "crachá" que você coloca na EC2 para dar permissões AWS a ela.

Sem o Instance Profile, a EC2 não consegue:
- Baixar imagens do ECR (Elastic Container Registry)
- Acessar o S3
- Enviar logs para o CloudWatch
- Usar o SSM Session Manager (SSH sem chave)

O `LabInstanceProfile` tem a `LabRole` associada, que contém as permissões necessárias para o ambiente Learn Lab.

```hcl
data "aws_iam_instance_profile" "lab_role" {
  name = "LabInstanceProfile"
}
resource "aws_instance" "moodle" {
  iam_instance_profile = data.aws_iam_instance_profile.lab_role.name
}
```

</details>

---

### Pergunta 34
**O que é cloud-init? Relação com `user_data`?**

<details>
<summary>👉 Ver resposta</summary>

**cloud-init** é um serviço padrão de inicialização de instâncias em nuvem. Está presente no Amazon Linux 2023, Ubuntu, etc.

**Fluxo cloud-init:**
1. Instância inicia
2. cloud-init contacta o **metadata service** (`169.254.169.254`) para obter o `user_data`
3. Executa o script encontrado
4. Registra logs em `/var/log/cloud-init-output.log`

Ou seja: **cloud-init é o executor do user_data**. O user_data é o script; o cloud-init é quem o dispara.

</details>

---

## 5. RDS e Banco de Dados

### Pergunta 35
**O que é RDS? Diferença de rodar PostgreSQL no EC2?**

<details>
<summary>👉 Ver resposta</summary>

**RDS (Relational Database Service)**: banco de dados gerenciado pela AWS. A AWS cuida de: instalação, patches, backups, failover, monitoramento.

| | RDS | PostgreSQL no EC2 |
|---|---|---|
| Manutenção | ✅ AWS gerencia | ❌ Você gerencia |
| Backups | ✅ Automáticos | ❌ Você configura |
| Multi-AZ | ✅ Um clique | ❌ Complexo de configurar |
| Custo | Mais caro | Mais barato |
| Acesso ao SO | ❌ Sem acesso | ✅ Acesso total |

Para produção: **RDS** (menos trabalho operacional).
Para aprendizado/desenvolvimento: PostgreSQL no EC2 ou Docker.

</details>

---

### Pergunta 36
**Por que `skip_final_snapshot = true`? O que acontece sem isso?**

<details>
<summary>👉 Ver resposta</summary>

Quando você deleta um RDS, a AWS por padrão exige criar um **snapshot final** (backup) antes de deletar — isso **bloqueia** o `terraform destroy`.

Com `skip_final_snapshot = true`: o RDS é deletado **sem criar snapshot**, `terraform destroy` funciona sem travar.

**Em produção**: `skip_final_snapshot = false` + nome do snapshot definido (protege contra delete acidental).

**No Learn Lab**: sempre `true` — não queremos pagar por snapshots e precisamos destruir rápido.

</details>

---

### Pergunta 37
**O que é um DB Subnet Group? Por que precisa de 2 AZs?**

<details>
<summary>👉 Ver resposta</summary>

Um **DB Subnet Group** é uma coleção de subnets (em AZs diferentes) onde o RDS pode ser colocado.

**Por que 2 AZs:**
- O RDS precisa de pelo menos 2 subnets em AZs diferentes para suportar **failover automático** (Multi-AZ)
- Mesmo sem Multi-AZ ativo, a AWS exige esse mínimo para criação do subnet group
- É uma limitação de design do serviço RDS

```hcl
resource "aws_db_subnet_group" "main" {
  subnet_ids = [
    var.private_subnet_az1_id,  # us-east-1a
    var.private_subnet_az2_id   # us-east-1b
  ]
}
```

</details>

---

### Pergunta 38
**O que é Multi-AZ no RDS? Por que não habilitamos?**

<details>
<summary>👉 Ver resposta</summary>

**Multi-AZ**: a AWS mantém uma **réplica síncrona** do banco em outra AZ. Se a AZ principal falhar, o failover é automático (~60 segundos).

**Por que não habilitamos:**
- Dobra o custo (`db.t3.micro` = ~$13/mês → ~$26/mês com Multi-AZ)
- Créditos do Learn Lab são limitados ($100 por aluno)
- Para fins educacionais, alta disponibilidade não é requisito

**Em produção**: Multi-AZ é **obrigatório** para qualquer banco crítico.

</details>

---

## 6. CI/CD e GitHub Actions

### Pergunta 39
**O que é CI/CD?**

<details>
<summary>👉 Ver resposta</summary>

**CI — Continuous Integration**: integração contínua. A cada push, testes e validações rodam automaticamente para detectar erros o quanto antes.

**CD — Continuous Delivery/Deployment**: entrega/deploy contínuos. O software validado é automaticamente preparado (ou publicado) para produção.

No nosso projeto:
- **CI**: `terraform-validate.yml` valida o código a cada push em `terraform/**`
- **CI**: `docker-lint.yml` analisa o Dockerfile a cada push
- **CD (parcial)**: `terraform-plan.yml` gera o plano (o `apply` é manual no Learn Lab)

</details>

---

### Pergunta 40
**O que é `workflow_dispatch`? Por que usamos no terraform-plan?**

<details>
<summary>👉 Ver resposta</summary>

`workflow_dispatch` é um trigger que permite disparar o workflow **manualmente** pela interface do GitHub Actions (botão "Run workflow").

**Por que no terraform-plan:**
- O `terraform apply` não é automatizado (poderia criar recursos caros sem querer)
- O aluno **decide quando** rodar o plan (quando tem credenciais ativas do Learn Lab)
- Pode passar inputs (ex: a URL do Moodle no health-check)

```yaml
on:
  workflow_dispatch:  # manual
  pull_request:       # automático em PRs
    paths:
      - 'terraform/**'
```

</details>

---

### Pergunta 41
**O que são GitHub Secrets? Por que as credenciais AWS ficam lá?**

<details>
<summary>👉 Ver resposta</summary>

**GitHub Secrets** são variáveis criptografadas armazenadas no repositório. Ficam **inacessíveis no código** e aparecem como `***` nos logs.

```yaml
- name: Configurar credenciais AWS
  uses: aws-actions/configure-aws-credentials@v4
  with:
    aws-access-key-id: ${{ secrets.AWS_ACCESS_KEY_ID }}  # ← secret
    aws-secret-access-key: ${{ secrets.AWS_SECRET_ACCESS_KEY }}
    aws-session-token: ${{ secrets.AWS_SESSION_TOKEN }}
```

**Por que não no código:**
- O repositório é público (ou pode ser acessado)
- Credenciais no código = comprometidas imediatamente
- Secrets são criptografados em repouso e só descriptografados durante execução

No nosso projeto: 7 secrets configurados (3 AWS + 4 Terraform vars).

</details>

---

### Pergunta 42
**O que faz `terraform fmt -check`? O que acontece se falhar?**

<details>
<summary>👉 Ver resposta</summary>

`terraform fmt` **formata** o código Terraform seguindo o padrão canônico (indentação, alinhamento).

`terraform fmt -check` **verifica** sem modificar — retorna exit code 1 se houver diferenças.

No `terraform-validate.yml`:
```yaml
- name: Terraform Format Check
  run: terraform fmt -check -recursive
```

Se falhar → o job falha → o PR não pode ser mergeado (se configurado como required check).

**Por que importante:** código formatado de forma consistente é mais fácil de revisar e comparar em diffs.

</details>

---

### Pergunta 43
**O que é o hadolint?**

<details>
<summary>👉 Ver resposta</summary>

**Hadolint** é um linter estático para Dockerfiles. Analisa o Dockerfile e aponta problemas comuns:

| Regra | Problema |
|---|---|
| `DL3008` | `apt-get install` sem versões pinadas |
| `DL3059` | Múltiplos `RUN` consecutivos (deveria ser um só) |
| `DL3007` | `FROM latest` (tag instável) |

No nosso projeto:
```yaml
- name: Lint do Dockerfile com hadolint
  run: docker run --rm -i hadolint/hadolint < docker/Dockerfile
```

Adicionamos `# hadolint ignore=DL3008` onde a regra não se aplica (libs de dev sem versão pinada é aceitável).

</details>

---

### Pergunta 44
**O que significa `terraform init -backend=false`?**

<details>
<summary>👉 Ver resposta</summary>

`-backend=false` desabilita a configuração do **backend** (onde o tfstate é armazenado).

Por padrão, o `terraform init` tenta configurar o backend (local ou remoto). No GitHub Actions, não há backend remoto configurado.

Sem `-backend=false`:
- O init tentaria configurar um backend que não existe
- Poderia pedir credenciais para S3 ou outro backend remoto

Com `-backend=false`:
- Init apenas baixa providers e módulos
- Terraform Plan roda em modo "read-only" sem salvar state
- Perfeito para validação em CI

</details>

---

## 7. Segurança

### Pergunta 45
**O que é princípio do menor privilégio? Cite 2 exemplos do projeto.**

<details>
<summary>👉 Ver resposta</summary>

**Princípio do menor privilégio**: dar a cada usuário/serviço apenas **as permissões mínimas** necessárias para sua função.

**2 exemplos do projeto:**

1. **SG-RDS aceita apenas SG-EC2** (não `0.0.0.0/0`):
   - O banco aceita conexões somente da EC2 do Moodle
   - Nenhum outro recurso da rede pode acessar o banco

2. **SSH restrito ao IP do administrador** (`186.195.234.90/32`):
   - A porta 22 só aceita conexões de um IP específico
   - Não abre SSH para qualquer pessoa na internet

Outros exemplos: `publicly_accessible = false`, usar LabRole via data source (sem criar novas roles).

</details>

---

### Pergunta 46
**Por que `Admin1234!` não deve ser default em variável sensitive?**

<details>
<summary>👉 Ver resposta</summary>

**Dois problemas:**

1. **Exposição**: o default fica visível no código (e histórico do git). Qualquer pessoa com acesso ao repositório sabe a senha
2. **Negligência**: operadores podem esquecer de substituir o default → produção com senha fraca e conhecida

**Correto:**
```hcl
variable "moodle_admin_password" {
  type      = string
  sensitive = true
  # SEM default → obriga o operador a fornecer explicitamente
}
```

Assim o `terraform apply` falha com erro claro se a senha não for informada, em vez de usar silenciosamente uma senha fraca.

</details>

---

### Pergunta 47
**O que é `.gitignore`? Cite 4 tipos de arquivo que bloqueamos.**

<details>
<summary>👉 Ver resposta</summary>

`.gitignore` é um arquivo que instrui o git a **não rastrear** determinados arquivos ou padrões.

**4 tipos bloqueados no nosso projeto:**

| Padrão | Por quê |
|---|---|
| `.env` / `.env.*` | Contém senhas do banco e do Moodle |
| `*.tfvars` | Contém credenciais e chaves SSH do Terraform |
| `*.tfstate` | Contém IDs de recursos e dados sensíveis |
| `*.pem` / `*.key` | Chaves privadas SSH/TLS |
| `.terraform/` | Cache de providers (pesado, não precisa versionar) |

**Importante**: arquivos já commitados continuam rastreados mesmo com o `.gitignore`. É preciso `git rm --cached` para parar de rastrear.

</details>

---

### Pergunta 48
**O que é CIDR? O que significa `186.195.234.90/32`?**

<details>
<summary>👉 Ver resposta</summary>

**CIDR (Classless Inter-Domain Routing)**: notação para definir intervalos de endereços IP.

Formato: `IP/prefixo`
- O **prefixo** define quantos bits são fixos (a "máscara")
- Quanto maior o prefixo, menor a rede

| CIDR | Bits fixos | IPs | Uso |
|---|---|---|---|
| `0.0.0.0/0` | 0 | Todos os IPs | Acesso irrestrito |
| `10.0.0.0/8` | 8 | ~16 milhões | Rede corporativa grande |
| `10.0.1.0/24` | 24 | 256 | Nossa subnet |
| `186.195.234.90/32` | 32 | 1 único IP | Um computador específico |

`186.195.234.90/32` = apenas **um único IP** (meu IP público) pode acessar via SSH.

</details>

---

### Pergunta 49
**Por que credenciais AWS começam com `ASIA` e não `AKIA`? Qual a diferença?**

<details>
<summary>👉 Ver resposta</summary>

| Prefixo | Tipo | Duração |
|---|---|---|
| `AKIA` | **Long-term credentials** (IAM User) | Permanentes até revogação manual |
| `ASIA` | **Temporary credentials** (STS) | Expiram automaticamente (~4h no Learn Lab) |

As credenciais `ASIA` são geradas pelo **AWS STS (Security Token Service)** e incluem obrigatoriamente um `aws_session_token` além do key_id e secret.

**Por que o Learn Lab usa `ASIA`:**
- Mais seguro: expiram automaticamente
- Rastreabilidade: cada sessão tem um token único
- Sem risco de credenciais permanentes expostas

</details>

---

## 8. Arquitetura Geral

### Pergunta 50
**Descreva o fluxo de uma requisição HTTP do usuário até o banco.**

<details>
<summary>👉 Ver resposta</summary>

```
Usuário (navegador)
    ↓ HTTP GET porta 80
Internet (IP público: 3.84.80.155)
    ↓
Internet Gateway (igw-001a3928e4014986c)
    ↓
Route Table pública (rota 0.0.0.0/0 → IGW)
    ↓
Security Group EC2 (verifica: porta 80 permitida de 0.0.0.0/0 ✅)
    ↓
EC2 t3.medium (ip interno: 10.0.1.x, subnet pública 10.0.1.0/24)
    ↓ Docker container Moodle PHP
    ↓ Conexão TCP porta 5432 (dentro da VPC, sem sair para internet)
Security Group RDS (verifica: porta 5432 do SG-EC2 ✅)
    ↓
RDS PostgreSQL 15 (subnet privada 10.0.2.0/24, sem IP público)
    ↓ Resultado da query
EC2 (processa e monta o HTML)
    ↓ Resposta HTTP 200
Usuário
```

</details>

---

### Pergunta 51
**Por que não usamos HTTPS? O que usaríamos em produção?**

<details>
<summary>👉 Ver resposta</summary>

**Por que não:**
- O Learn Lab bloqueia o **ACM (AWS Certificate Manager)** — serviço que gera certificados TLS
- Sem ACM, não há certificado SSL válido
- O projeto é educacional — HTTP é aceito

**Em produção, o fluxo seria:**

```
Internet → CloudFront (CDN + TLS) → ALB (Application Load Balancer)
        → EC2 Auto Scaling Group
```

- **ACM**: gerencia o certificado SSL/TLS (renovação automática)
- **ALB**: faz terminação TLS (descriptografa HTTPS → HTTP interno)
- **CloudFront**: CDN que serve conteúdo estático e adiciona camada de segurança

Ambos bloqueados no Learn Lab.

</details>

---

### Pergunta 52
**O que é DNS no contexto AWS? Por que a EC2 tem um DNS automático?**

<details>
<summary>👉 Ver resposta</summary>

**DNS (Domain Name System)**: traduz nomes para endereços IP.

A AWS gera automaticamente um DNS para EC2 na forma:
```
ec2-3-84-80-155.compute-1.amazonaws.com
   ↑ IP público com pontos trocados por hífens
```

**Por que existe:**
- O IP público pode mudar ao reiniciar a instância
- O DNS sempre aponta para o IP atual
- Mais fácil de usar que memorizar IPs

**Habilitamos com:**
```hcl
resource "aws_vpc" "main" {
  enable_dns_hostnames = true  # ← necessário para DNS automático
}
```

Em produção: usaríamos Route 53 para um domínio real (`moodle.empresa.com`).

</details>

---

### Pergunta 53
**Escalabilidade horizontal vs vertical. O que usamos?**

<details>
<summary>👉 Ver resposta</summary>

| | Vertical (Scale Up) | Horizontal (Scale Out) |
|---|---|---|
| O que é | Máquina maior | Mais máquinas |
| Exemplo | `t3.medium` → `t3.xlarge` | 1 EC2 → 5 EC2s atrás de um ALB |
| Downtime | Pode ter | Zero (rolling deploy) |
| Limite | Hardware máximo disponível | Teoricamente ilimitado |
| Custo | Cresce linearmente | Pode usar spot instances |

**No nosso projeto**: escalabilidade **vertical** (apenas 1 EC2 `t3.medium`).

**Para horizontal**: precisaríamos de ALB + Auto Scaling Group + sessões compartilhadas (Redis/ElastiCache) — pois o Moodle armazena sessões localmente.

</details>

---

### Pergunta 54
**O que é backend remoto no Terraform? Por que não usamos?**

<details>
<summary>👉 Ver resposta</summary>

Por padrão, o `.tfstate` fica **local** (`terraform.tfstate` na máquina). Isso causa problemas em equipe.

**Backend remoto** (ex: S3 + DynamoDB):
- State armazenado no S3 (compartilhado entre devs)
- DynamoDB faz **lock** (evita dois devs rodando `apply` ao mesmo tempo)
- Histórico de versões do state no S3

```hcl
terraform {
  backend "s3" {
    bucket         = "meu-tfstate"
    key            = "moodle/terraform.tfstate"
    region         = "us-east-1"
    dynamodb_table = "terraform-locks"
  }
}
```

**Por que não usamos:**
- O Learn Lab bloqueia criação de buckets S3 com as permissões necessárias
- Projeto individual (sem conflito de state)
- Complexidade desnecessária para fins educacionais

</details>

---

## 9. Gabarito Rápido

| Conceito | Definição em 1 linha |
|---|---|
| **VPC** | Rede privada isolada na AWS |
| **CIDR** | Notação para intervalos de IPs (`10.0.0.0/16`) |
| **Subnet pública** | Subnet com rota para o Internet Gateway |
| **Subnet privada** | Subnet sem rota para internet |
| **Internet Gateway** | Componente que conecta a VPC à internet |
| **Route Table** | Tabela que define para onde o tráfego vai |
| **Security Group** | Firewall stateful por instância |
| **Network ACL** | Firewall stateless por subnet |
| **AZ** | Datacenter físico independente dentro de uma região |
| **IAM** | Controle de identidade e permissões na AWS |
| **Data source** | Lê um recurso existente sem criar |
| **IaC** | Infraestrutura declarada em arquivos versionáveis |
| **terraform init** | Baixa providers e inicializa módulos |
| **terraform plan** | Calcula o diff sem executar |
| **terraform apply** | Executa as mudanças na AWS |
| **terraform destroy** | Remove todos os recursos |
| **tfstate** | Arquivo com o estado atual da infraestrutura |
| **Módulo Terraform** | Conjunto de recursos encapsulados com entradas/saídas |
| **templatefile()** | Injeta variáveis em arquivos de texto no Terraform |
| **sensitive = true** | Oculta o valor no output do terraform |
| **AMI** | Imagem de disco para criar instâncias EC2 |
| **user_data** | Script executado no primeiro boot da EC2 |
| **cloud-init** | Serviço que executa o user_data na inicialização |
| **LabInstanceProfile** | IAM profile pré-existente do Learn Lab |
| **RDS** | Banco de dados gerenciado pela AWS |
| **Multi-AZ** | Réplica síncrona do RDS em outra AZ |
| **DB Subnet Group** | Subnets (2+ AZs) onde o RDS pode ser colocado |
| **CI/CD** | Integração e entrega contínuas via automação |
| **workflow_dispatch** | Trigger para disparar workflow manualmente |
| **GitHub Secrets** | Variáveis criptografadas para uso em CI/CD |
| **hadolint** | Linter estático para Dockerfiles |
| **terraform fmt** | Formata código Terraform no padrão canônico |
| **backend remoto** | tfstate armazenado em S3 (compartilhado em equipe) |
| **Menor privilégio** | Dar apenas as permissões mínimas necessárias |
| **AKIA** | Credencial AWS permanente (IAM User) |
| **ASIA** | Credencial AWS temporária (STS, expira em ~4h) |
| **set -euo pipefail** | Para o script imediatamente em qualquer erro |
| **DNS automático EC2** | `ec2-IP.compute-1.amazonaws.com` gerado pela AWS |
| **Volume nomeado** | Volume gerenciado pelo Docker (mais portável) |
| **depends_on** | Define ordem de criação entre containers/recursos |
| **healthcheck** | Verificação periódica se o serviço está funcionando |

---

> **💡 Dica final:** Pegue qualquer arquivo do projeto e explique o que ele faz em voz alta.  
> Se conseguir explicar o `terraform/modules/networking/main.tf` linha por linha, você domina a prova.
