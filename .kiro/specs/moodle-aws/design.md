# Design: Moodle Docker AWS Challenge

Este documento descreve a solução **proposta** para atender `requirements.md`. Nada aqui foi provisionado: até hoje só foram feitas consultas somente leitura ao Learner Lab, e a disponibilidade consultada não prova que um recurso será criado ou aceito. Itens marcados **[CONFIRMAR]** dependem de verificação, e o responsável e o momento estão em `tasks.md`. O código Terraform e o `user_data.sh` existem e passaram em `fmt`, `init -backend=false` e `validate`, mas nunca foram planejados nem aplicados. O `terraform-plan.yml` está implementado e nunca foi executado no GitHub.

> **Atualização de 06/12/2026:** este texto foi escrito antes da implantação. Depois dele, foi executado `terraform apply` (o estado local de 04/12/2026 registra 21 recursos) e o Moodle foi validado na AWS, conforme `docs/architecture-design.md`. Em 06/12/2026, esses recursos não foram localizados na conta AWS atualmente autenticada, que é diferente da conta registrada no estado; não foi possível confirmar se foram destruídos, encerrados ou permanecem em outra conta. A chave `vockey` segue com rotação e revogação não comprovadas (`docs/SECURITY-INCIDENT.md`).

## 1. Visão geral

Uma instância EC2 `t3.micro` (Amazon Linux 2023) em subnet pública executa o Moodle em contêiner Docker. O Moodle usa um RDS PostgreSQL 15.19 `db.t3.micro` em subnets privadas. O usuário acessa o Moodle por HTTP na porta 80, pelo DNS público da EC2. Não há HTTPS, domínio, CDN nem IAM próprio, porque o Learner Lab não oferece esses serviços.

```mermaid
graph TB
    U["Usuário (navegador)"]
    subgraph VPC["VPC 10.0.0.0/16 - us-east-1 - DNS hostnames habilitado"]
        IGW["Internet Gateway"]
        RTPUB["Route Table pública<br/>0.0.0.0/0 para o IGW"]
        RTPRIV["Route Table privada<br/>somente rota local<br/>sem rota de internet e sem NAT"]
        subgraph AZA["Zona us-east-1a"]
            subgraph PUBA["Subnet pública A 10.0.1.0/24"]
                EC2["EC2 t3.micro - AL2023<br/>Docker + Moodle - porta 80<br/>IP público - IMDSv2 - EBS gp3 20 GB"]
            end
            subgraph PRIVA["Subnet privada A 10.0.11.0/24"]
                RDS["RDS PostgreSQL 15.19<br/>db.t3.micro - gp3 20 GB<br/>publicly_accessible = false"]
            end
        end
        subgraph AZB["Zona us-east-1b"]
            PUBB["Subnet pública B 10.0.2.0/24<br/>sem recursos"]
            PRIVB["Subnet privada B 10.0.12.0/24<br/>sem recursos - DB Subnet Group"]
        end
        SGEC2["SG da EC2<br/>80 de qualquer origem<br/>22 somente de ssh_allowed_cidr"]
        SGRDS["SG do RDS<br/>5432 somente do SG da EC2"]
    end
    LAB["LabInstanceProfile<br/>data source, LabRole existente"]

    U -->|"HTTP 80"| IGW
    IGW --> EC2
    EC2 -->|"PostgreSQL 5432"| RDS
    RTPUB -.-|"associada"| PUBA
    RTPUB -.-|"associada"| PUBB
    RTPRIV -.-|"associada"| PRIVA
    RTPRIV -.-|"associada"| PRIVB
    IGW -.-|"rota 0.0.0.0/0"| RTPUB
    SGEC2 -.-|"protege"| EC2
    SGRDS -.-|"protege"| RDS
    SGEC2 -->|"única origem permitida na 5432"| SGRDS
    RDS -.-|"DB Subnet Group"| PRIVB
    EC2 -.-|"usa"| LAB
```

O RDS é uma única instância (sem Multi-AZ) na subnet privada A. O DB Subnet Group inclui as duas subnets privadas, requisito do serviço e da prova. As subnets públicas B e privada B não hospedam recursos. Nenhuma subnet privada tem rota para a internet e não existe NAT Gateway.

Esta Spec cobre o projeto inteiro e está em `.kiro/specs/moodle-aws/`. A Spec de um módulo exigida pela prova (Entregável 5) é a do módulo `networking`, prevista na tarefa 35, em `.kiro/specs/networking/`.

## 2. Fluxo de acesso

1. O usuário acessa a aplicação pela internet: o navegador resolve o DNS público da EC2 (`ec2-X-X-X-X.compute-1.amazonaws.com`) e envia HTTP para a porta 80.
2. O tráfego entra pelo Internet Gateway. A route table pública (`0.0.0.0/0` para o IGW) leva o tráfego à subnet pública A, onde está a EC2.
3. O Security Group da EC2 permite a porta 80 e entrega ao contêiner Moodle (Apache, porta 80 publicada pelo Docker).
4. O Moodle, executado em Docker na EC2, abre conexão TCP 5432 com o endpoint do RDS, dentro da VPC.
5. O Security Group do RDS aceita a conexão porque a origem pertence ao Security Group da EC2.
6. O RDS permanece em subnet privada, sem IP público e sem rota de internet.

Administração: SSH (porta 22) apenas a partir de `ssh_allowed_cidr` (`/32`), usando a chave `vockey`.

## 3. Rede

