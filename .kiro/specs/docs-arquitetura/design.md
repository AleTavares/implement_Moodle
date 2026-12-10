# Design Document

> Spec gerada com Claude Code, seguindo o processo de specs e o steering `.kiro/steering/projeto.md`. Ver `docs/processo-desenvolvimento.md`.

## Overview

A spec produz três coisas: o script `docs/diagrams/arquitetura.py`, a imagem que ele gera (`docs/img/arquitetura.png`) e o documento `docs/architecture-design.md`. O desenho segue três princípios:

1. **Fonte única de verdade:** todo valor do documento e do diagrama vem de um arquivo do repositório. A tabela "Fontes" abaixo diz de onde sai cada valor, para que a revisão possa conferir linha a linha.
2. **Diagrama reproduzível:** o PNG é gerado por código. Se a arquitetura mudar, basta editar o script e rodá-lo de novo; não há arquivo de desenho editado à mão.
3. **Honestidade:** o documento registra também as limitações (senhas no `user_data`, state local, sem HTTPS) e o que só o usuário pode informar (custo, validação na AWS).

---

## Fontes dos valores

| Assunto | Arquivo de origem | Valores |
|---|---|---|
| Rede | `terraform/modules/networking/main.tf` | VPC `10.0.0.0/16` (`enable_dns_hostnames = true`); `aws_subnet.public` `10.0.1.0/24` `us-east-1a` (`map_public_ip_on_launch = true`); `private_a` `10.0.2.0/24` `us-east-1a`; `private_b` `10.0.3.0/24` `us-east-1b`; IGW; `aws_route_table.public` com `0.0.0.0/0 → IGW` + associação à subnet pública |
| Security groups | `terraform/modules/networking/main.tf` | `${project_name}-ec2-sg`: 80/tcp de `0.0.0.0/0`, 22/tcp de `var.ssh_allowed_cidr`, egress total; `${project_name}-rds-sg`: 5432/tcp com `security_groups = [ec2 SG]`, sem regra de egress declarada |
| Validação do SSH | `terraform/modules/networking/variables.tf` | duas `validation`: CIDR IPv4 válido (`cidrhost`) e diferente de `0.0.0.0/0` |
| Banco | `terraform/modules/database/main.tf` | `aws_db_subnet_group.main` (2 subnets privadas); `aws_db_instance.moodle`: `postgres` `15`, `db.t3.micro`, 20 GB **`gp2`**, `publicly_accessible = false`, `multi_az = false`, `skip_final_snapshot = true` |
| Compute | `terraform/modules/compute/main.tf` | `data.aws_ami.al2023` (`al2023-ami-2023.*-x86_64`, owner `amazon`, `most_recent`); `data.aws_iam_instance_profile.lab` (`LabInstanceProfile`); `aws_key_pair.moodle`; `aws_instance.moodle`: `var.ec2_instance_type` (default `t3.medium`), `user_data_base64 = base64gzip(...)`, `user_data_replace_on_change = true`, `http_tokens = "required"`, raiz 20 GB **`gp3`** |
| Boot | `terraform/modules/compute/user_data.sh` | `set -euo pipefail`; log em `/var/log/user-data.log`; `dnf install -y docker`; Compose `v2.40.3` e buildx `v0.39.1`; `/opt/moodle/{Dockerfile,docker-compose.yml,.env}`; `chmod 600 .env`; DNS público via IMDSv2; `docker compose up -d --build`; espera o RDS até 10 min (60 × 10 s); `install.php` como `www-data` só sem `config.php` |
| Imagem | `docker/Dockerfile`, `docker/docker-compose.prod.yml` | `php:8.1-apache`, Moodle `4.1`; serviço único `moodle`, `80:80`, `env_file: .env`, volumes `moodle_html` e `moodle_data`, sem serviço `db` |
| Variáveis | `terraform/variables.tf` | `sensitive = true` sem `default`: `db_username`, `db_password`, `ec2_public_key`, `moodle_admin_password`; `validation` de senha (RDS e Moodle) |
| Outputs | `terraform/outputs.tf` | `ec2_public_dns`, `rds_endpoint`, `vpc_id` |
| State | `terraform/main.tf` | backend local (o bloco `backend "s3"` está só como comentário/TODO) |
| CI | `.github/workflows/*.yml`, `docs/ci-cd.md` | `terraform-plan.yml`: `workflow_dispatch`, `permissions: contents: read`, Terraform `~1.16.0`, tfplan sem artifact; `docker-lint.yml`: `hadolint --failure-threshold warning --ignore DL3008` |
| Segredos no Git | `.gitignore` | `.env`, `.env.*` (exceto `.env.example`), `*.tfstate*`, `tfplan`, `*.tfvars` (exceto `.example`), `*.pem`, `*.key`, `.terraform/` |

