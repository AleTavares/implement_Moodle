# Design Document

> Spec gerada com Claude Code, seguindo o processo e o steering do projeto. Ver `docs/processo-desenvolvimento.md`.

## Overview

O módulo `compute` cria uma EC2 na subnet pública que, no primeiro boot, executa o `user_data.sh`. O script instala o Docker, grava o `Dockerfile` e o `docker-compose.prod.yml` (embutidos pelo Terraform), constrói e sobe o contêiner do Moodle e roda a instalação via CLI apontando para o RDS. Nenhum passo manual é necessário depois do `terraform apply`.

```
terraform apply
 ├─ networking  → VPC, subnets, SGs
 ├─ database    → RDS (o Terraform espera ficar "available", ~5–10 min)
 └─ compute     → recebe subnet + SG do networking e address do database
       aws_key_pair + aws_instance (user_data = templatefile(...), gzip)
              │ 1º boot (~10 min)
              ▼
   instala Docker → grava /opt/moodle/{Dockerfile, docker-compose.yml, .env}
   → docker compose up -d --build → espera RDS na 5432
   → install.php (só se não houver config.php) → Moodle em http://<dns>:80
```

Como o `user_data` referencia o `address` do RDS, o Terraform cria a EC2 **depois** do RDS. Essa dependência implícita dispensa `depends_on`.

---

## Arquitetura dos arquivos

| Arquivo | Ação | Conteúdo |
|---|---|---|
| `.gitattributes` | novo | `*.sh`, `docker/Dockerfile` e `docker/*.yml` com `eol=lf` |
| `docker/docker-compose.prod.yml` | novo | serviço `moodle` só com build, porta, `env_file` e volumes |
| `terraform/modules/compute/user_data.sh` | novo | template do script de boot |
| `terraform/modules/compute/main.tf` | reescrito | data sources, `aws_key_pair`, `aws_instance` |
| `terraform/modules/compute/variables.tf` | reescrito | entradas do módulo |
| `terraform/modules/compute/outputs.tf` | reescrito | `ec2_public_dns`, `ec2_instance_id` reais |
| `terraform/main.tf` | alterado | bloco `module "compute"` com as novas entradas |
| `terraform/outputs.tf` | alterado | + `ec2_public_dns`; TODO pendente vira TODO de melhoria |
| `terraform/variables.tf` | alterado | `validation` em `moodle_admin_password` e `db_password` |
| `docs/processo-desenvolvimento.md` | alterado | linha do compute: "a criar" → caminho da spec |

---

## Components and Interfaces

### Módulo compute — entradas (`variables.tf`)

| Variável | Tipo | Sensível | Origem no `main.tf` raiz |
|---|---|---|---|
| `project_name` | string | não | `var.project_name` |
| `ec2_instance_type` | string | não | `var.ec2_instance_type` |
| `ec2_public_key` | string | sim | `var.ec2_public_key` |
| `public_subnet_id` | string | não | `module.networking.public_subnet_id` |
| `ec2_security_group_id` | string | não | `module.networking.ec2_security_group_id` |
| `db_host` | string | não | `module.database.rds_endpoint` |
| `db_port` | number | não | `module.database.rds_port` |
| `db_name` | string | não | `var.db_name` |
| `db_username` | string | sim | `var.db_username` |
| `db_password` | string | sim | `var.db_password` |
| `moodle_admin_password` | string | sim | `var.moodle_admin_password` |

A variável `aws_region` do stub sai do módulo, porque o compute não a usa (a região vem do provider).

### Módulo compute — recursos (`main.tf`)