| Recurso | Valor proposto | Observação |
|---|---|---|
| VPC | `10.0.0.0/16`, `enable_dns_hostnames = true` | O DNS público da EC2 depende disso |
| Subnet pública A | `10.0.1.0/24`, `us-east-1a`, `map_public_ip_on_launch = true` | Hospeda a EC2 |
| Subnet pública B | `10.0.2.0/24`, `us-east-1b`, `map_public_ip_on_launch = true` | Atende o requisito de 2 públicas |
| Subnet privada A | `10.0.11.0/24`, `us-east-1a` | Hospeda o RDS |
| Subnet privada B | `10.0.12.0/24`, `us-east-1b` | Segunda AZ do DB Subnet Group |
| Internet Gateway | Associado à VPC | |
| Route table pública | `0.0.0.0/0` para o IGW | **Associada às duas subnets públicas** |
| Route table privada | Somente a rota local | **Associada às duas subnets privadas.** Sem NAT Gateway, sem Elastic IP |

As AZs entram por variável `availability_zones` com padrão `["us-east-1a", "us-east-1b"]`, para não depender de permissão de leitura de AZs. As duas AZs estão disponíveis [CONSULTADO]. Que as AZs aceitam `t3.micro` e `db.t3.micro` só se confirma no `plan`/`apply` [CONFIRMAR]. A VPC padrão do Lab existe, mas **não é usada**: o design cria uma VPC nova, e a permissão para criá-la também só se confirma no `plan`/`apply`.

A EC2 fica em uma só subnet pública. A subnet pública B existe para cumprir a prova e permitiria uma futura segunda instância ou balanceador.

## 4. Security Groups

| SG | Entrada | Saída |
|---|---|---|
| EC2 | TCP 80 de `0.0.0.0/0`. TCP 22 somente de `ssh_allowed_cidr` | Todo o tráfego |
| RDS | TCP 5432 com origem no SG da EC2 (`referenced_security_group_id`) | Nenhuma regra personalizada |

Os recursos recebem o `Name` `sg-app` (EC2) e `sg-db` (RDS), nomes usados na prova.

`ssh_allowed_cidr` não tem valor padrão, deve ser um `/32` e a variável rejeita `0.0.0.0/0` por `validation`. O IP do operador entra só por `TF_VAR_ssh_allowed_cidr`. Para o plan no CI, o workflow fornece um CIDR de documentação.

Os dois SGs ficam no módulo `networking`, e o do RDS referencia o da EC2, sem dependência circular. Os módulos `compute` e `database` recebem os IDs por variáveis.

## 5. Módulos Terraform

```
terraform/
  versions.tf      # required_version >= 1.5, provider aws ~> 5.0, region us-east-1
  main.tf          # provider + chamadas aos 3 módulos
  variables.tf
  outputs.tf       # ec2_public_dns, rds_endpoint, vpc_id
  modules/
    networking/    # main.tf variables.tf outputs.tf
    database/      # main.tf variables.tf outputs.tf
    compute/       # main.tf variables.tf outputs.tf user_data.sh
```

Responsabilidades (não se misturam, e nenhum módulo cria recurso `aws_iam_*`):

| Módulo | Responsabilidade | Depende de |
|---|---|---|
| `networking` | VPC, subnets, IGW, route tables e associações, Security Groups | Nada |
| `database` | DB Subnet Group e instância RDS | `networking` (subnets privadas e SG do RDS) |
| `compute` | AMI e instance profile (data sources), instância EC2, `user_data` | `networking` (subnet pública e SG da EC2) e `database` (endereço, porta, nome do banco) |
| Raiz | Provider, ligação dos módulos, variáveis e outputs | Os três módulos |

### 5.1 `networking`
- Entradas: `name_prefix`, `vpc_cidr`, `public_subnet_cidrs`, `private_subnet_cidrs`, `availability_zones`, `ssh_allowed_cidr`.
- Recursos: `aws_vpc`, 2x `aws_subnet` pública, 2x `aws_subnet` privada, `aws_internet_gateway`, 2 `aws_route_table`, **4 `aws_route_table_association`** (2 públicas, 2 privadas), 2 `aws_security_group` com regras `aws_vpc_security_group_*_rule`.
- Saídas: `vpc_id`, `public_subnet_ids`, `private_subnet_ids`, `ec2_security_group_id`, `rds_security_group_id`.

### 5.2 `database`
- Entradas: `private_subnet_ids`, `rds_security_group_id`, `db_name`, `db_username`, `db_password` (sensitive, sem padrão).
- Recursos: `aws_db_subnet_group` e `aws_db_instance`.
- Configuração: `engine = "postgres"`, `engine_version = "15.19"` (versão pretendida, revisável), `instance_class = "db.t3.micro"`, `storage_type = "gp3"`, `allocated_storage = 20`, `storage_encrypted = true`, `publicly_accessible = false`, `multi_az = false`, `skip_final_snapshot = true`, `backup_retention_period` baixo ou zero.
- Saídas: `endpoint`, `address`, `port`, `db_name`, `db_username` e `db_password` (esta com `sensitive = true`, exigida pela prova; o risco é o mesmo do `tfstate` já aceito em 10.5).
- Consultado: 15.19, `db.t3.micro` e gp3 de 20 a 6144 GiB estão disponíveis. **[CONFIRMAR]** a aceitação pelo Lab no `plan`/`apply`.

