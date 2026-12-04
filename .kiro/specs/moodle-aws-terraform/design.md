# Design Document — Moodle AWS Terraform

## Overview

Este documento descreve o design técnico para a conclusão e validação do projeto **Moodle AWS Terraform**. O projeto é uma implantação do Moodle 4.x na AWS usando Infrastructure as Code (Terraform), desenvolvida como entregável da Disciplina de DevOPS do Curso de ADS da UniFAAT.

**Escopo deste documento:** a infraestrutura Terraform, os módulos `networking`, `database` e `compute`, os workflows de CI/CD, o ambiente Docker e a suíte de testes de propriedade já estão implementados no repositório. Este design documenta o estado atual verificado e as ações de finalização pendentes.

> ⚠️ **`terraform apply` não foi executado neste projeto e não deve ser executado no contexto desta spec.** Qualquer afirmação sobre comportamento em execução (boot da EC2, Moodle respondendo, health check pós-deploy) é baseada em análise estática do código, não em execução real.

### Status dos Componentes

| Componente | Status |
|---|---|
| Módulos Terraform (`networking`, `database`, `compute`) | ✅ Implementado — `terraform fmt`, `terraform validate` e `terraform plan` passaram |
| Workflows GitHub Actions | ✅ `terraform-plan.yml` executado com sucesso via GitHub Actions; `terraform-validate.yml` validado localmente; `docker-lint.yml` e `health-check.yml` a verificar |
| Ambiente Docker local | ⚠️ Executado com sucesso anteriormente; resultado da última execução a verificar |
| `docs/architecture-design.md` | ✅ Implementado com todas as seções; ajustes pontuais pendentes (ver Pending Actions) |
| Suíte de testes (pytest + Hypothesis) | ✅ 65 testes passaram em execução anterior |
| `# TODO:` nos arquivos Terraform e scripts | ⚠️ Presentes em 10 arquivos `.tf` e `user_data.sh` — remoção pendente (Requisito 1) |

### Restrições do AWS Learn Lab

- Credenciais temporárias com duração de ~4 horas (`AWS_ACCESS_KEY_ID`, `AWS_SECRET_ACCESS_KEY`, `AWS_SESSION_TOKEN`)
- Proibido criar recursos IAM: `aws_iam_role`, `aws_iam_user`, `aws_iam_instance_profile`, `aws_route53_*`, `aws_acm_*`, `aws_cloudfront_*`
- O IAM Instance Profile `LabInstanceProfile` é pré-existente no ambiente — referenciado via `data "aws_iam_instance_profile"`
- Sem HTTPS (sem ACM, sem CloudFront): acesso à aplicação apenas via HTTP na porta 80
- Região fixa: `us-east-1`

---

## Architecture

### Infraestrutura AWS

```mermaid
flowchart TB
    INTERNET["Internet"]
    IGW["Internet Gateway\n${project_name}-igw"]

    subgraph VPC["VPC — var.vpc_cidr (padrão: 10.0.0.0/16)\ndns_support=true, dns_hostnames=true"]
        RT["Route Table pública\n0.0.0.0/0 → IGW\n${project_name}-public-rt"]

        subgraph PUBLIC["Subnet pública — cidrsubnet(vpc_cidr,8,1)\nus-east-1a (AZ[0])"]
            SGEC2["SG EC2\nTCP 80: 0.0.0.0/0\nTCP 22: var.ssh_allowed_cidr\nEgress: irrestrito"]
            EC2["EC2 t3.medium\nAmazon Linux 2023\n(al2023-ami-2023.*-x86_64)\nLabInstanceProfile\ngp3 20GB encrypted\nDocker + Moodle via user_data.sh"]
        end

        subgraph PRIVATEA["Subnet privada A — cidrsubnet(vpc_cidr,8,2)\nus-east-1a (AZ[0])"]
        end

        subgraph PRIVATEB["Subnet privada B — cidrsubnet(vpc_cidr,8,3)\nus-east-1b (AZ[1])"]
        end

        SGRDS["SG RDS\nTCP 5432: somente do SG EC2\nEgress: irrestrito"]
        RDS["RDS PostgreSQL 15\ndb.t3.micro, 20GB gp2\npublicly_accessible=false\nmulti_az=false\nstorage_encrypted=true"]
    end

    INTERNET --> IGW
    IGW --> RT
    RT --> EC2
    EC2 -->|"TCP 5432"| RDS
    SGEC2 -.->|"associado"| EC2
    SGRDS -.->|"associado"| RDS
    PRIVATEA -.->|"DB Subnet Group"| RDS
    PRIVATEB -.->|"DB Subnet Group"| RDS
```

### Módulos Terraform

