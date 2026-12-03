# Moodle na AWS — Docker, Terraform e CI/CD

Projeto acadêmico de implementação e automação da plataforma Moodle utilizando Docker, Terraform e AWS Academy Learner Lab.

O objetivo é executar o Moodle localmente em contêineres e preparar uma infraestrutura AWS reproduzível, com provisionamento automatizado por Terraform, banco PostgreSQL gerenciado e validações por GitHub Actions.

**Repositório:** [Pablao02/implement_Moodle](https://github.com/Pablao02/implement_Moodle)

## Tecnologias utilizadas

| Tecnologia | Finalidade |
|---|---|
| Moodle 4.1 | Plataforma de aprendizagem |
| Docker | Containerização da aplicação |
| Docker Compose | Orquestração dos contêineres |
| PostgreSQL 15 | Banco de dados |
| Terraform | Infraestrutura como código |
| AWS EC2 | Hospedagem da aplicação |
| AWS RDS | Banco de dados gerenciado |
| AWS VPC | Isolamento e organização da rede |
| GitHub Actions | Automação de validações e planejamento Terraform |
| Python, pytest e Hypothesis | Testes automatizados |

## Pré-requisitos

- Docker Desktop com Docker Compose v2.
- Terraform 1.5 ou superior.
- AWS CLI v2.
- Git.
- Python 3.8 ou superior.
- Conta AWS Academy Learner Lab para atividades na AWS.

O ambiente AWS Academy possui permissões restritas. A implementação utiliza o instance profile preexistente `LabInstanceProfile`, sem criar novas roles IAM.

Consulte [`docs/aws-learn-lab-setup.md`](docs/aws-learn-lab-setup.md) para orientações sobre o ambiente.

## Estrutura do repositório

```text
.
├── .github/
│   └── workflows/
│       ├── docker-lint.yml
│       ├── health-check.yml
│       ├── terraform-plan.yml
│       └── terraform-validate.yml
├── .kiro/
│   └── specs/
│       └── moodle-aws-terraform/
├── docker/
│   ├── .env.example
│   ├── Dockerfile
│   ├── docker-compose.yml
│   ├── docker-compose.aws.yml
│   └── entrypoint.sh
├── docs/
│   ├── architecture-design.md
│   ├── architecture-design-template.md
│   ├── architecture.md
│   ├── aws-learn-lab-setup.md
│   ├── evaluation-rubric.md
│   ├── security-practices.md
│   ├── terraform-guide.md
│   ├── troubleshooting.md
│   └── img/
├── scripts/
│   └── health-check.sh
├── terraform/
│   ├── modules/
│   │   ├── networking/
│   │   ├── compute/
│   │   └── database/
│   ├── main.tf
│   ├── variables.tf
│   ├── outputs.tf
│   └── versions.tf
├── tests/
├── .gitignore
├── CHALLENGE.md
├── README.md
└── pyproject.toml
```

## Ambiente local com Docker

O ambiente local executa o Moodle com PostgreSQL 15 utilizando Docker Compose.

### 1. Configurar as variáveis

No PowerShell:

```powershell
cd docker
Copy-Item .env.example .env
```

Edite o arquivo `.env` e configure as senhas e demais variáveis necessárias. Não publique esse arquivo no GitHub.

### 2. Iniciar os contêineres

```powershell
docker compose up -d --build
```

### 3. Verificar os serviços

```powershell
docker compose ps
```

Para consultar os logs:

```powershell
docker compose logs -f moodle
```

### 4. Acessar o Moodle

Abra no navegador:

http://localhost:8080

### 5. Verificar a aplicação

Na raiz do repositório:

```powershell
.\scripts\health-check.sh http://localhost:8080
```

O script verifica a resposta HTTP, a página de login e a presença do conteúdo Moodle.

## Infraestrutura AWS com Terraform

A infraestrutura foi organizada em três módulos Terraform.

| Módulo | Responsabilidade |
|---|---|
| `networking` | VPC, subnets, Internet Gateway, route table e Security Groups |
| `compute` | Instância EC2, Key Pair, instance profile e inicialização da aplicação |
| `database` | RDS PostgreSQL e DB Subnet Group |

### Arquitetura implementada

- Região AWS: `us-east-1`.
- VPC: `10.0.0.0/16`.
- Duas subnets públicas em zonas de disponibilidade distintas.
- Duas subnets privadas em zonas de disponibilidade distintas.
- Internet Gateway e rota pública.
- EC2 `t3.micro` com Amazon Linux 2023.
- RDS PostgreSQL 15 `db.t3.micro`.
- RDS sem acesso público.
- Security Group do RDS permitindo TCP 5432 somente a partir do Security Group da EC2.
- Instance profile existente `LabInstanceProfile`.

A EC2 executa Docker e inicia o Moodle por meio do script `user_data.sh`.

### Validar o Terraform

Na raiz do repositório:

```powershell
terraform -chdir=terraform init -backend=false
terraform -chdir=terraform fmt -check -recursive
terraform -chdir=terraform validate
```

### Gerar um plano

Depois de configurar as variáveis necessárias e as credenciais temporárias da AWS:

```powershell
terraform -chdir=terraform plan
```

O comando `plan` apresenta as alterações previstas, sem criar os recursos.

**Atenção:** a execução de `terraform apply` não faz parte das validações descritas acima. Ela deve ocorrer somente após revisar o plano e confirmar as permissões e os custos no AWS Academy Learner Lab.

Consulte [`docs/terraform-guide.md`](docs/terraform-guide.md) para mais detalhes.

## GitHub Actions — CI/CD

O projeto possui workflows para automatizar verificações.

| Workflow | Gatilho | Responsabilidade |
|---|---|---|
| `terraform-validate.yml` | Push, pull request e execução manual | Executa `terraform fmt -check` e `terraform validate` |
| `terraform-plan.yml` | Pull request e execução manual | Configura credenciais AWS, valida e executa `terraform plan`; publica o resultado no PR |
| `docker-lint.yml` | Push e pull request com alterações em `docker/` | Executa Hadolint e valida o Docker Compose |
| `health-check.yml` | Execução manual | Executa o health check para a URL informada |

O workflow Terraform Plan utiliza secrets do GitHub para receber as credenciais temporárias da AWS e as variáveis sensíveis necessárias ao planejamento.

Secrets utilizados:

- `AWS_ACCESS_KEY_ID`
- `AWS_SECRET_ACCESS_KEY`
- `AWS_SESSION_TOKEN`
- `TF_VAR_ec2_public_key`
- `TF_VAR_ssh_allowed_cidr`
- `TF_VAR_db_password`
- `TF_VAR_moodle_admin_password`

Nenhuma credencial deve ser armazenada diretamente nos arquivos do repositório.

O Terraform Plan não executa `terraform apply`.

## Testes automatizados

A suíte utiliza pytest e Hypothesis para validar a estrutura e as configurações do projeto.

Instale as dependências:

```powershell
python -m pip install pytest hypothesis pyyaml
```

Execute os testes:

```powershell
python -m pytest tests/ -v --tb=short
```

A suíte validada nesta etapa apresentou:

**53 testes aprovados, sem falhas.**

Os testes verificam, entre outros aspectos:

- Estrutura dos módulos Terraform.
- Arquivos e extensões obrigatórias do Dockerfile.
- Configurações do Docker Compose.
- Proteção de arquivos sensíveis pelo `.gitignore`.
- Comentários exigidos nos arquivos de configuração do template.
- Existência e estrutura da documentação.
- Configuração dos workflows.
- Funcionamento estrutural do script de health check.

## Documentação

| Documento | Descrição |
|---|---|
| [`docs/architecture-design.md`](docs/architecture-design.md) | Desenho técnico da arquitetura implementada |
| [`docs/architecture.md`](docs/architecture.md) | Arquitetura de referência |
| [`docs/aws-learn-lab-setup.md`](docs/aws-learn-lab-setup.md) | Configuração e limitações do AWS Academy |
| [`docs/terraform-guide.md`](docs/terraform-guide.md) | Guia de utilização do Terraform |
| [`docs/security-practices.md`](docs/security-practices.md) | Boas práticas de segurança |
| [`docs/troubleshooting.md`](docs/troubleshooting.md) | Problemas comuns e soluções |
| [`docs/evaluation-rubric.md`](docs/evaluation-rubric.md) | Critérios de avaliação |

As especificações do projeto estão organizadas em `.kiro/specs/moodle-aws-terraform/`.

## Segurança

- Arquivos `.env` e `terraform.tfvars` não devem ser versionados.
- Arquivos de estado do Terraform devem permanecer protegidos.
- Credenciais temporárias da AWS não devem ser publicadas.
- O acesso SSH deve ser restrito ao CIDR autorizado.
- O banco RDS permanece em subnets privadas.
- O Security Group do banco permite acesso somente pela EC2.

Variáveis Terraform marcadas como `sensitive` não deixam de ser armazenadas no estado. O estado e os dados de inicialização da EC2 também devem ser protegidos.

## Status do projeto

| Entrega | Situação |
|---|---|
| Ambiente Moodle local com Docker | Validado |
| Módulos Terraform | Implementados |
| Formatação e validação Terraform | Aprovadas |
| GitHub Actions Terraform Validate | Validado |
| GitHub Actions Terraform Plan | Executado com sucesso anteriormente |
| Documentação de arquitetura | Atualizada |
| Testes automatizados | 53 aprovados |
| Provisionamento AWS com `terraform apply` | Não executado |

A validação do ambiente local e dos arquivos Terraform não significa que a infraestrutura AWS esteja implantada. O provisionamento em nuvem depende da execução autorizada do Terraform no ambiente AWS Academy.

## Autor

**Pablo Augusto Ramos Sobral**

Projeto acadêmico — Análise e Desenvolvimento de Sistemas.

GitHub: [Pablao02](https://github.com/Pablao02)