### 5.3 `compute`
- Entradas: `subnet_id`, `security_group_id`, `key_name` (`vockey`), `instance_type` (padrão `t3.micro`), `instance_profile_name` (padrão `LabInstanceProfile`), `root_volume_size` (padrão 20), dados do RDS (`db_host`, `db_port`, `db_name`, `db_username`), `db_password` (sensitive, sem padrão), `moodle_admin_user` (padrão não sensível), `moodle_admin_email`, `moodle_admin_password` (sensitive, sem padrão, com `validation`), `repo_url`, `repo_ref` (padrão `main`).
- Recursos: `data "aws_ami"` (owner `amazon`, nome `al2023-ami-2023.*-kernel-6.1-x86_64`, x86_64, `available`, mais recente), `data "aws_iam_instance_profile"`, `aws_instance` com `user_data` por `templatefile()`.
- Configuração: `associate_public_ip_address = true`, `metadata_options { http_tokens = "required" }`, `root_block_device { volume_type = "gp3", volume_size = var.root_volume_size, encrypted = true }`.
- Saídas: `instance_id`, `public_dns`, `public_ip`.
- **Dependências de implementação** (o módulo só é escrito e validado depois delas):
  1. Validação do ambiente AWS (tarefas 7 a 9 de `tasks.md`): nome do instance profile, key pair, AMI e limites de volume.
  2. Módulo `networking` (tarefa 12).
  3. Módulo `database` (tarefa 13).
  4. Decisão sobre a instalação do Docker Compose v2 (tarefa 10, proposta em 7.1).

### 5.3.1 Volume EBS da EC2

| Parcela | Estimativa |
|---|---|
| Sistema operacional Amazon Linux 2023 | cerca de 3 GB |
| Docker Engine, imagem base `php:8.1-apache` e camadas do build (pacotes de compilação das extensões PHP) | cerca de 4 GB |
| Moodle 4.1: arquivo baixado e código extraído | cerca de 0,5 GB |
| Swap | 2 GB |
| `moodledata`, logs, cache de build e margem | cerca de 2 GB |
| **Total estimado** | **cerca de 11,5 GB** |

Decisão: `gp3`, **20 GB**, criptografado, via variável `root_volume_size` (validação: mínimo 16). Os valores são estimativas de projeto, não medições. **Comprovado:** o volume raiz padrão da AMI é de 8 GiB gp3 (`docs/evidencias/09-ami.txt`, transcrição estruturada do resultado relatado, não saída bruta). **Pendentes:** a aceitação de gp3 de 20 GB pelo Lab (a consulta de cotas, `ebs-gp3-service-quota.png`, ficou truncada e não é conclusiva) e a validação posterior, no `plan`/`apply`, do volume raiz de 20 GB e do `most_recent = true` do data source da AMI. Após o primeiro boot real, `df -h` e `docker system df` serão registrados e o tamanho ajustado se necessário. O custo adicional de 20 GB de gp3 entra na estimativa da Pricing Calculator.

### 5.4 Módulo raiz
Instancia os três módulos, liga as saídas às entradas e exporta `ec2_public_dns`, `rds_endpoint` e `vpc_id`. Define o provider `aws` em `us-east-1`. As variáveis sensíveis não têm padrão. `versions.tf` exige Terraform `>= 1.5` e o provider `~> 5.0`.

**Estado (backend local):** o Terraform usa o backend local, sem S3 nem DynamoDB (R8). O `terraform.tfstate` pode conter valores sensíveis em texto (senhas do banco e do Moodle), fica fora do Git por `.gitignore` e não tem lock nem cópia remota. Esse risco é aceito (seção 10.5).

## 6. LabInstanceProfile e chave do laboratório

- **Instance profile**: a prova exige o `LabInstanceProfile`. O código usa `data "aws_iam_instance_profile"` com `name = var.instance_profile_name`, sem criar recurso IAM. A aluna validou, por consulta somente leitura, que ele existe e contém o `LabRole` (o template cita só o `LabRole`, que é a role). A evidência aprovada são `docs/evidencias/08-instance-profile.png` e `08-instance-profile-vockey.txt`. Que o data source seja permitido (`iam:GetInstanceProfile`) e que a associação à instância seja aceita (`iam:PassRole`) só se confirmam no `plan`/`apply`. Se a leitura for negada, a decisão é da aluna, e nada será presumido.
- **Key pair**: `vockey` (tipo `rsa`), confirmada por consulta com a captura aprovada `docs/evidencias/08-key-pair-vockey.png`. A antiga `ec2-key-pair.png` não foi aprovada (exibe KeyPairId), foi substituída e fica preservada, sem recomendação de commit. O nome entra pela variável `key_name`, sem `aws_key_pair` e sem chave privada no repositório. A chave privada (`.pem`) fica fora do repositório e é bloqueada pelo `.gitignore`.

## 7. `user_data.sh` e Moodle na EC2

Fluxo executado no primeiro boot (Amazon Linux 2023). O script existe em `terraform/modules/compute/user_data.sh`, validado só por `terraform validate`; **nunca foi executado numa EC2**.

1. Habilitar log do script, sem registrar variáveis sensíveis (`set +x`).
2. Criar e ativar swap de 2 GB, necessário para o build e a instalação (a `t3.micro` tem 1 GiB de RAM).
3. `dnf install -y docker git`, habilitar e iniciar o serviço Docker (`systemctl enable --now docker`). O pacote docker 25.0.18 foi confirmado no contêiner Amazon Linux 2023 testado (atende ao mínimo 24). A versão efetiva na EC2 ainda depende de validação no `apply` (`docker --version`). O `user_data` roda como root. Adicionar `ec2-user` ao grupo `docker` é opcional e concede ao usuário acesso equivalente a root ao Docker, então só se faz por decisão da aluna.
4. Instalar o plugin Docker Compose v2 conforme a proposta de 7.1.
5. Clonar `repo_url` (repositório público) na referência `repo_ref` (padrão `main`) em `/opt/moodle`. O `docker/Dockerfile` clonado precisa conter `pgsql` (ver 8.3).
6. Aguardar o RDS aceitar conexões na porta 5432 (com limite de tentativas).
7. Gerar um `docker-compose.prod.yml` com um único serviço `moodle` (build do `docker/Dockerfile`), porta `80:80`, `restart: unless-stopped`, volumes nomeados e dados do RDS por variáveis de ambiente.
8. `docker compose up -d --build`.
9. Executar `admin/cli/install.php` no contêiner, com `--wwwroot` derivado do DNS público (IMDSv2), `--dbtype=pgsql`, host do RDS, usuário do banco, e o administrador definido por `moodle_admin_user`, `moodle_admin_email` e `moodle_admin_password`. A senha chega pelo `templatefile()`, vinda da variável sensível, e nunca de um valor fixo no script.
10. Confirmar que o Moodle respondeu e remover arquivos temporários que contenham segredos (por exemplo um arquivo de ambiente com permissão 600 usado só durante a instalação).