**Total de recursos gerenciados (13)**, que confere com o `Plan: 13 to add`: VPC, 3 subnets, IGW, route table, associação, 2 SGs, DB subnet group, RDS, key pair, EC2. Os 2 data sources (AMI e `LabInstanceProfile`) são só leitura e não entram na contagem.

> Atenção para a seção de custo: o disco do **RDS é `gp2`** e o da **EC2 é `gp3`**. Os valores no AWS Pricing Calculator devem usar esses tipos.

---

## Components and Interfaces

### 1. Script do diagrama — `docs/diagrams/arquitetura.py`

**Ambiente (WSL):**

```bash
python3 -m venv ~/.venvs/diagrams          # venv fora do repositório (e do OneDrive)
~/.venvs/diagrams/bin/pip install diagrams
cd <repo>/docs/diagrams
~/.venvs/diagrams/bin/python arquitetura.py   # gera ../img/arquitetura.png
```

Por que o WSL: o Graphviz (`dot`) só está instalado lá, e o steering define o WSL como terminal do agente. Por que o venv fora do repositório: a pasta tem milhares de arquivos que não devem ir para o Git e que o OneDrive tentaria sincronizar à toa.

**Saída:** `Diagram(..., filename="../img/arquitetura", outformat="png", show=False)`. O `filename` é relativo à pasta de onde o script roda; para não depender disso, o script calcula o caminho a partir de `__file__` (`Path(__file__).resolve().parent.parent / "img" / "arquitetura"`).

**Layout:** `direction="LR"` (esquerda → direita, que é o sentido do fluxo da requisição) e `graph_attr` com `splines="spline"`, `nodesep`/`ranksep` maiores e `fontsize` legível. Se a imagem sair embaralhada, a tarefa ajusta esses atributos (e só eles).

**Estrutura de nós e clusters:**

```
Usuário (navegador)  [onprem.client.Users]
   │ HTTP :80
   ▼
Cluster "AWS Cloud — us-east-1"
  Cluster "VPC 10.0.0.0/16"
    Internet Gateway          [aws.network.InternetGateway]
       │
    Route Table pública       [aws.network.RouteTable]  rótulo "0.0.0.0/0 → IGW"
       │ HTTP :80
    Cluster "Subnet pública 10.0.1.0/24 — us-east-1a"
      Cluster "SG EC2 — in: 80 de 0.0.0.0/0 | 22 do IP autorizado (/32) | out: tudo"
        EC2 "t3.medium · Amazon Linux 2023 · Docker + Moodle 4.1"   [aws.compute.EC2]
       │ PostgreSQL :5432
    Cluster "DB subnet group (2 AZs)"
      Subnet privada "10.0.2.0/24 — us-east-1a"   [aws.network.PrivateSubnet]
      Subnet privada "10.0.3.0/24 — us-east-1b"   [aws.network.PrivateSubnet]
      Cluster "SG RDS — in: 5432 só do SG da EC2"
        RDS "PostgreSQL 15 · db.t3.micro · 20 GB"  [aws.database.RDS]
  LabInstanceProfile  [aws.security.IAMRole]  ── tracejado "instance profile" ──► EC2
```