```mermaid
flowchart LR
    ROOT["terraform/\nmain.tf + variables.tf\n+ versions.tf"]

    ROOT -->|"project_name, vpc_cidr\nssh_allowed_cidr"| NET["modules/networking\nOutputs:\nvpc_id, public_subnet_id\nprivate_subnet_ids\nec2_security_group_id\nrds_security_group_id"]

    ROOT -->|"project_name\nprivate_subnet_ids\nrds_security_group_id\ndb_name, db_username\ndb_password (sensitive)"| DB["modules/database\nOutputs:\nrds_address\nrds_endpoint\nrds_port"]

    ROOT -->|"project_name, aws_region\ninstance_type\npublic_subnet_id\nsecurity_group_id\ndb_host, db_port\ndb_name, db_username\ndb_password (sensitive)\nmoodle_admin_password (sensitive)\nec2_public_key (sensitive)\ngithub_repo_url"| COMPUTE["modules/compute\nOutputs:\nec2_public_dns\nec2_instance_id"]

    NET -->|"public_subnet_id\nec2_security_group_id\nrds_security_group_id\nprivate_subnet_ids"| COMPUTE
    NET -->|"private_subnet_ids\nrds_security_group_id"| DB
    DB -->|"rds_address → db_host\nrds_port → db_port"| COMPUTE

    ROOT -->|"outputs"| OUT["moodle_url\nec2_public_dns\nrds_endpoint"]
```

### Fluxo do `user_data.sh`

```mermaid
flowchart TD
    A["1. #!/bin/bash\nset -euo pipefail"]
    B["2. dnf update -y"]
    C["3. dnf install -y docker git curl"]
    D["4. systemctl enable --now docker"]
    E["5. mkdir -p /usr/local/lib/docker/cli-plugins\ncurl docker-compose v2.29.7\n→ /usr/local/lib/docker/cli-plugins/docker-compose"]
    F["6. chmod +x docker-compose"]
    G["7. Obtém token IMDSv2\nPUT X-aws-ec2-metadata-token-ttl-seconds: 21600"]
    H["8. GET public-hostname\ncom o token IMDSv2"]
    I{PUBLIC_DNS\nvazio?}
    J["exit 1\n'ERRO: nao foi possivel obter\no DNS publico da EC2.'"]
    K["10. git clone --depth 1 \${github_repo_url}\n/opt/implement_Moodle"]
    L["11. cd /opt/implement_Moodle/docker\nCria .env com heredoc\n(db_host, db_port, db_name,\ndb_username, db_password,\nMOODLE_USERNAME=admin,\nMOODLE_PASSWORD=\${moodle_admin_password},\nMOODLE_SITE_NAME=Moodle Challenge,\nMOODLE_WWWROOT=http://\$PUBLIC_DNS)\nchmod 600 .env"]
    M["12. docker compose -f docker-compose.aws.yml\nup -d --build"]

    A --> B --> C --> D --> E --> F --> G --> H --> I
    I -->|"sim"| J
    I -->|"não"| K --> L --> M
```

---

## Components and Interfaces

### Módulo `networking`

**Arquivo:** `terraform/modules/networking/main.tf`

| Recurso | Configuração verificada |
|---|---|
| `aws_vpc.main` | `cidr_block = var.vpc_cidr`, `enable_dns_support = true`, `enable_dns_hostnames = true` |
| `aws_subnet.public` | `cidrsubnet(var.vpc_cidr, 8, 1)`, AZ `names[0]`, `map_public_ip_on_launch = true` |
| `aws_subnet.private_a` | `cidrsubnet(var.vpc_cidr, 8, 2)`, AZ `names[0]` |
| `aws_subnet.private_b` | `cidrsubnet(var.vpc_cidr, 8, 3)`, AZ `names[1]` |
| `aws_internet_gateway.main` | Associado à VPC |
| `aws_route_table.public` | Rota `0.0.0.0/0 → IGW`; associada à subnet pública |
| `aws_security_group.ec2` | Ingress TCP 80 (`0.0.0.0/0`), TCP 22 (`var.ssh_allowed_cidr`); egress irrestrito |
| `aws_security_group.rds` | Ingress TCP 5432 somente de `aws_security_group.ec2.id`; egress irrestrito |

**Data source:** `data "aws_availability_zones" "available" { state = "available" }` — AZs obtidas dinamicamente.

**Outputs exportados:** `vpc_id`, `public_subnet_id`, `private_subnet_ids` (lista com private_a e private_b), `ec2_security_group_id`, `rds_security_group_id`.

### Módulo `database`

**Arquivo:** `terraform/modules/database/main.tf`

| Atributo | Valor verificado |
|---|---|
| `engine` | `"postgres"` |
| `engine_version` | `"15"` |
| `instance_class` | `"db.t3.micro"` |
| `allocated_storage` | `20` (GB) |
| `storage_type` | `"gp2"` |
| `publicly_accessible` | `false` |
| `multi_az` | `false` |
| `storage_encrypted` | `true` |
| `backup_retention_period` | `0` |
| `auto_minor_version_upgrade` | `true` |
| `skip_final_snapshot` | `true` |
| `deletion_protection` | `false` |