Pontos de atenção:
- O build do Dockerfile compila extensões PHP e pode demorar.
- **Idempotência (R9.5):** uma segunda execução não deve corromper a instalação. Cada passo verifica o estado antes de agir (swap já ativo, diretório já clonado, serviços já em execução, `config.php` já existente antes de reexecutar o `install.php`). O `user_data` roda só no primeiro boot por padrão, e este cuidado cobre reexecuções manuais.
- O `user_data.sh` deve estar em LF (`.gitattributes`, 8.2). Verificar a ausência de `\r` no arquivo e no texto renderizado antes do apply.
- O limite de `user_data` é 16 KB. O script deve ser curto e delegar o resto ao repositório clonado.
- As senhas do banco e do administrador têm os riscos descritos na seção 10 e em R15. Durante o `install.php`, a senha administrativa pode ficar visível na lista de processos do contêiner.
- A política de senha do Moodle rejeita senhas fracas. A `validation` da variável evita falha tardia no boot.

### 7.1 Instalação do Docker Compose v2: proposta (parcialmente testada em contêiner)

**Status: DECISÃO REGISTRADA NO CÓDIGO; VERIFICAÇÃO DE INTEGRIDADE PARCIALMENTE COMPROVADA EM CONTÊINER LOCAL; VALIDAÇÃO EM EC2 PENDENTE.** A aluna decidiu pela versão `v5.7.2`, registrada em `terraform/modules/compute/variables.tf` (`compose_version`, com validação de formato) e usada em `user_data.sh`, que confere o SHA-256 do binário contra o arquivo `docker-compose-linux-x86_64.sha256` da mesma release.

**Comprovado em 03/12/2026 (horário não registrado) em contêiner local `amazonlinux:2023`, não em EC2** (`docs/evidencias/10-compose-sha256-al2023.txt`, transcrição estruturada, não saída bruta): a release `v5.7.2` existe (não é prerelease nem rascunho) e publica o asset `docker-compose-linux-x86_64` (34063021 bytes) e o `docker-compose-linux-x86_64.sha256` (94 bytes), no formato `<hash> *<nome>`, de onde o `awk '{print $1}'` extrai só o hash. O SHA-256 calculado confere com o `.sha256` e com o digest do GitHub. Com `expected` adulterado ou vazio, a comparação aborta (rc=1). O binário instalado executa como `docker-compose version` e responde `v5.7.2`. O pacote `docker` do AL2023 está na versão 25.0.18, que atende ao mínimo 24.

**Pendente:** (a) o `user_data.sh` completo nunca rodou numa EC2; (b) `docker compose version` em modo plugin não foi testado (o contêiner não tinha Docker CLI); (c) o código de saída do `docker run` principal não ficou integralmente visível na captura. A tarefa 10 continua parcial por isso (tarefa 10 de `tasks.md`).

| Item | Proposta | Pendência |
|---|---|---|
| Docker Engine | Pacote `docker` do repositório do Amazon Linux 2023 (`dnf install -y docker`) | Versão do pacote 25.0.18 (≥ 24), conferida com `dnf info` em contêiner `amazonlinux:2023` (`10-compose-sha256-al2023.txt`). A instalação real numa EC2 não foi feita |
| Origem do Compose v2 | Instalação manual do **plugin** a partir das releases oficiais do projeto `docker/compose` no GitHub, método "Install manually" da documentação oficial: https://docs.docker.com/compose/install/linux | Não foi confirmado se o repositório do Amazon Linux 2023 oferece um pacote do plugin. A instalação por pacote (`docker-compose-plugin`) descrita na documentação usa o repositório da própria Docker para distribuições da família RHEL, e não foi avaliada para o AL2023 |
| Binário | `docker-compose-linux-x86_64` (a `t3.micro` é x86_64) | Nome do asset confirmado na release `v5.7.2` (34063021 bytes), conforme consulta oficial registrada em `10-compose-sha256-al2023.txt` |
| Versão | `v5.7.2` **fixa**, nunca `latest`, na variável `compose_version` | Decidida pela aluna. Release e asset existem com esse nome (confirmado em 03/12/2026) |
| Integridade | Baixar o arquivo de checksums publicado **na mesma release**, calcular o SHA-256 do binário baixado, comparar e **abortar o `user_data` se diferirem** | **Comprovado em contêiner `amazonlinux:2023`:** a release publica o `docker-compose-linux-x86_64.sha256` (formato `<hash> *<nome>`), o SHA-256 confere, e `expected` adulterado ou vazio aborta (rc=1). **PENDENTE:** execução do `user_data.sh` completo numa EC2 real |
| Instalação | Gravar o binário em `/usr/local/lib/docker/cli-plugins/docker-compose` com `chmod 0755` (e dono `root`) | Comprovado em contêiner: `-rwxr-xr-x root root` no caminho previsto |
| Validação | `docker compose version` deve responder `v5.7.2`, e `docker --version` ≥ 24, registrados no log do `user_data` (sem segredos) | Em contêiner, `docker-compose version` respondeu `v5.7.2`. **Não testado:** `docker compose version` em modo plugin (sem Docker CLI no contêiner). Primeira execução real só no `apply` |
| Alternativa a avaliar | Se não houver checksum publicado ou o download falhar, a aluna decide entre outra versão, outra fonte ou outro método | Decisão da aluna |