- **Subnets privadas como nós, não como clusters:** o Graphviz não desenha cluster vazio, e o RDS (Single-AZ) fica numa só delas. Representar as duas como nós dentro do cluster do subnet group mostra fielmente o que o Terraform declara: um grupo com duas subnets em AZs diferentes, onde a AWS posiciona o RDS. Ligação pontilhada sem seta das subnets ao RDS.
- **Route Table dentro da VPC:** ela é um recurso da VPC; o IGW também é anexado à VPC, por isso os dois ficam dentro do cluster.
- **Ícone do instance profile:** a biblioteca não tem ícone específico de instance profile; usa-se o de IAM Role (o `LabInstanceProfile` entrega a `LabRole` à EC2), com o rótulo "LabInstanceProfile (data source)".
- **Setas:** `Edge(label="HTTP :80")` em Usuário → IGW e Route Table → EC2; `Edge(label="PostgreSQL :5432")` em EC2 → RDS; `Edge(style="dashed")` no instance profile.

**Cabeçalho do script:** docstring em PT-BR com: o que o script gera; pré-requisitos (WSL, Graphviz, venv); os 3 comandos acima; o aviso de não editar o PNG à mão e de que `docs/img/diagrama.png` é o exemplo do template e não deve ser alterado.

**Convenções:** o script não está em `docker/` nem `terraform/`, então a regra de `# TODO:` do steering não se aplica a ele.

### 2. Documento — `docs/architecture-design.md`

Reescrito a partir do template: sai o bloco `> **Instruções:**` e todos os `<!-- TODO -->`; ficam os 7 títulos `##` e as subseções `###` de Componentes com o mesmo texto. Título `#` do documento: `# Design de Arquitetura — Moodle na AWS`.

| Seção | Conteúdo planejado |
|---|---|
| `## Visão Geral` | 3 parágrafos: objetivo (Moodle 4.1 no AWS Learn Lab, provisionado só com Terraform); serviços (VPC, EC2, RDS, 13 recursos em 3 módulos `networking`/`database`/`compute`); como roda (o `user_data` instala o Docker, grava Dockerfile/compose/.env, constrói a imagem e instala o Moodle apontando para o RDS); decisões de alto nível (RDS isolado, tudo como código, nenhum passo manual após o `apply`) |
| `## Diagrama de Arquitetura` | `![Diagrama de arquitetura](img/arquitetura.png)` + 2–3 linhas do fluxo: navegador → IGW → route table → EC2 (Apache no contêiner, porta 80) → RDS na 5432 pela rede interna da VPC; nota de que a imagem é gerada por `docs/diagrams/arquitetura.py` |
| `## Decisões de Design` | tabela `Componente | Escolha | Justificativa` com as 6 linhas do template (abaixo) + 9 decisões do projeto |
| `## Componentes` | uma subseção por recurso, com nome Terraform, configuração e papel (abaixo) |
| `## Segurança` | lista por tema (rede, credenciais, instância, CI) + subseção "Limitação conhecida" |
| `## Escalabilidade` | "Limites atuais" + tabela `Melhoria | O que resolve | Mudança no Terraform/CI` |
| `## Custo Estimado` | tabela do template com os valores do usuário + link; escrito só depois do pedido ao usuário (tarefa 6) |
| `## Validação` | lista do que foi verificado + "Evidências (prints)" com lugar reservado para o usuário |

#### Decisões de Design — justificativas

Linhas do template (a coluna "Escolha" é a do código):