```hcl
data "aws_ami" "al2023" {
  most_recent = true
  owners      = ["amazon"]
  filter { name = "name"         values = ["al2023-ami-2023.*-x86_64"] }   # exclui a variante "minimal"
  filter { name = "architecture" values = ["x86_64"] }
}

data "aws_iam_instance_profile" "lab" {
  name = "LabInstanceProfile"   # confirmado na conta; nunca criado (restrição do Lab)
}

locals {
  user_data = replace(templatefile("${path.module}/user_data.sh", {
    dockerfile            = file("${path.module}/../../../docker/Dockerfile")
    compose_prod          = file("${path.module}/../../../docker/docker-compose.prod.yml")
    db_host               = var.db_host
    db_port               = var.db_port
    db_name               = var.db_name
    db_username           = var.db_username
    db_password           = var.db_password
    moodle_admin_password = var.moodle_admin_password
  }), "\r", "")   # 2ª defesa contra CRLF da cópia do Windows
}

resource "aws_key_pair" "moodle"  { key_name = "${var.project_name}-key", public_key = var.ec2_public_key }

resource "aws_instance" "moodle" {
  ami                         = data.aws_ami.al2023.id
  instance_type               = var.ec2_instance_type
  subnet_id                   = var.public_subnet_id
  vpc_security_group_ids      = [var.ec2_security_group_id]
  key_name                    = aws_key_pair.moodle.key_name
  iam_instance_profile        = data.aws_iam_instance_profile.lab.name
  user_data_base64            = base64gzip(local.user_data)
  user_data_replace_on_change = true
  metadata_options { http_endpoint = "enabled", http_tokens = "required" }
  root_block_device { volume_type = "gp3", volume_size = 20 }
  tags = { Name = "${var.project_name}-ec2" }
}
```

(O bloco acima é um esboço. O código final segue o `terraform fmt`, com um atributo por linha.)

### `user_data.sh` — etapas

O script é um **template**: o Terraform substitui `${...}` antes do envio. Por isso, as variáveis do próprio shell são escritas `$${VAR}`, e o script evita `%{`, que é uma diretiva de template.

1. `#!/bin/bash`, `set -euo pipefail`, `exec > >(tee -a /var/log/user-data.log) 2>&1`. Com isso, toda a saída vai para o log e para o console da EC2.
2. **Docker:** `dnf install -y docker` e `systemctl enable --now docker`.
3. **Plugins**, baixados com `curl -fsSL` para `/usr/local/lib/docker/cli-plugins/` e `chmod +x`:
   - Compose **v2.40.3** (`docker-compose-linux-x86_64`). O desafio e a rubrica pedem "Docker Compose v2". O projeto já lançou a linha v5 (hoje v5.8.1), mas fixamos o último 2.x para casar com o enunciado. A troca de versão fica como `# TODO:`.
   - buildx **v0.39.1** (`buildx-v0.39.1.linux-amd64`). O `compose build` exige o buildx, e o `dnf` não o instala.
4. **Arquivos**, em `/opt/moodle/` via heredoc com delimitador entre aspas (`<<'EOF'`), para o shell não expandir `$` do conteúdo:
   - `Dockerfile` ← `${dockerfile}`.
   - `docker-compose.yml` ← `${compose_prod}`. Com esse nome, os comandos não precisam de `-f`.
   - `.env` com `chmod 600`. Os valores ficam entre **aspas simples**, porque o Compose interpolaria `$` dentro do `env_file`:
     ```
     MOODLE_DB_HOST='${db_host}'   MOODLE_DB_PORT='${db_port}'   MOODLE_DB_NAME='${db_name}'
     MOODLE_DB_USER='${db_username}'   MOODLE_DB_PASSWORD='${db_password}'
     MOODLE_ADMIN_PASSWORD='${moodle_admin_password}'
     ```
5. **wwwroot via IMDSv2:** primeiro um `PUT /latest/api/token` (o token vale 300 s), depois `GET /latest/meta-data/public-hostname` com o header do token. O resultado é anexado ao `.env` como `MOODLE_WWWROOT='http://<dns>'`.
6. `cd /opt/moodle && docker compose up -d --build`. O primeiro build leva ~5 min, porque baixa o Moodle dentro da imagem.
7. **Espera do RDS:** até 60 tentativas a cada 10 s (10 min) de `timeout 5 bash -c "</dev/tcp/$${DB_HOST}/$${DB_PORT}"`. O teste roda no host, sem dependências extras. Se esgotar, grava um erro no log e sai com `exit 1`.
8. **Instalação idempotente.** Se `docker compose exec -T moodle test -f /var/www/html/config.php` falhar (ainda não há instalação), o script roda:
   ```
   docker compose exec -T -u www-data moodle sh -c 'php admin/cli/install.php \
     --non-interactive --agree-license --lang=en \
     --wwwroot="$MOODLE_WWWROOT" --dataroot=/var/moodledata \
     --dbtype=pgsql --dbhost="$MOODLE_DB_HOST" --dbport="$MOODLE_DB_PORT" \
     --dbname="$MOODLE_DB_NAME" --dbuser="$MOODLE_DB_USER" --dbpass="$MOODLE_DB_PASSWORD" \
     --fullname="Moodle Challenge" --shortname="moodle" \
     --adminuser=admin --adminpass="$MOODLE_ADMIN_PASSWORD" --adminemail=admin@example.com'
   ```
   As aspas simples externas fazem o `$` ser expandido **dentro do contêiner**, a partir do `env_file`. Assim a senha nunca vira texto de comando montado pelo Terraform (Requisito 5.6).
   - No template, esses `$MOODLE_*` não usam chaves, então o Terraform não os interpreta. Mesmo assim, o código final usa `$${...}` em todas as variáveis de shell, por consistência.
