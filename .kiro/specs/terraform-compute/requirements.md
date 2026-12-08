# Requirements Document

> Spec gerada com Claude Code (os créditos do Kiro acabaram na spec `terraform-rede-banco`), seguindo o mesmo processo e o steering `.kiro/steering/projeto.md`. Ver `docs/processo-desenvolvimento.md`.

## Introduction

Esta spec implementa o módulo `compute`: a instância EC2 que executa o Moodle em Docker, conectada ao RDS criado na spec `terraform-rede-banco`. O `user_data.sh` instala o Docker, grava os arquivos do Moodle na instância (o repositório é privado, então a EC2 não clona nada), sobe o contêiner e instala o Moodle automaticamente. Também completa os outputs raiz (`ec2_public_dns`).

A entrega deve passar em `terraform fmt -check -recursive`, `terraform validate` e `pytest tests/`. O `terraform plan`, o `apply` e o health check na AWS são executados pelo usuário.

### Escopo de arquivos

- Novos: `terraform/modules/compute/user_data.sh`, `docker/docker-compose.prod.yml`, `.gitattributes`.
- Reescritos (hoje são stubs): `terraform/modules/compute/{main,variables,outputs}.tf`.
- Alterados: `terraform/main.tf`, `terraform/outputs.tf`, `terraform/variables.tf`, `docs/processo-desenvolvimento.md` (só a linha do compute na tabela).
- Fora do escopo: `docker/Dockerfile`, `docker/docker-compose.yml`, workflows de CI, `docs/architecture-design.md`.

---

## Glossary

- **Módulo_Compute**: módulo Terraform em `terraform/modules/compute/`.
- **EC2**: instância `aws_instance` que executa o Moodle.
- **AMI**: imagem do sistema operacional da EC2 (Amazon Linux 2023).
- **Instance_Profile**: perfil IAM já existente no Learn Lab (`LabInstanceProfile`), referenciado via data source, nunca criado.
- **User_Data**: script `user_data.sh` executado uma única vez, como root, no primeiro boot da EC2.
- **IMDSv2**: serviço de metadados da instância, versão 2 (exige token). Usado para descobrir o DNS público da própria EC2.
- **Compose_Prod**: arquivo `docker/docker-compose.prod.yml`, só com o serviço `moodle` (o banco é o RDS).
- **Instalação_CLI**: execução de `admin/cli/install.php` do Moodle em modo não interativo.

---

## Requirements

### Requisito 1 — Instância EC2

**User Story:** Como aluno, quero que o Terraform crie a EC2 do Moodle na subnet pública, para acessar o Moodle pelo DNS público.

#### Critérios de Aceitação

1. THE Módulo_Compute SHALL declarar `aws_instance` com `instance_type = var.ec2_instance_type` (padrão raiz `t3.medium`).
2. THE AMI SHALL ser obtida por `data "aws_ami"` (dono `amazon`, Amazon Linux 2023, `x86_64`, a mais recente), nunca por ID fixo.
3. THE EC2 SHALL ficar na subnet pública e usar o SG da EC2, ambos recebidos do módulo `networking`.
4. THE Módulo_Compute SHALL declarar `aws_key_pair` com `public_key = var.ec2_public_key`.
5. THE EC2 SHALL exigir IMDSv2 (`metadata_options { http_tokens = "required" }`).
6. THE EC2 SHALL ter disco raiz `gp3` de 20 GB (a imagem do Moodle não cabe com folga nos 8 GB padrão da AMI).
7. THE EC2 SHALL usar o Instance_Profile por `data "aws_iam_instance_profile"`; THE Módulo_Compute SHALL NOT declarar nenhum recurso `aws_iam_*`.
8. WHEN o conteúdo do User_Data mudar, THE EC2 SHALL ser recriada (`user_data_replace_on_change = true`), pois o User_Data só roda no primeiro boot.

### Requisito 2 — Arquivos do Moodle entregues pelo User_Data

**User Story:** Como aluno, quero que a EC2 receba o Dockerfile e o compose sem clonar o repositório privado, para não colocar token do GitHub na instância.

#### Critérios de Aceitação

1. THE User_Data SHALL ser renderizado com `templatefile()`, recebendo o conteúdo de `docker/Dockerfile` e de `docker/docker-compose.prod.yml` via `file()`.
2. THE User_Data SHALL gravar esses arquivos em `/opt/moodle/` na EC2.
3. THE User_Data SHALL ser enviado compactado (`user_data_base64 = base64gzip(...)`), para ficar abaixo do limite de 16 KB.
4. THE User_Data SHALL NOT conter token, chave de acesso AWS ou URL de clone do repositório.
5. THE `.gitattributes` SHALL forçar final de linha LF em `*.sh` e em `docker/Dockerfile`, para que o `templatefile()` (rodando sobre a cópia do Windows) não envie `\r` para o bash da EC2.

### Requisito 3 — Instalação do Docker na EC2

**User Story:** Como aluno, quero que o boot da EC2 instale o Docker sozinho, para não precisar acessar a máquina por SSH.

#### Critérios de Aceitação