| Componente | Escolha | Linha de raciocínio da justificativa |
|---|---|---|
| Tipo de instância EC2 | `t3.medium` | 2 vCPU / 4 GiB: o build da imagem (compilação de extensões PHP) e o Apache + PHP do Moodle não cabem com folga em 1–2 GiB; burstable, então o custo acompanha o uso baixo de um ambiente de estudo; é um tipo permitido no Learn Lab. Fica em variável (`ec2_instance_type`) para trocar sem mexer no módulo |
| Engine do banco | RDS PostgreSQL 15 | mesmo engine do `docker-compose.yml` local (o código e a extensão `pdo_pgsql` são os mesmos nos dois ambientes); serviço gerenciado (patches, backups automáticos) em vez de um contêiner de banco na EC2, que perderia dados se a instância fosse recriada |
| Classe do RDS | `db.t3.micro` | a menor classe com PostgreSQL 15; carga de poucos usuários simultâneos; disponível no Learn Lab e com menor custo por hora |
| AMI | Amazon Linux 2023 | buscada por `data "aws_ami"` (`most_recent`, owner `amazon`), então sempre sai com os patches mais recentes e sem ID fixo que muda por região; Docker disponível no `dnf`; otimizada para EC2 e com suporte a IMDSv2 |
| Topologia de rede | 1 pública + 2 privadas | a EC2 precisa de IP público e rota para o IGW (HTTP e SSH); o RDS fica em subnets sem rota para a internet; o DB subnet group exige subnets em pelo menos 2 AZs, mesmo com `multi_az = false` |
| Acesso IAM na EC2 | `LabInstanceProfile` via data source | o Learn Lab proíbe criar IAM (`aws_iam_role`/`instance_profile` dariam `AccessDenied`); o data source só lê o profile que o Lab já fornece, que entrega a `LabRole` à EC2 |

Decisões do projeto (requisito 4.3), na mesma tabela:

1. **Arquivos embutidos no `user_data` (`templatefile` + `file`)** — repositório privado: clonar exigiria um token no `user_data`, visível no console. O Terraform lê `docker/Dockerfile` e `docker/docker-compose.prod.yml` e o script os grava em `/opt/moodle/`. O `replace(…, "\r", "")` protege contra CRLF de checkout no Windows.
2. **Instalação automática e idempotente** — `install.php --non-interactive` como `www-data` dentro do contêiner, só se `config.php` não existir; o volume `moodle_html` guarda o `config.php`, então reinícios não reinstalam. Antes, o script espera o RDS aceitar conexões (até 10 min), porque o RDS pode terminar depois da EC2.
3. **IMDSv2 obrigatório** — sem token, o endpoint de metadados não responde; bloqueia o roubo de credenciais da instância via SSRF (uma requisição forjada pela aplicação). O script já usa token para ler o `public-hostname`.
4. **`base64gzip`** — o `user_data` carrega o Dockerfile e o compose; comprimido, fica bem abaixo do limite de 16 KB da AWS. O cloud-init descompacta sozinho.
5. **Compose v2 + buildx dos releases oficiais** — o `dnf` do AL2023 instala o Docker Engine sem o plugin Compose, e `docker compose build` exige o buildx. Versões fixas (`v2.40.3`, `v0.39.1`) tornam o boot reproduzível.
6. **Disco raiz de 20 GB `gp3`** — os 8 GB padrão da AMI não comportam com folga o Docker, a imagem do Moodle e os volumes; `gp3` tem desempenho base melhor que `gp2` por custo menor por GB.
7. **`docker-compose.prod.yml` sem serviço `db`** — o banco é o RDS; manter o arquivo local (`docker-compose.yml`, com PostgreSQL) intacto deixa o ambiente local e o da AWS independentes.
8. **`terraform-plan.yml` só manual; tfplan sem artifact** — as credenciais do Lab duram ~4 h, um plan automático falharia com token expirado; o tfplan guarda as senhas em texto puro e um artifact seria baixável por qualquer leitor do repositório.
9. **hadolint `--failure-threshold warning --ignore DL3008`** — o CI falha em warnings (não só erros); a DL3008 (fixar versão de pacotes `apt`) é ignorada porque versões fixas do Debian quebram o build quando o repositório remove a versão antiga. A `DL3059` (nível info) continua aparecendo no log sem bloquear o CI (fonte: `.kiro/specs/docker-local-fixes/bugfix.md`, item 2.8).