Validação possível antes do `apply` (opcional, **depende de autorização** para usar Docker): executar o trecho de instalação dentro de um contêiner da imagem `amazonlinux:2023`, para testar download, checksum e a execução do binário sem tocar na AWS. **Feito em 03/12/2026** para download, checksum, negativos e `docker-compose version` (`docs/evidencias/10-compose-sha256-al2023.txt`). Não coberto: o `user_data.sh` completo e o modo plugin `docker compose version`, que dependem de uma EC2 real.

## 8. Docker local

O ambiente de `docker/` é preservado. A validação local segue esta ordem: `docker compose -f docker/docker-compose.yml config --quiet`, `build`, `up -d`, `scripts/health-check.sh`. O caminho real do script, confirmado no repositório, é `scripts/health-check.sh`; não existe `health-check.sh` na raiz. Alterações adicionais nos arquivos Docker dependem de autorização explícita. O compose original não é usado na EC2, porque inclui o serviço `db`.

### 8.1 Resultado da validação local

Evidências salvas em `docs/evidencias/`:
- `docker-local.txt`: `config` com exit 0, `ps` com exit 0 e `Health check exit code: 0`.
- `docker-build-image.png`: `build` de 25/11/2026 (11:39:39 segundo o log textual, depois descartado por corrupção de codificação), concluído com "Image docker-moodle Built", usando cache. A captura mostra só o final do build; a extensão `pgsql` no `docker-php-ext-install` é verificável em `docker/Dockerfile`.
- `docker-compose-up.png`: `up -d` de 25/11/2026 (11:43:52 segundo o log textual descartado). O contêiner `docker-moodle-1` foi **recriado** e iniciado.
- `moodle-local.png`: Moodle em `localhost:8080/my/`. Mantida só localmente e ignorada pelo Git, por exibir um nome pessoal.
- `health-check.png`: health check em 24/11/2026 (`Tentativa 1/3`, "Moodle está respondendo", exit 0). **Essa execução é anterior à recriação do contêiner de 25/11/2026.** Uma nova execução, opcional, está pendente (E15).

Observações de análise de 24/11/2026 **sem evidência salva** (executadas, mas não registradas em arquivo): Moodle `4.1.22+`, `config.php` presente, 470 tabelas, PostgreSQL 15.20 local, extensões PHP carregadas. A extensão `pgsql` é a única mudança funcional do Dockerfile. As demais alterações do arquivo são comentários e espaçamento (R12.4 a R12.6).

### 8.2 Fim de linha

No Windows, com `core.autocrlf=true` e sem `.gitattributes`, o índice guardava LF e o disco CRLF. O CRLF quebra scripts bash (`set -euo pipefail\r`) e, no Terraform, o `templatefile()` leria o `user_data.sh` com `\r`. A solução é `.gitattributes` com `*.sh text eol=lf` e `*.tftpl text eol=lf`, e a conversão do `scripts/health-check.sh` para LF. O conteúdo funcional do script não mudou. No CI (Linux), o checkout já recebia LF. Para o `user_data.sh`, a verificação de ausência de `\r` é parte da validação do módulo `compute`.

### 8.3 O Docker e o deploy

Como a EC2 faz `git clone` do repositório público, o `docker/Dockerfile` com `pgsql` e o `.gitattributes` precisam estar **publicados e conferidos na referência `repo_ref`** antes do `terraform apply` (R10.9, R24). O clone usa uma referência fixa (`repo_ref`, padrão `main`). Se a publicação for feita por Pull Request (tarefas 26 a 28), o merge em `main` precisa ocorrer antes do `apply`. A estratégia de branch e merge é decisão da aluna.

## 9. CI/CD

`terraform-plan.yml` (a implementar na tarefa 18):

- Gatilhos: `pull_request` para `main` e `workflow_dispatch`.
- `permissions: contents: read` e `pull-requests: write` (mínimo para comentar no PR, ver 9.2) e `concurrency` por referência.
- Steps, todos com `name:`: checkout, `aws-actions/configure-aws-credentials@v4` com os 3 secrets e `us-east-1`, `hashicorp/setup-terraform@v3`, `terraform fmt -check -recursive`, `terraform init -input=false` (backend local, **sem** `-backend=false`, para o plan real), `validate`, `plan -input=false -no-color`, resumo do plan em `GITHUB_STEP_SUMMARY`, e, somente em `pull_request`, publicação do resultado do plan como comentário no PR (9.2).
- Não existe step de `terraform apply` em nenhum job.
- Variáveis do plan: `TF_VAR_db_password` e `TF_VAR_moodle_admin_password` geradas em tempo de execução e mascaradas (a segunda atendendo a `validation` de política de senha), `TF_VAR_ssh_allowed_cidr` com `203.0.113.10/32` (CIDR de documentação). As demais variáveis usam os padrões do código (inclusive `key_name = vockey`). Nenhuma senha real é necessária. Um primeiro step verifica se o PR vem de fork ou se os 3 secrets estão cadastrados e, nesses casos, pula o plan com uma mensagem, sem falhar.
- Limitações: PRs de forks não recebem secrets. Sem state remoto, o plan sempre mostra criação completa. O data source do instance profile só funciona com credenciais válidas.
- Os workflows `terraform-validate.yml`, `docker-lint.yml` e `health-check.yml` permanecem e são verificados no GitHub: `terraform-validate.yml` e `docker-lint.yml` no Pull Request (tarefa 27) e `health-check.yml` depois do `apply`, com o DNS da EC2 (tarefa 30).