**DB Subnet Group:** usa `var.private_subnet_ids` (as duas subnets privadas do módulo networking).

**Outputs exportados:** `rds_address`, `rds_endpoint`, `rds_port`.

### Módulo `compute`

**Arquivo:** `terraform/modules/compute/main.tf`

**Data sources:**

| Data source | Configuração verificada |
|---|---|
| `aws_ami.amazon_linux` | `most_recent = true`, `owners = ["amazon"]`, filtros `al2023-ami-2023.*-x86_64` e `architecture = x86_64` |
| `aws_iam_instance_profile.lab_role` | `name = "LabInstanceProfile"` (**não** `LabRole`) |

**Instância EC2:**

| Atributo | Valor verificado |
|---|---|
| `instance_type` | `var.instance_type` (default `t3.medium` em `variables.tf` raiz) |
| `associate_public_ip_address` | `true` |
| `iam_instance_profile` | `data.aws_iam_instance_profile.lab_role.name` |
| `user_data_replace_on_change` | `true` |
| `root_block_device.volume_size` | `20` |
| `root_block_device.volume_type` | `"gp3"` |
| `root_block_device.encrypted` | `true` |
| `root_block_device.delete_on_termination` | `true` |

**templatefile:** `user_data.sh` recebe as variáveis `github_repo_url`, `db_host`, `db_port`, `db_name`, `db_username`, `db_password`, `moodle_admin_password`.

**Outputs exportados:** `ec2_public_dns` (`aws_instance.moodle.public_dns`), `ec2_instance_id`.

### `user_data.sh`

**Arquivo:** `terraform/modules/compute/user_data.sh`

Passos na ordem do arquivo:

1. `#!/bin/bash` + `set -euo pipefail` (exit imediato em erro, variável não definida ou falha de pipe)
2. `dnf update -y` — atualiza pacotes do sistema
3. `dnf install -y docker git curl` — instala dependências
4. `systemctl enable --now docker` — ativa e inicia o Docker
5. `mkdir -p /usr/local/lib/docker/cli-plugins` + `curl` instala Docker Compose v2.29.7 de `github.com/docker/compose/releases/download/v2.29.7/docker-compose-linux-x86_64`
6. `chmod +x` no binário do Docker Compose
7. Obtém token IMDSv2: `curl -fsS -X PUT -H "X-aws-ec2-metadata-token-ttl-seconds: 21600" http://169.254.169.254/latest/api/token`
8. Obtém DNS público: `curl -fsS -H "X-aws-ec2-metadata-token: $TOKEN" http://169.254.169.254/latest/meta-data/public-hostname`
9. Verifica `PUBLIC_DNS`: `if [ -z "$PUBLIC_DNS" ]; then echo "ERRO: nao foi possivel obter o DNS publico da EC2."; exit 1; fi`
10. `git clone --depth 1 "${github_repo_url}" /opt/implement_Moodle`
11. `cd /opt/implement_Moodle/docker`; cria `.env` via heredoc com as variáveis interpoladas pelo `templatefile`; `chmod 600 .env`
12. `docker compose -f docker-compose.aws.yml up -d --build`

**Atenção de segurança:** `templatefile()` interpola `db_password` e `moodle_admin_password` diretamente no conteúdo do script. Os valores ficam armazenados no `terraform.tfstate` em texto plano (atributo `user_data` da instância) e ficam acessíveis via endpoint de metadados da EC2. `sensitive = true` nas variáveis oculta os valores nos logs do CLI (`terraform plan`/`apply`), mas **não impede** que apareçam no `tfstate` ou no user data da instância. O `.gitignore` cobre `*.tfstate` e `*.tfstate.backup`.

### `docker/entrypoint.sh`

Ponto de entrada do contêiner Moodle. Fluxo:

1. Loop de até 60 tentativas (× 5s = 5 minutos máximo) aguardando o PostgreSQL aceitar conexões via `php -r 'fsockopen(...)'`
2. Se o PostgreSQL não responder após 60 tentativas: `echo "ERRO: PostgreSQL indisponível após 5 minutos."` + `exit 1`
3. Se `config.php` não existe (primeira execução): executa `php admin/cli/install.php` com as variáveis de ambiente (`--dbtype=pgsql`, `--lang=pt_br`, todas as variáveis de conexão e credenciais do Moodle)
4. `exec apache2-foreground`

### `docker/docker-compose.aws.yml`

Serviço único `moodle` para o ambiente AWS:

| Configuração | Valor |
|---|---|
| `build.context` | `.` (diretório `docker/`) |
| `build.dockerfile` | `Dockerfile` |
| `container_name` | `moodle` |
| `restart` | `unless-stopped` |
| `ports` | `"80:80"` |
| `env_file` | `.env` (gerado pelo `user_data.sh`) |
| `environment.MOODLE_DATABASE_TYPE` | `pgsql` |
| `volumes` | `moodle_data:/var/www/html`, `moodle_www:/var/moodledata` |