#### Componentes — subseções

As 7 do template, mais três novas `###` (dentro de `## Componentes`, depois das do template, para não alterar a ordem original):

| Subseção | Recursos Terraform |
|---|---|
| `### VPC` | `aws_vpc.main` — `10.0.0.0/16`, `us-east-1`, `enable_dns_hostnames = true` (necessário para a EC2 receber o DNS público usado como `wwwroot`), tag `${project_name}-vpc` |
| `### Subnets` | tabela: nome, tipo, CIDR, AZ, hospeda (`public`, `private_a`, `private_b`) |
| `### Internet Gateway e Route Table` | `aws_internet_gateway.main`, `aws_route_table.public` (`0.0.0.0/0 → IGW`), `aws_route_table_association.public`; as privadas usam a route table principal da VPC (só rota local) |
| `### Security Group — EC2` | tabela de regras (direção, porta, origem, motivo) |
| `### Security Group — RDS` | tabela de regras; origem por referência ao SG, não CIDR |
| `### Instância EC2` | `aws_instance.moodle`: tipo, AMI (data source), subnet, key pair, `LabInstanceProfile`, IMDSv2, disco, `user_data` e os 7 passos que ele executa no boot |
| `### RDS PostgreSQL` | `aws_db_instance.moodle`: engine/versão, classe, 20 GB `gp2`, `publicly_accessible`, `multi_az`, `skip_final_snapshot`, subnet group, SG; o Moodle usa `address` (sem porta) como host |
| `### DB Subnet Group` | `aws_db_subnet_group.main` — as 2 subnets privadas |
| `### Key Pair` | `aws_key_pair.moodle` — chave pública de `var.ec2_public_key` (a privada nunca sai da máquina do aluno) |
| `### Data sources (AMI e LabInstanceProfile)` | `data.aws_ami.al2023`, `data.aws_iam_instance_profile.lab` |

#### Escalabilidade — tabela de melhorias

| Melhoria | O que resolve | Mudança no Terraform/CI |
|---|---|---|
| ALB + Auto Scaling Group | ponto único de falha; escala horizontal; HTTPS | novo módulo com `aws_lb`, `aws_lb_target_group`, `aws_lb_listener` (443 com `aws_acm_certificate`); `aws_launch_template` (o `user_data` atual) + `aws_autoscaling_group` em subnets públicas/privadas de 2 AZs; SG da EC2 aceitando 80 só do SG do ALB; `moodledata` compartilhado (EFS: `aws_efs_file_system` + mount targets) e sessões em cache (ElastiCache) |
| RDS Multi-AZ | falha de AZ do banco | `multi_az = true`, `storage_encrypted = true`, `backup_retention_period >= 7`, `deletion_protection = true`, `skip_final_snapshot = false` |
| Imagem no ECR | build lento em cada instância nova; versão não rastreável | `aws_ecr_repository`; job no CI que faz build/push; compose com `image:` em vez de `build:`; o `user_data` só faz `docker pull` |
| Backend S3 + DynamoDB | state só na máquina do aluno; plan do CI sempre "13 to add"; sem lock | descomentar o `backend "s3"` de `terraform/main.tf`; bucket versionado e cifrado + tabela DynamoDB para lock; `terraform init -migrate-state` |
| OIDC no CI | chaves de acesso em secrets | `aws_iam_openid_connect_provider` + `aws_iam_role` com trust no GitHub; workflow com `permissions: id-token: write` e `role-to-assume` |
| Segredos fora do `user_data` | senhas visíveis no console | `aws_secretsmanager_secret` (ou `aws_ssm_parameter` `SecureString`); política na role da EC2; o `user_data` lê o segredo no boot |