### 9.1 Senhas temporárias no GitHub Actions

As senhas `db_password` e `moodle_admin_password` são exigidas pelo Terraform (sem valor padrão), mas o `terraform plan` não cria recursos. Por isso o workflow usa valores descartáveis, não os segredos reais. O procedimento, nesta ordem:

1. **Geração durante a execução.** Um step dedicado, com `name:`, gera cada senha com `openssl rand` no próprio runner. Nada vem de arquivo do repositório nem de valor fixo. A senha do Moodle precisa atender à política (maiúscula, minúscula, número e caractere especial), então o step compõe um valor com todas as classes de caracteres. Evitar caracteres que quebrem o shell ou o `templatefile()`.
2. **Mascaramento antes do uso.** Imediatamente após gerar, e **antes de qualquer outro comando** que use ou possa exibir o valor, o step emite `::add-mask::<valor>` para cada senha. O step não usa `set -x`, nem `echo` do valor, nem `env`/`printenv`.
3. **Entrega ao Terraform.** Como implementado, o próprio step do plan gera as senhas e as exporta como `TF_VAR_db_password` e `TF_VAR_moodle_admin_password` apenas para o processo do `terraform plan`, sem gravar em `$GITHUB_ENV` nem em arquivo. A saída do plan passa por `sed`, que troca as senhas e suas formas em base64 por `***`, e as formas em base64 também são mascaradas.
4. **Uso exclusivo para o plan.** As variáveis só são lidas pelo step do `terraform plan`. O workflow **não tem** step de `terraform apply`. Os valores vivem só até o fim do job, e cada execução gera valores novos. A senha administrativa real da implantação é definida separadamente, no terminal do operador (tarefa 29), e nunca passa pelo GitHub.
5. **Sem registro em logs ou no resumo.** O `GITHUB_STEP_SUMMARY` não recebe as senhas. Com a sensibilidade propagada pelo Terraform, o plan deve exibir `(sensitive value)` para elas e para o `user_data` renderizado com elas. **[CONFIRMAR]** isso na primeira saída real de plan antes de publicar o resumo. Se o `user_data` aparecer em claro, o resumo deve se limitar às linhas de contagem (`Plan: N to add, ...`) e aos endereços dos recursos. O comando `terraform show` do arquivo de plan não deve ser usado no resumo sem essa confirmação.
6. **Sem persistência.** O workflow não faz `upload-artifact` do arquivo de plan nem de logs, porque o arquivo de plan guarda os valores das variáveis. O plan não é salvo com `-out` em local versionado. Nenhum arquivo `.tfvars` é criado, e nada é escrito no repositório (R14.8). O `.gitignore` bloqueia `*.tfplan`, `tfplan` e `*.tfvars*` como segunda proteção.
7. **Segredos reais.** Somente `AWS_ACCESS_KEY_ID`, `AWS_SECRET_ACCESS_KEY` e `AWS_SESSION_TOKEN` são secrets do GitHub, usados por `configure-aws-credentials`. O token expira com o Lab. As senhas do banco e do Moodle não são secrets do GitHub nesse fluxo.

### 9.2 Resultado do plan como comentário no Pull Request

A prova exige que o resultado do `terraform plan` apareça como comentário no Pull Request (R16.6).

1. **Quando:** somente se `github.event_name == 'pull_request'`. Em `workflow_dispatch` não há PR, e o resultado fica no log e no resumo do job.
2. **Permissão mínima:** `contents: read` (checkout) e `pull-requests: write` (criar o comentário). Nenhuma outra (sem `issues`, `actions`, `id-token` etc.). Usa o `GITHUB_TOKEN` padrão. Não usa token pessoal.
3. **Origem do texto:** a saída do `terraform plan -no-color -input=false`, capturada em arquivo temporário do runner (fora do repositório). O arquivo não é enviado como artefato e não é versionado.
4. **Conteúdo seguro:**
   - Depende da confirmação do item 5 de 9.1: `(sensitive value)` no lugar de senhas e do `user_data`.
   - Se algum valor sensível aparecer em claro, o comentário é reduzido às linhas de resumo (`Plan: N to add, ...`) e aos endereços dos recursos.
   - Tamanho: o corpo do comentário é limitado (o GitHub aceita até 65.536 caracteres). Saída maior é truncada com aviso, e o plano completo permanece no log do job.
5. **Falha do plan:** o step de comentário roda mesmo quando o plan falha, informando o status e qual step falhou, sem expor segredos. O job termina com falha (exit code diferente de zero) se o plan falhar, mesmo com o step de comentário em `if: always()`; o status final do job não é mascarado pelo comentário. O `terraform init` usa working-directory apontando para `terraform/`.
6. **Criar ou atualizar:** a implementação **atualiza** o comentário existente, identificado por um marcador no corpo, e cria um novo só se não houver. Essa foi uma instrução da aluna. **[AGUARDANDO RESPOSTA DO PROFESSOR]** (R16.13): a resposta do professor ainda pode mudar isso.
7. **Fora do escopo do comentário:** o comentário não executa nem sugere `apply`. O workflow continua sem `terraform apply`.
8. **Limitação:** em PR de fork o token é somente leitura e o comentário não é publicado. O caso é registrado, não contornado.
9. **Evidência para o professor:** link do PR, captura de tela do comentário e do status do check. Ver a seção de pendências de entrega em `tasks.md` e R23.

Limitação conhecida do mascaramento (vale para 9.1 e 9.2): o mascaramento do GitHub oculta o valor exato nos logs, mas não protege contra transformações (por exemplo, o valor codificado em base64 ou fragmentado). Por isso o fluxo evita imprimir qualquer derivado das senhas.