### Workflows de CI/CD

**Arquivo:** `.github/workflows/`

| Workflow | Trigger | Passos principais | Status |
|---|---|---|---|
| `terraform-validate.yml` | `push`/`pull_request` para `main` com mudanças em `terraform/**` | `terraform init -backend=false`, `terraform fmt -check -recursive`, `terraform validate` | ✅ Comandos equivalentes passaram localmente; execução no GitHub Actions a verificar |
| `terraform-plan.yml` | `workflow_dispatch` | Configura credenciais AWS, `aws sts get-caller-identity`, `terraform init -backend=false`, `terraform fmt -check`, `terraform validate`, `terraform plan -input=false` | ✅ Executado com sucesso via GitHub Actions |
| `docker-lint.yml` | `push`/`pull_request` com mudanças em `docker/**` | `hadolint` no `docker/Dockerfile`, `docker compose config --quiet` | ⚠️ Execução via CI não confirmada |
| `health-check.yml` | `workflow_dispatch` com input `moodle_url` | `chmod +x scripts/health-check.sh`, executa o script com a URL do input | ⚠️ Requer EC2 em execução; `terraform apply` não foi executado |

### Suíte de Testes

**Arquivos de teste:** 9 arquivos em `tests/`

| Arquivo | Propriedades (`@given`) | O que testa |
|---|---|---|
| `test_dockerfile_extensions.py` | P1 | Extensões PHP obrigatórias no Dockerfile |
| `test_todo_comments.py` | P2 | Arquivos de config em `docker/` e `terraform/` **contêm** `# TODO:` |
| `test_gitignore_patterns.py` | P3, P4 | Padrões sensíveis no `.gitignore`; `git check-ignore` para nomes sensíveis |
| `test_terraform_module_structure.py` | P5 | Três arquivos obrigatórios em cada módulo Terraform |
| `test_workflow_step_comments.py` | P6 | Todos os steps `run:` nos workflows têm campo `name:` |
| `test_docs_exist.py` | P7 | Arquivos de documentação obrigatórios existem em `docs/` |
| `test_compose_no_hardcoded_creds.py` | P8 | Variáveis de credencial no `docker-compose.yml` usam interpolação `${VAR}` |
| `test_health_check.py` | P9, P10 | Argumento URL e pragma `set -euo pipefail` no `health-check.sh` |
| `test_architecture_template_sections.py` | P11 | Seções obrigatórias no `architecture-design-template.md` |

**Dependências** (de `pyproject.toml`): `pytest>=7.0`, `hypothesis>=6.0`, `pyyaml>=6.0`

**Fixture compartilhada:** `conftest.py` define `repo_root()` retornando `Path(__file__).parent.parent`. Os testes existentes resolvem o caminho diretamente via `Path(__file__).parent.parent` e continuam funcionando — a fixture é aditiva.

---

## Data Models

### Variáveis Terraform (raiz — `terraform/variables.tf`)

| Variável | Tipo | Default | `sensitive` |
|---|---|---|---|
| `aws_region` | `string` | `"us-east-1"` | não |
| `project_name` | `string` | `"moodle-challenge"` | não |
| `vpc_cidr` | `string` | `"10.0.0.0/16"` | não |
| `ec2_instance_type` | `string` | `"t3.medium"` | não |
| `ec2_public_key` | `string` | — (obrigatória) | **sim** |
| `ssh_allowed_cidr` | `string` | — (obrigatória) | não |
| `db_name` | `string` | `"moodle"` | não |
| `db_username` | `string` | `"moodleadmin"` | não |
| `db_password` | `string` | — (obrigatória) | **sim** |
| `moodle_admin_password` | `string` | — (obrigatória) | **sim** |
| `github_repo_url` | `string` | `"https://github.com/Pablao02/implement_Moodle.git"` | não |

**Nota:** `terraform.tfvars.example` documenta 10 das 11 variáveis. `github_repo_url` **está ausente** do arquivo, mas tem `default` definido — funciona sem estar no `.example`. É uma lacuna de documentação, não um bloqueio funcional.

### Variáveis de Ambiente do Contêiner Moodle