9. Por fim, grava no log `Moodle instalado em http://<dns>`.

O `config.php` fica em `/var/www/html`, que é um volume nomeado. Se o contêiner for recriado, o passo 8 encontra o arquivo e pula a instalação.

### `docker/docker-compose.prod.yml`

```yaml
# TODO: em produção, publicar a imagem num registry (ECR) e usar "image:" em vez de build na EC2
services:
  moodle:
    build: { context: ., dockerfile: Dockerfile }
    restart: unless-stopped
    ports: ["80:80"]
    env_file: [.env]
    volumes:
      - moodle_html:/var/www/html
      - moodle_data:/var/moodledata
volumes:
  moodle_html:
  moodle_data:
```

Os volumes reaproveitam o conteúdo da imagem na primeira montagem. Isso inclui a posse `www-data` de `/var/moodledata`, que vem do Dockerfile.

### Raiz

- `outputs.tf`: `output "ec2_public_dns" { value = module.compute.ec2_public_dns }`. O TODO pendente é trocado por `# TODO: em produção, expor a URL HTTPS de um load balancer`.
- `variables.tf`, validações novas:
  - `moodle_admin_password`: `length >= 8`, com `[A-Z]`, `[a-z]`, `[0-9]` e `[^A-Za-z0-9]` (política padrão do Moodle). Também sem `'`, que fecharia as aspas do `.env`.
  - `db_password` (**adição deste design**, fora do Requisito 6.4): de 8 a 41 caracteres, sem `/`, `@`, `"`, `'` e espaço. As 4 primeiras restrições são da AWS para senhas do RDS; o `'` é pelo `.env`. Sem essa validação, o erro só apareceria no meio do `apply`, depois do RDS começar a ser criado.

---

## Error Handling

| Falha | Onde aparece | Comportamento |
|---|---|---|
| Senha fora da política | `terraform plan` | `validation` com mensagem em PT-BR; nada é criado |
| Script com CRLF | evitado | `.gitattributes` + `replace(..., "\r", "")` |
| Download de plugin falha | log do boot | `curl -f` + `set -e` param o script com erro registrado |
| RDS inacessível por 10 min | log do boot | mensagem de erro e `exit 1`, sem instalação parcial |
| Reboot / recriação do contêiner | — | `restart: unless-stopped` + volumes; a instalação não roda de novo |
| Alteração no script | `terraform apply` | `user_data_replace_on_change` recria a EC2 |

Diagnóstico na AWS: `ssh -i ~/.ssh/moodle-aws ec2-user@<dns>` e `sudo tail -f /var/log/user-data.log`. Também é possível ver a saída no console: EC2 → Actions → Monitor → Get system log.

---

## Testing Strategy

Feito pelo Claude Code, sem credenciais:
1. `terraform fmt -check -recursive`, `terraform init -backend=false`, `terraform validate`.
2. **Renderização do `user_data`:** numa pasta temporária fora do repositório, um `templatefile()` com valores fictícios (incluindo senhas com `$`, `!` e `&`) grava o script final. Nesse script roda-se `bash -n` (checagem de sintaxe), e confere-se que não sobrou `\r` e que o tamanho comprimido é bem menor que 16 KB.
3. `pytest tests/`: o `# TODO:` no `user_data.sh` e no `docker-compose.prod.yml`, e os três arquivos do módulo.
4. **Teste negativo das validações**, como na spec anterior: senha fraca e senha com `'` devem ser recusadas.

Feito pelo usuário (com credenciais):
5. `terraform plan` → **13 to add**.
6. `terraform apply`, aguardar ~15 min e rodar `./scripts/health-check.sh http://<ec2_public_dns>` → exit 0.
7. `terraform destroy` ao final da sessão do Lab, para não consumir crédito.

Sem novos testes pytest: as regras desta spec são de infraestrutura e são verificadas pelo `validate`, pela renderização e pelo health check real. Os testes do template continuam cobrindo a estrutura.