1. THE User_Data SHALL começar com `set -euo pipefail` e registrar toda a saída em `/var/log/user-data.log`.
2. THE User_Data SHALL instalar o Docker via `dnf` e habilitar o serviço no boot.
3. THE User_Data SHALL instalar os plugins Docker Compose v2 e buildx a partir dos releases oficiais, com versões fixas, em `/usr/local/lib/docker/cli-plugins/`.
4. THE User_Data SHALL conter ao menos um `# TODO:` de melhoria futura e usar `$${VAR}` para variáveis de shell (escape do `templatefile()`).

### Requisito 4 — Compose de produção

**User Story:** Como aluno, quero um compose só com o Moodle, porque na AWS o banco é o RDS, sem contêiner de PostgreSQL.

#### Critérios de Aceitação

1. THE Compose_Prod SHALL declarar apenas o serviço `moodle`, com build pelo `Dockerfile` da mesma pasta, porta `80:80`, `env_file: .env` e `restart: unless-stopped`.
2. THE Compose_Prod SHALL usar volumes nomeados para `/var/www/html` e `/var/moodledata` (preservam o `config.php` e os arquivos enviados entre reinícios do contêiner).
3. THE Compose_Prod SHALL NOT conter senha literal nem serviço `db`.
4. THE Compose_Prod SHALL conter ao menos um `# TODO:` de melhoria futura.
5. THE `docker/docker-compose.yml` local SHALL permanecer inalterado.

### Requisito 5 — Conexão com o RDS e instalação automática do Moodle

**User Story:** Como aluno, quero que o Moodle já esteja instalado e conectado ao RDS quando a EC2 terminar o boot, para o health check passar sem passos manuais.

#### Critérios de Aceitação

1. THE User_Data SHALL criar `/opt/moodle/.env` (permissão `600`) com host (`aws_db_instance.address`, sem porta), porta, nome, usuário e senha do banco, e a senha do admin do Moodle.
2. THE User_Data SHALL executar `docker compose up -d --build` em `/opt/moodle`.
3. THE User_Data SHALL obter o DNS público da EC2 via IMDSv2 e usar `http://<dns-público>` como `wwwroot`.
4. WHILE o RDS não aceitar conexões, THE User_Data SHALL tentar de novo por até 10 minutos antes de falhar com mensagem no log.
5. IF `/var/www/html/config.php` não existir no contêiner, THEN THE User_Data SHALL executar a Instalação_CLI como `www-data` (`--non-interactive --agree-license --lang=en`, `dbtype=pgsql`, `dataroot=/var/moodledata`); IF já existir, THEN SHALL pular a instalação (idempotência).
6. THE Instalação_CLI SHALL ler as senhas de variáveis de ambiente do contêiner, não de argumentos montados pelo Terraform, para que caracteres especiais nas senhas não quebrem o comando.
7. THE administrador do Moodle SHALL ser `admin`, com a senha `var.moodle_admin_password`.

### Requisito 6 — Variáveis e outputs

**User Story:** Como aluno, quero os outputs exigidos pela rubrica e um aviso antecipado se a senha do admin for fraca, para não descobrir o erro só depois de 15 minutos de boot.

#### Critérios de Aceitação

1. THE `terraform/main.tf` SHALL passar ao Módulo_Compute: `project_name`, `ec2_instance_type`, `ec2_public_key`, subnet pública e SG da EC2 (do `networking`), endpoint/porta do RDS (do `database`), `db_name`, `db_username`, `db_password` e `moodle_admin_password`.
2. THE Módulo_Compute SHALL expor `ec2_public_dns` e `ec2_instance_id` com os valores reais da EC2.
3. THE `terraform/outputs.tf` SHALL expor `ec2_public_dns`, além de `vpc_id` e `rds_endpoint` já existentes.
4. THE variável `moodle_admin_password` SHALL ter `validation` exigindo a política padrão do Moodle: mínimo 8 caracteres, com maiúscula, minúscula, número e caractere especial.
5. THE variáveis sensíveis do Módulo_Compute SHALL ter `sensitive = true` e nenhum `default`.
6. THE arquivos do Módulo_Compute SHALL conter `# TODO:` apenas de melhoria futura; os TODOs de "pendente para a spec compute" (em `outputs.tf` raiz e no módulo) SHALL ser removidos.

### Requisito 7 — Verificação

**User Story:** Como aluno, quero saber que a spec está correta antes de gastar crédito do Lab com `apply`.

#### Critérios de Aceitação

1. THE Claude Code SHALL rodar com sucesso `terraform fmt -check -recursive`, `terraform init -backend=false`, `terraform validate`, `bash -n` no User_Data renderizado e `pytest tests/`.
2. WHEN o usuário rodar `terraform plan`, THE resultado SHALL ser `13 to add` (os 11 da rede e banco + `aws_key_pair` + `aws_instance`) a partir de uma conta vazia.
3. WHEN o usuário rodar `terraform apply` e aguardar o boot, THE `scripts/health-check.sh http://<ec2_public_dns>` SHALL retornar exit 0.