| Variável | Origem (ambiente AWS) | Origem (ambiente local) |
|---|---|---|
| `MOODLE_DATABASE_HOST` | Interpolada pelo `templatefile` → `.env` gerado por `user_data.sh` | `docker/.env` (do `.env.example`) |
| `MOODLE_DATABASE_PORT_NUMBER` | Interpolada pelo `templatefile` → `.env` | `docker/.env` |
| `MOODLE_DATABASE_NAME` | Interpolada pelo `templatefile` → `.env` | `docker/.env` |
| `MOODLE_DATABASE_USER` | Interpolada pelo `templatefile` → `.env` | `docker/.env` |
| `MOODLE_DATABASE_PASSWORD` | Interpolada pelo `templatefile` → `.env` | `docker/.env` |
| `MOODLE_USERNAME` | Hard-coded como `admin` no `user_data.sh` | `docker/.env` |
| `MOODLE_PASSWORD` | Interpolada pelo `templatefile` → `.env` | `docker/.env` |
| `MOODLE_SITE_NAME` | Hard-coded como `Moodle Challenge` no `user_data.sh` | `docker/.env` |
| `MOODLE_WWWROOT` | `http://$PUBLIC_DNS` (obtido via IMDSv2) → `.env` | `docker/.env` (ex: `http://localhost:8080`) |
| `MOODLE_DATABASE_TYPE` | `pgsql` (declarado no `docker-compose.aws.yml`) | `pgsql` (declarado no `docker-compose.yml`) |

### Convenções de Nomenclatura

- Recursos AWS nomeados como `${var.project_name}-*` (ex: `moodle-challenge-vpc`, `moodle-challenge-ec2-sg`)
- Data source do instance profile: identificador Terraform `lab_role`, valor `name = "LabInstanceProfile"`
- Chave SSH: `${var.project_name}-key`

---

## Correctness Properties

*A property is a characteristic or behavior that should hold true across all valid executions of a system — essentially, a formal statement about what the system should do. Properties serve as the bridge between human-readable specifications and machine-verifiable correctness guarantees.*

As 11 propriedades abaixo estão implementadas como funções `@given` (Hypothesis) na suíte de testes. Cada uma executa até `max_examples=100` exemplos gerados pela estratégia configurada.

---

### Property 1: Dockerfile instala todas as extensões PHP obrigatórias

**P1 — `test_dockerfile_installs_mandatory_php_extension`** (`test_dockerfile_extensions.py`)

*Para qualquer* extensão da lista obrigatória do Moodle 4.x (`mbstring`, `curl`, `zip`, `simplexml`, `intl`, `pdo_pgsql`, `gd`, `opcache`, `sodium`), o Dockerfile deve conter uma instrução explícita de instalação via `docker-php-ext-install` ou `pecl install`.

**Estratégia Hypothesis:** `st.sampled_from(MANDATORY_EXTENSIONS)` — amostra de uma lista de 9 extensões fixas.

**Nota de cobertura:** 9 valores distintos possíveis. Com `max_examples=100`, Hypothesis amostrará repetidamente os mesmos 9 valores. A propriedade é verificada de forma exaustiva para todos os 9 valores no primeiro ciclo; os 100 exemplos incluem repetições.

**Validates: Requirements 7.1**

---

### Property 2: Arquivos de configuração contêm `# TODO:`

**P2 — `test_config_files_have_todo_comment`** (`test_todo_comments.py`)

*Para qualquer* arquivo de configuração (extensões `.yml`, `.yaml`, `.tf`, `.sh`, `.env.example`) presente em `docker/` e `terraform/` (exceto `terraform/versions.tf`, que está em `_EXCLUDED_FILES`), o arquivo deve conter ao menos uma linha com `# TODO:`.

**Estratégia Hypothesis:** `st.sampled_from(_CONFIG_FILES)` — amostra dos arquivos coletados pelo `_collect_config_files()`.

**⚠️ Trade-off crítico:** Esta propriedade testa que os arquivos de configuração **contêm** `# TODO:`. O Requisito 1 exige **remover** os `# TODO:` de 10 arquivos `.tf` e do `user_data.sh`. Remover esses marcadores **quebra a P2**. A remoção exige atualizar ou remover este teste simultaneamente.

**Validates: Requirements 1.1, 1.2, 1.3**

---

### Property 3: `.gitignore` cobre todos os padrões sensíveis

**P3 — `test_gitignore_covers_sensitive_patterns`** (`test_gitignore_patterns.py`)

*Para qualquer* padrão sensível da lista (`*.tfvars`, `terraform.tfstate`, `terraform.tfstate.backup`, `.env`, `*.pem`, `*.key`, `id_rsa`), o arquivo `.gitignore` deve conter uma linha correspondente.

**Estratégia Hypothesis:** `st.sampled_from(SENSITIVE_PATTERNS)` — amostra de uma lista de 7 padrões fixos.

**Nota de cobertura:** 7 valores distintos possíveis. Com `max_examples=100`, todos os 7 padrões são verificados repetidamente.

**Validates: Requirements 8.5, 8.6**

---

### Property 4: Git ignora arquivos com nomes sensíveis

**P4 — `test_git_ignores_sensitive_filenames`** (`test_gitignore_patterns.py`)

*Para qualquer* nome de arquivo gerado que corresponda aos padrões `*.pem`, `*.key`, `terraform.tfstate` ou `id_rsa`, o comando `git check-ignore --quiet` deve retornar exit code 0 (arquivo ignorado pelo Git).