## 10. Segurança e credenciais

### 10.1 Controles propostos

| Controle | Implementação |
|---|---|
| Sem IAM novo | Somente `data "aws_iam_instance_profile"` |
| EC2 pública, ponto único de entrada | Subnet pública, IP público, SG com 80 aberto e 22 restrito |
| RDS privado | `publicly_accessible = false`, subnets privadas sem rota externa |
| Menor privilégio de rede | SG do RDS referencia o SG da EC2. SSH limitado a um `/32` |
| IMDSv2 | `http_tokens = "required"` |
| Criptografia | Volume EBS da EC2 e armazenamento do RDS criptografados |
| Segredos | `db_password` e `moodle_admin_password` com `sensitive = true`, sem padrão e sem valor fixo no repositório |
| Arquivos sensíveis | `.gitignore` bloqueia `.env`, `*.tfvars`, `*.tfvars.json`, `*.tfstate*`, `.terraform.tfstate.lock.info`, `*.tfplan`, `.terraform/`, `.aws/credentials`, chaves e `.kiro/settings/`. O lock file e `.kiro/specs/` são versionados |
| Revisão antes de publicar | Tarefa 24 inspeciona arquivos rastreados, não rastreados e ignorados, e o histórico |

### 10.2 Onde cada credencial é usada

| Credencial | Onde é usada | Como entra |
|---|---|---|
| `AWS_ACCESS_KEY_ID`, `AWS_SECRET_ACCESS_KEY`, `AWS_SESSION_TOKEN` | Terminal do operador (plan e apply locais) e workflow do GitHub | Variáveis de ambiente locais e secrets do GitHub. Expiram com o Lab |
| `db_password` | RDS, `user_data`, contêiner do Moodle | `TF_VAR_db_password` no terminal. No CI, valor descartável gerado em runtime |
| `moodle_admin_password` | Instalação do Moodle por CLI | `TF_VAR_moodle_admin_password` no terminal. No CI, valor descartável gerado em runtime |
| Chave privada do `vockey` | Acesso SSH pelo operador | Fica fora do repositório |

### 10.3 Arquivos e locais que podem conter informação sensível

- `terraform.tfstate` e backups (local, ignorados pelo git): senhas em texto no estado.
- Output `db_password` do módulo `database`: exposto como `sensitive = true` (exigência da prova). Fica oculto na lista de outputs, mas continua em texto no `tfstate`. É o mesmo risco já aceito em 10.5.
- Arquivos de plan (`*.tfplan`): valores das variáveis. Não são versionados nem enviados como artefato.
- `user_data` renderizado e, na EC2, os arquivos de cloud-init que o guardam.
- O `docker-compose.prod.yml` gerado na EC2 e as variáveis de ambiente do contêiner, e o `config.php` do Moodle (senha do banco).
- `docker/.env` local (valores de exemplo; ignorado pelo git).
- **Histórico do terminal:** comandos que definam `TF_VAR_*` com o valor literal podem ficar gravados no histórico do PowerShell. Preferir entrada sem eco.
- **Capturas de tela e evidências:** podem mostrar Account ID, nomes e fragmentos de credenciais. Revisar antes de salvar e de commitar (R14.12).

### 10.4 Cuidados aplicados

Nenhum valor sensível em arquivos versionados; variáveis `sensitive` sem padrão; mascaramento no CI; sem `upload-artifact` de plan ou logs; revisão de segurança antes de publicar; recaptura das evidências sensíveis; encerramento do Lab e aviso ao professor se houver exposição (`CHALLENGE.md`).

### 10.5 Riscos aceitos, não eliminados

Estes riscos permanecem (R15) e serão descritos em `docs/architecture-design.md`:
- Senhas no `tfstate` local, no `user_data` e nos arquivos de cloud-init da EC2.
- Senhas em variáveis de ambiente do contêiner, legíveis por quem tem acesso ao Docker na EC2, e visíveis na lista de processos durante o `install.php`.
- HTTP sem TLS.
- Estado local sem lock nem backup remoto.

O design **não afirma** que o `tfstate`, o `user_data` ou o ambiente Docker sejam seguros.

## 11. Custo e limitações do Learner Lab

- Custo: `t3.micro`, volume EBS gp3 de 20 GB, `db.t3.micro` e 20 GB de armazenamento gp3 do RDS, sem NAT Gateway nem Elastic IP. A estimativa da AWS Pricing Calculator (US$ 28,78/mês, com o link) está registrada em `docs/architecture-design.md`. É uma estimativa, não uma fatura; não foi comparada com o consumo real.
- O Lab tem orçamento e sessão limitados (credenciais de cerca de 4 horas). Recursos devem ser destruídos após a validação, com autorização.
- Sem IAM, Route 53, ACM e CloudFront, conforme `CHALLENGE.md`.
- Sem HA: uma EC2 e um RDS sem Multi-AZ. A escalabilidade será discutida no documento de arquitetura.
- A disponibilidade consultada de tipos, versões e opções não garante a criação. O que o Lab aceita só se confirma no `plan`/`apply` [CONFIRMAR].

### 11.1 Documento `docs/architecture-design.md` (entrega eliminatória)

O arquivo **ainda não existe** e será criado na tarefa 20, a partir de `docs/architecture-design-template.md`, depois que a implementação existir. O design não afirma que ele já esteja pronto nem que a arquitetura tenha sido implantada. O documento deve conter:

- As **sete seções** do template: Visão Geral, Diagrama de Arquitetura, Decisões de Design, Componentes, Segurança, Escalabilidade e Custo Estimado.
- Um diagrama que corresponda à arquitetura real: VPC, 2 subnets públicas e 2 privadas em 2 AZs, IGW, route tables e suas associações, EC2, RDS, Security Groups e o fluxo Internet, IGW, EC2, RDS.
- O custo com o **link da AWS Pricing Calculator**, incluindo o volume EBS gp3 de 20 GB.
- Os **riscos aceitos** da seção 10.5, sem declará-los eliminados.
- A explicação das **divergências** em relação ao template (`LabInstanceProfile`, 2 subnets públicas, gatilho do plan, 3 secrets e o tipo da EC2 `t3.micro`, por orientação do professor).
- Nenhum bloco `<!-- TODO -->`.

## 12. Testes e evidências

| Verificação | Comando | Evidência | Situação |
|---|---|---|---|
| Compose válido | `docker compose -f docker/docker-compose.yml config --quiet` | `docker-local.txt` | Comprovada |
| Build e up local | `docker compose -f docker/docker-compose.yml build` e `up -d` | `03-…txt`, `04-…txt` e capturas | Comprovada (build com cache) |
| Moodle local | `scripts/health-check.sh http://localhost:8080` | `health-check.png`, `docker-local.txt` | Comprovada em 24/11/2026 |
| Consultas AWS somente leitura | `aws ... describe-*` | 26 PNGs em `docs/evidencias/` (5 aprovadas, sendo 4 sem ressalva (`07-aws-identify-mascarada.png`, conta coberta por tarja, sem dígitos visíveis; `aws-identity-mascarada-v2.png`, verificação do arquivo de credenciais com valores ocultos e validação da conta mascarada; `08-instance-profile.png`; `15-moodle-admin-dashboard.png`) e 1 com ressalva (`08-key-pair-vockey.png`); 3 fora da entrega e ignoradas pelo Git (`ec2-key-pair.png`, KeyPairId exposto; `ebs-gp3-service-quota.png`, truncada e não conclusiva; `moodle-local.png`, nome pessoal); 18 revisadas visualmente em 06/12/2026 sem dado sensível encontrado, sem aprovação formal registrada; detalhe em `docs/evidencias/README.md`) e transcrições `07-*.txt`, `08-*.txt` e `09-*.txt` | Parcial (seção 10 de `requirements.md`) |
| Terraform | `terraform fmt -check -recursive`, `init -backend=false`, `validate` | Saída registrada | Pendente |
| Plan | `terraform plan` local e no GitHub Actions | Saída, link da execução e do PR, captura do comentário | Pendente |
| Testes do repositório | `pytest tests/` | Saída registrada | Pendente |
| Segurança | Busca de `AKIA`, `ASIA`, senhas e tokens, e de arquivos sensíveis | Relatório com caminhos e linhas | Pendente |
| Kiro Workflow | Execução pelo recurso Workflows do Kiro IDE | `kiro-workflow.md` (em `docs/evidencias/`, decidido) | Pendente |
| Deploy | `apply`, health check na AWS, `destroy` | Saídas, `df -h`, `docker system df` | Pendente, exige autorização |

Regra: só se registra evidência de comando efetivamente executado.

## 13. Conflito com os testes existentes

`tests/test_todo_comments.py` exige um comentário `# TODO:` em todo `.tf`, `.sh`, `.yml` e `.env.example` de `docker/` e `terraform/`, exceto `terraform/versions.tf`. Isso conflita com entregar código final e com a orientação do `architecture.md` de não deixar TODOs nos recursos principais. **Decisão da aluna:** manter o teste sem alteração e usar TODOs reais, cada um descrevendo uma limitação real do código (por exemplo, estado local, ausência de HA, risco aceito R15). Nenhum TODO artificial e nenhuma mudança em `tests/`. A resposta do professor não foi recebida; a aluna pode revisar a decisão se ele decidir diferente. Os demais testes foram analisados e são compatíveis com este design.

## 14. Sequência de publicação e implantação

Segue R24. Resumo do desenho:

1. O código, a documentação e o Kiro Workflow ficam prontos e validados localmente.
2. A revisão de segurança e a consolidação das evidências precedem qualquer publicação.
3. Com autorização da aluna, o trabalho é publicado em uma branch e é aberto um Pull Request, o que dispara o `terraform-plan.yml` (e comenta o plan no PR) e os demais workflows.
4. Com nova autorização, o PR é integrado à referência `repo_ref` (`main`), e o conteúdo publicado é conferido.
5. Só então, com autorização explícita e credenciais recém-geradas, ocorre o `terraform apply`, que faz a EC2 clonar o repositório já publicado.
6. Depois vêm o health check na AWS, o registro das evidências e, com autorização explícita, o `terraform destroy`.
7. As evidências geradas depois da publicação exigem um novo commit e push, também com autorização.

Os itens 5 e 6 (`apply`, health check, registro das evidências e `destroy`) são condicionais à autorização da aluna e ao orçamento do Learner Lab, e opcionais pela prova. Se não forem realizados, o fechamento segue a conferência do conteúdo publicado (item 4).


A estratégia de branch e merge é uma **decisão da aluna**, pendente.

## 15. Rastreabilidade: requisitos contemplados pelo design

| Requisitos | Seções do design |
|---|---|
| R1, R2, R3 | 1, 3, 4, 5.1 |
| R4, R5, R6 | 5.2, 5.3, 5.3.1, 5.4, 6 |
| R7, R8 | 5 |
| R9, R10 | 7, 7.1, 8.2, 8.3 |
| R11, R12, R13 | 8, 8.1 |
| R14, R15 | 9.1, 10 |
| R16, R17, R18 | 9, 9.1, 9.2 |
| R19 | 1, 11.1, 12 (conteúdo de `docs/architecture-design.md` derivado deste design) |
| R20, R21, R22, R23 | 12, 13 |
| R24 | 14 |