As linhas que exigem IAM, ACM ou Route 53 são **proibidas no Learn Lab** (steering, seção 4); o documento diz isso explicitamente, para ficar claro que é o caminho de produção, não algo esquecido.

#### Segurança — itens e limitação

Itens do requisito 6.1, agrupados em **Rede** (RDS privado; SGs; SSH restrito com `validation`), **Credenciais** (`sensitive` sem `default`; `validation` das senhas; `.gitignore`; `terraform.tfvars.example` só com placeholders; `.env` com `chmod 600`), **Instância** (IMDSv2; `LabInstanceProfile` sem criar IAM) e **CI** (`permissions: contents: read`; secrets mascarados; tfplan sem artifact).

**Limitação conhecida:** os valores de `db_password` e `moodle_admin_password` são interpolados no `user_data`. `sensitive = true` só esconde o valor na saída do Terraform; o `user_data` fica legível para quem tem acesso à conta (console da EC2 → "View user data" ou o endpoint de metadados de dentro da instância) e também no state local. Em produção: Secrets Manager ou SSM Parameter Store, lidos no boot pela role da instância.

#### Validação

Lista com: `terraform plan` → `Plan: 13 to add, 0 to change, 0 to destroy`; `terraform apply` concluído; `scripts/health-check.sh` com exit 0 no DNS público da EC2, ~8 min após o apply (tempo do boot: Docker, build da imagem, espera do RDS e `install.php`); `terraform-plan.yml` verde no GitHub. Subseção "Evidências" com uma frase indicando que os prints serão anexados em `docs/img/` — sem links para imagens que ainda não existem.

### 3. `docs/processo-desenvolvimento.md`

Só a última linha da tabela: `| Documentação de arquitetura | Claude Code | a definir |` → `| Documentação de arquitetura e diagrama | Claude Code | \`.kiro/specs/docs-arquitetura/\` |`.

---

## Error Handling

| Situação | Tratamento |
|---|---|
| `pip install diagrams` falha (sem rede, versão do Python) | parar e avisar o usuário; não instalar em outro lugar nem dentro do repositório |
| Graphviz ausente/erro do `dot` no WSL | parar e avisar (o usuário disse que está instalado; confirmado `/usr/bin/dot` 2.43.0) |
| Algum ícone não existe na versão instalada da `diagrams` | trocar pelo ícone equivalente mais próximo da mesma categoria AWS e registrar a troca na tarefa |
| Imagem ilegível (rótulos sobrepostos) | ajustar `graph_attr`/quebras de linha nos rótulos e gerar de novo |
| Usuário ainda não tem os valores do custo | a tarefa de custo fica aberta (`[ ]`) com o motivo; nada de placeholder |

---

## Testing Strategy

O `pytest tests/` só verifica o **template**, não o documento entregue. Por isso a verificação do documento é feita por comandos (bash, no WSL):

```bash
grep -c "<!-- TODO" docs/architecture-design.md        # esperado: 0
for t in "Visão Geral" "Diagrama de Arquitetura" "Decisões de Design" "Componentes" \
         "Segurança" "Escalabilidade" "Custo Estimado"; do
  grep -qx "## $t" docs/architecture-design.md && echo "ok  $t" || echo "FALTA $t"
done
grep -c "Faça uma cópia deste arquivo" docs/architecture-design.md   # esperado: 0
git status --short                                      # só arquivos do escopo
git diff --stat docs/img/diagrama.png                   # esperado: vazio
```

Além disso:

- **Imagem:** abrir `docs/img/arquitetura.png` (ferramenta Read) e conferir item a item o Requisito 2.
- **Fidelidade:** revisar o documento contra a tabela "Fontes dos valores" acima.
- **Regressão:** `pytest tests/`.