**Estratégia Hypothesis:** `st.one_of(_pem_names, _key_names, _tfstate_name, _id_rsa_name)` — gera nomes de arquivo compostos por caracteres alfanuméricos e hífens/underscores, com as extensões/nomes sensíveis. Nomes gerados não devem colidir com arquivos existentes no repositório (`assume(not target_path.exists())`).

**Nota de cobertura:** Ampla diversidade de inputs para nomes `.pem` e `.key`; `terraform.tfstate` e `id_rsa` são valores fixos. O teste cria temporariamente o arquivo no repositório para que o `git check-ignore` possa avaliá-lo, e o remove ao final.

**Validates: Requirements 8.5, 8.6**

---

### Property 5: Cada módulo Terraform contém os três arquivos obrigatórios

**P5 — `test_terraform_module_has_required_files`** (`test_terraform_module_structure.py`)

*Para qualquer* módulo Terraform do conjunto `{networking, compute, database}`, o diretório `terraform/modules/{módulo}/` deve conter os arquivos `main.tf`, `variables.tf` e `outputs.tf`.

**Estratégia Hypothesis:** `st.sampled_from(["networking", "compute", "database"])` — amostra de 3 valores fixos.

**Nota de cobertura:** 3 valores distintos possíveis. Com `max_examples=100`, os 3 módulos são verificados repetidamente.

**Validates: Requirements 9.1**

---

### Property 6: Todos os steps `run:` nos workflows têm campo `name:`

**P6 — `test_all_run_steps_have_name`** (`test_workflow_step_comments.py`)

*Para qualquer* step com chave `run:` em qualquer workflow YAML em `.github/workflows/*.yml`, o step deve ter um campo `name:` não vazio.

**Estratégia Hypothesis:** `st.sampled_from(RUN_STEPS)` — amostra da lista de tuplas `(workflow_path, job_name, step_index, step)` coletada em tempo de carregamento.

**Nota de cobertura:** O número de valores distintos depende do total de steps `run:` encontrados nos 4 arquivos de workflow. Cada combinação `(arquivo, job, índice)` é um valor único na lista.

**Validates: Requirements 5.3, 5.6**

---

### Property 7: Arquivos de documentação obrigatórios existem em `docs/`

**P7 — `test_required_docs_exist`** (`test_docs_exist.py`)

*Para qualquer* arquivo da lista de documentação obrigatória (`architecture-design-template.md`, `architecture.md`, `aws-learn-lab-setup.md`, `terraform-guide.md`, `troubleshooting.md`, `evaluation-rubric.md`, `security-practices.md`), o arquivo deve existir em `docs/`.

**Estratégia Hypothesis:** `st.sampled_from(REQUIRED_DOCS)` — amostra de 7 nomes de arquivo fixos.

**Nota de cobertura:** 7 valores distintos. Propriedade verificada exaustivamente; os 100 exemplos incluem repetições.

**Validates: Requirements 9.3**

---

### Property 8: `docker-compose.yml` não contém credenciais em texto literal

**P8 — `test_compose_credential_vars_use_interpolation`** (`test_compose_no_hardcoded_creds.py`)

*Para qualquer* variável de ambiente no `docker-compose.yml` cujo nome contenha um keyword de credencial (`PASSWORD`, `SECRET`, `KEY`, `TOKEN`), o valor declarado deve usar interpolação `${VAR_NAME}` e não um literal hardcoded.

**Estratégia Hypothesis:** `st.sampled_from(_CRED_VARS)` — amostra das tuplas `(nome_var, valor)` coletadas do `docker-compose.yml` em tempo de carregamento.

**Nota de cobertura:** O número de valores distintos depende das variáveis de credencial encontradas no arquivo. Valores `None` ou vazios são considerados seguros (variável sem valor declarado).

**Validates: Requirements 8.5**

---

### Property 9: Script de health check aceita URL como argumento posicional

**P9 — `test_health_check_accepts_url_argument`** (`test_health_check.py`)

*Para qualquer* índice posicional N em `[1..9]`: quando `N=1`, verifica que o script contém o padrão `${1:-http://localhost:8080}`; para qualquer outro valor N (2–9), verifica que o script ainda usa `$1` como argumento URL.

**Estratégia Hypothesis:** `st.integers(min_value=1, max_value=9)` — gera inteiros de 1 a 9 (9 valores distintos possíveis).

**Nota de cobertura:** Com `max_examples=100` sobre apenas 9 valores distintos, a maioria dos 100 exemplos são repetições dos mesmos 9 inteiros. A propriedade é verificada de forma exaustiva para todos os 9 valores no primeiro ciclo, mas os 100 exemplos não representam 100 inputs distintos.

**Validates: Requirements 5.4**

---

### Property 10: Script de health check usa `set -euo pipefail`

**P10 — `test_health_check_uses_set_euo_pipefail`** (`test_health_check.py`)

*Para qualquer* invocação, o script `health-check.sh` deve conter `set -euo pipefail` em alguma linha.

**Estratégia Hypothesis:** `st.just("set -euo pipefail")` — retorna sempre o mesmo valor fixo.

**Nota de cobertura:** `st.just()` retorna sempre o mesmo valor — os 100 exemplos são todos idênticos, sem diversidade de input. Esta propriedade é funcionalmente equivalente a um smoke test verificado 100 vezes. A escolha de `@given` aqui é por uniformidade com o restante da suíte; o valor prático é o mesmo que um teste determinístico.

**Validates: Requirements 5.4**

---

### Property 11: Template de arquitetura contém todas as seções obrigatórias

**P11 — `test_architecture_template_contains_required_sections`** (`test_architecture_template_sections.py`)

*Para qualquer* seção da lista obrigatória (`## Visão Geral`, `## Diagrama de Arquitetura`, `## Decisões de Design`, `## Componentes`, `## Segurança`, `## Escalabilidade`, `## Custo Estimado`), o arquivo `docs/architecture-design-template.md` deve conter o cabeçalho correspondente como linha do arquivo.

**Estratégia Hypothesis:** `st.sampled_from(REQUIRED_SECTIONS)` — amostra de 7 strings fixas.

**Nota de cobertura:** 7 valores distintos. Propriedade verificada exaustivamente para todos os 7 valores; os 100 exemplos incluem repetições.

**Validates: Requirements 2.1, 2.3**

---

## Error Handling

### Scripts Shell

| Mecanismo | Arquivo | Comportamento |
|---|---|---|
| `set -euo pipefail` | `user_data.sh` (linha 3), `health-check.sh` (linha 2), `docker/entrypoint.sh` (linha 3) | Exit imediato em qualquer erro de comando, variável não definida ou falha de pipe |
| Verificação de DNS público | `user_data.sh` (após obter `PUBLIC_DNS`) | `if [ -z "$PUBLIC_DNS" ]; then echo "ERRO: nao foi possivel obter o DNS publico da EC2."; exit 1; fi` |
| Timeout de conexão ao banco | `docker/entrypoint.sh` | Loop de 60 tentativas × 5s; após 60 falhas: `echo "ERRO: PostgreSQL indisponível após 5 minutos."` + `exit 1` |
| Retry do health check | `scripts/health-check.sh` | `MAX_RETRIES=3`, `RETRY_DELAY=30`s entre tentativas; após 3 falhas: `show_diagnosis()` + `exit 1` |

### Terraform

| Situação | Comportamento verificado |
|---|---|
| Variáveis sensíveis sem default (`ec2_public_key`, `db_password`, `moodle_admin_password`) ausentes | Terraform solicita os valores interativamente ou retorna erro de variável ausente — nunca usa valores vazios |
| `sensitive = true` nas variáveis | Oculta valores nos logs do CLI (`terraform plan`/`apply`), mas **não impede** armazenamento no `terraform.tfstate` ou no user data da EC2 |
| `terraform apply` com token AWS expirado | Retorna `ExpiredTokenException` sem fazer alterações parciais na infraestrutura |
| `terraform fmt -check` detecta formatação incorreta | Indica o arquivo problemático e retorna exit code diferente de 0 |

---

## Testing Strategy

### Execução registrada

65 testes pytest passaram em execução anterior. Essa contagem inclui smoke tests determinísticos, testes parametrizados (`@pytest.mark.parametrize`) e as 11 funções Hypothesis (`@given`). Os 65 testes **não** são os 11 testes de propriedade — são o total da suíte completa.

**Propriedades formais:** as 11 funções `@given` (P1–P11) são os testes de propriedade formais descritos na seção Correctness Properties. Cada função executa até `max_examples=100` exemplos gerados pela estratégia configurada.

### Tipos de teste na suíte

| Tipo | Exemplos na suíte | O que cobre |
|---|---|---|
| `@given` (Hypothesis) | P1–P11 (11 funções) | Propriedades universais sobre listas finitas de artefatos |
| `@pytest.mark.parametrize` | Presentes em múltiplos arquivos | Verificação individual de cada item da lista (complementa P1–P11 com mensagens mais diretas) |
| Smoke tests determinísticos | Funções `test_*` sem decorator especial | Existência de arquivos, shebang, conteúdo específico |

### Trade-off do `test_todo_comments.py` (P2)

A P2 verifica que arquivos de configuração em `docker/` e `terraform/` **contêm** `# TODO:`. Isso é intencionado no estado atual do projeto (os TODOs são guias para o aluno).

**Remover os `# TODO:` do escopo do Requisito 1** (10 arquivos `.tf` + `user_data.sh`) **quebra a P2**. A remoção exige uma das seguintes ações simultâneas:

- Atualizar `_EXCLUDED_FILES` em `test_todo_comments.py` para incluir os arquivos limpos; ou
- Remover a P2 e os smoke tests associados se o objetivo for entregar um repositório sem nenhum TODO

### Cobertura por requisito

| Requisito | Coberto por | Tipo |
|---|---|---|
| Req 1 (remoção de TODOs) | P2 (detecta presença — inversamente), grep manual | Smoke |
| Req 2 (architecture-design.md) | P11 (template), smoke tests em `test_docs_exist.py` | Smoke / Property |
| Req 3 (conformidade Terraform) | P5 (estrutura de módulos), `terraform fmt`/`validate` locais | Property / CLI |
| Req 4 (GitHub Secrets) | Sem testes automatizados locais — validado via execução do workflow | Integration |
| Req 5 (CI/CD funcional) | P6 (steps com name:), P9, P10 (health-check script) | Property |
| Req 6 (Docker local) | P8 (sem credenciais hardcoded), smoke tests do compose | Property / Smoke |
| Req 7 (corretude do deploy) | Análise estática do código; sem teste de integração real (`terraform apply` não executado) | Static analysis |
| Req 8 (segurança) | P3, P4 (gitignore), P8 (compose) | Property |
| Req 9 (estrutura do repositório) | P5 (módulos Terraform), P7 (docs), P11 (template) | Property |

### Execução da suíte

```bash
# Instalar dependências
pip install -e ".[test]"

# Executar toda a suíte (modo único, sem watch)
pytest --tb=short

# Executar com saída verbosa para ver cada propriedade
pytest -v
```

---

## Pending Actions

Ações de finalização baseadas em evidência verificada nos arquivos do repositório.

### 1. Remoção dos `# TODO:` no escopo do Requisito 1 ⚠️

**Escopo:** 10 arquivos `.tf` + `user_data.sh` = 11 arquivos. Todos contêm a mesma linha na posição 1: `# TODO: Revise as configuracoes deste arquivo antes de executar o deploy.`

Arquivos afetados:
- `terraform/main.tf`
- `terraform/variables.tf`
- `terraform/modules/networking/main.tf`
- `terraform/modules/networking/variables.tf`
- `terraform/modules/networking/outputs.tf`
- `terraform/modules/database/main.tf`
- `terraform/modules/database/variables.tf`
- `terraform/modules/database/outputs.tf`
- `terraform/modules/compute/variables.tf`
- `terraform/modules/compute/outputs.tf`
- `terraform/modules/compute/user_data.sh`

**Arquivos `.tf` sem TODO (não afetados):** `terraform/versions.tf` (sem TODO por design) e `terraform/modules/compute/main.tf` (sem TODO verificado).

**Ação obrigatória simultânea:** atualizar `test_todo_comments.py` para não quebrar a P2 (ver trade-off na seção Testing Strategy).

### 2. Limpeza de TODOs fora do escopo do Requisito 1 (opcional)

Arquivos fora de `terraform/` que também contêm `# TODO:`:

| Arquivo | Localização do TODO | Natureza |
|---|---|---|
| `docker/entrypoint.sh` | Linha 2 | Revisão antes do deploy |
| `docker/docker-compose.aws.yml` | Linha 1 | Revisão antes do deploy |
| `docker/docker-compose.yml` | Múltiplas linhas | Ajustes opcionais de configuração local |
| `docker/.env.example` | Linha 1 | Instrução para copiar e preencher |
| `docker/Dockerfile` | 2 ocorrências | Extensões opcionais (sugestão) + pgsql nativo |
| `scripts/health-check.sh` | Linha 131 | Sugestão de melhoria opcional |
| `.github/workflows/docker-lint.yml` | Comentários de steps | Sugestões educacionais de extensão |
| `.github/workflows/terraform-validate.yml` | Comentários de steps | Instrução sobre backend remoto futuro |
| `.github/workflows/health-check.yml` | Input padrão | Instrução para substituir pelo DNS da EC2 |

### 3. Correção de `LabRole` → `LabInstanceProfile` em `docs/architecture-design.md`

A seção **Componentes** do arquivo menciona "LabRole" como nome do instance profile da EC2. O valor correto é `LabInstanceProfile` (nome do IAM Instance Profile). `LabRole` é o nome da IAM Role subjacente ao perfil. O código Terraform usa `name = "LabInstanceProfile"` corretamente.

### 4. Adição de `github_repo_url` ao `terraform.tfvars.example` (opcional)

A variável `github_repo_url` está declarada em `terraform/variables.tf` com `default = "https://github.com/Pablao02/implement_Moodle.git"`, mas está ausente do `terraform.tfvars.example`. Funciona sem estar no arquivo de exemplo. Adicioná-la melhora a documentação para outros usuários do template.

### 5. Verificação do ambiente Docker local

O ambiente foi executado com sucesso anteriormente. O resultado da última execução de `docker compose -f docker/docker-compose.yml up -d` está a verificar.

### 6. `terraform apply` não executado

`terraform apply` **não foi executado** neste projeto. O comportamento do deploy (boot da EC2, execução do `user_data.sh`, Moodle respondendo) é baseado em análise estática do código. Executar `terraform apply` está fora do escopo desta spec.
