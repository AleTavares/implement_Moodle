#!/bin/bash
# user_data da EC2 (design.md, seção 7). Renderizado por templatefile(): só as variáveis do Terraform usam
# a sintaxe de cifrão e chaves; as variáveis de shell usam $nome, sem chaves, para não serem interpretadas pelo Terraform.
# TODO: o DNS público da EC2 muda se a instância for recriada (sem Elastic IP no Lab, R2.6); o wwwroot gravado no config.php do Moodle ficaria desatualizado.
# Nenhuma senha é registrada em log: este script não usa set -x e não imprime variáveis sensíveis.
set -euo pipefail
set +x

LOG_FILE=/var/log/user-data-moodle.log
exec > >(tee -a "$LOG_FILE") 2>&1

ENV_FILE=/root/moodle-install.env
CURRENT_STEP="inicializacao"

log() { echo "[$(date -u +%Y-%m-%dT%H:%M:%SZ)] $*"; }
step() { CURRENT_STEP="$*"; log "INICIO: $*"; }
ok() { log "SUCESSO: $CURRENT_STEP"; }

cleanup() {
  rc=$?
  rm -f "$ENV_FILE" /tmp/docker-compose /tmp/docker-compose.sha256
  if [ "$rc" -ne 0 ]; then
    log "FALHA: $CURRENT_STEP (codigo $rc)"
  fi
}
trap cleanup EXIT

# Valores não sensíveis do Terraform.
REPO_URL='${repo_url}'
REPO_REF='${repo_ref}'
DB_HOST='${db_host}'
DB_PORT='${db_port}'
DB_NAME='${db_name}'
DB_USER='${db_username}'
ADMIN_USER='${moodle_admin_user}'
ADMIN_EMAIL='${moodle_admin_email}'
COMPOSE_VERSION='${compose_version}'
# Senhas chegam em base64 (evita problemas de aspas e caracteres especiais) e nunca são impressas.
DB_PASSWORD="$(printf '%s' '${db_password_b64}' | base64 -d)"
ADMIN_PASSWORD="$(printf '%s' '${moodle_admin_password_b64}' | base64 -d)"

# Etapa 1: swap de 2 GB (a t3.micro tem 1 GiB de RAM, então o swap é necessário para o build e a instalação). Idempotente.
step "Swap de 2 GB"
if grep -q '/swapfile' /proc/swaps; then
  log "swap ja ativo"
else
  if [ ! -f /swapfile ]; then
    dd if=/dev/zero of=/swapfile bs=1M count=2048 status=none
    chmod 600 /swapfile
    mkswap /swapfile > /dev/null
  fi
  swapon /swapfile
fi
grep -q '^/swapfile' /etc/fstab || echo '/swapfile none swap sw 0 0' >> /etc/fstab
ok

# Etapa 2: Docker Engine e Git do repositório do Amazon Linux 2023.
step "Instalar Docker e Git"
dnf install -y docker git
systemctl enable --now docker
docker --version
docker_major="$(docker --version | sed -E 's/^Docker version ([0-9]+)\..*/\1/')"
if [ "$docker_major" -lt 24 ]; then
  log "Docker $docker_major encontrado; o requisito e 24 ou superior (R9.1)"
  exit 1
fi
ok

# Etapa 3: Docker Compose v2 (plugin das releases oficiais), com verificação de SHA-256.
step "Instalar Docker Compose $COMPOSE_VERSION"
PLUGIN_DIR=/usr/local/lib/docker/cli-plugins
if docker compose version 2>/dev/null | grep -qF "$COMPOSE_VERSION"; then
  log "Compose $COMPOSE_VERSION ja instalado"
else
  BASE_URL="https://github.com/docker/compose/releases/download/$COMPOSE_VERSION"
  ASSET=docker-compose-linux-x86_64
  curl -fsSL --retry 3 --retry-delay 5 -o /tmp/docker-compose "$BASE_URL/$ASSET"
  curl -fsSL --retry 3 --retry-delay 5 -o /tmp/docker-compose.sha256 "$BASE_URL/$ASSET.sha256"
  expected="$(awk '{print $1}' /tmp/docker-compose.sha256)"
  actual="$(sha256sum /tmp/docker-compose | awk '{print $1}')"
  if [ -z "$expected" ] || [ "$expected" != "$actual" ]; then
    log "SHA-256 do Compose nao confere com o publicado na release; abortando"
    exit 1
  fi
  log "SHA-256 do Compose confere com o publicado na release"
  install -d -m 0755 "$PLUGIN_DIR"
  install -m 0755 -o root -g root /tmp/docker-compose "$PLUGIN_DIR/docker-compose"
fi
docker compose version
ok

# Etapa 4: clonar o repositório público na referência pedida (não reclona se já existe).
step "Clonar $REPO_URL em $REPO_REF"
if [ -d /opt/moodle/.git ]; then
  log "/opt/moodle ja existe; nao reclonar"
else
  git clone --depth 1 --branch "$REPO_REF" "$REPO_URL" /opt/moodle
fi
ok

# Etapa 5: aguardar o RDS aceitar conexões TCP, com limite de tentativas.
step "Aguardar o RDS em $DB_HOST:$DB_PORT"
attempt=0
max_attempts=60
until timeout 5 bash -c 'exec 3<>/dev/tcp/$1/$2' _ "$DB_HOST" "$DB_PORT" 2> /dev/null; do
  attempt=$((attempt + 1))
  if [ "$attempt" -ge "$max_attempts" ]; then
    log "RDS nao respondeu apos $max_attempts tentativas"
    exit 1
  fi
  sleep 10
done
ok

# Etapa 6: construir a imagem com docker build (não usa docker compose build: o buildx pode faltar no AL2023).
step "Construir a imagem moodle-prod:local"
if docker image inspect moodle-prod:local > /dev/null 2>&1; then
  log "imagem moodle-prod:local ja existe"
else
  docker build -t moodle-prod:local -f /opt/moodle/docker/Dockerfile /opt/moodle/docker
fi
ok

# Etapa 7: compose de produção, sem serviço de banco e sem env_file de exemplo.
step "Gerar /opt/moodle/docker-compose.prod.yml"
cat > /opt/moodle/docker-compose.prod.yml <<'YAML'
services:
  moodle:
    image: moodle-prod:local
    container_name: moodle
    restart: unless-stopped
    ports:
      - "80:80"
    volumes:
      - moodle_code:/var/www/html
      - moodle_data:/var/moodledata

volumes:
  moodle_code:
  moodle_data:
YAML
ok

step "Subir o Moodle com docker compose up -d"
docker compose -p moodle -f /opt/moodle/docker-compose.prod.yml up -d
attempt=0
until docker exec moodle true 2> /dev/null; do
  attempt=$((attempt + 1))
  if [ "$attempt" -ge 30 ]; then
    log "contêiner moodle nao ficou disponivel"
    exit 1
  fi
  sleep 2
done
ok

# Etapa 8: instalação não interativa, somente se o config.php ainda não existe.
step "Instalar o Moodle por CLI"
if docker exec moodle test -f /var/www/html/config.php; then
  log "config.php ja existe; instalacao ignorada"
else
  # DNS público via IMDSv2 (token obrigatório).
  PUBLIC_DNS=""
  attempt=0
  while [ -z "$PUBLIC_DNS" ]; do
    TOKEN="$(curl -fsS -X PUT http://169.254.169.254/latest/api/token -H 'X-aws-ec2-metadata-token-ttl-seconds: 300' || true)"
    if [ -n "$TOKEN" ]; then
      PUBLIC_DNS="$(curl -fsS -H "X-aws-ec2-metadata-token: $TOKEN" http://169.254.169.254/latest/meta-data/public-hostname || true)"
    fi
    if [ -z "$PUBLIC_DNS" ]; then
      attempt=$((attempt + 1))
      if [ "$attempt" -ge 30 ]; then
        log "nao foi possivel obter o DNS publico pelo IMDSv2"
        exit 1
      fi
      sleep 5
    fi
  done
  log "DNS publico obtido: $PUBLIC_DNS"

  # Arquivo temporário 0600 só para repassar os valores ao contêiner; removido ao final (trap).
  umask 077
  printf '%s\n' \
    "MOODLE_WWWROOT=http://$PUBLIC_DNS" \
    "MOODLE_DBHOST=$DB_HOST" \
    "MOODLE_DBPORT=$DB_PORT" \
    "MOODLE_DBNAME=$DB_NAME" \
    "MOODLE_DBUSER=$DB_USER" \
    "MOODLE_DBPASS=$DB_PASSWORD" \
    "MOODLE_FULLNAME=Moodle Challenge" \
    "MOODLE_SHORTNAME=Moodle" \
    "MOODLE_ADMINUSER=$ADMIN_USER" \
    "MOODLE_ADMINPASS=$ADMIN_PASSWORD" \
    "MOODLE_ADMINEMAIL=$ADMIN_EMAIL" > "$ENV_FILE"
  umask 022

  # TODO: durante o install.php as senhas ficam visíveis na lista de processos do contêiner (risco aceito R15); o install.php só aceita --dbpass e --adminpass como argumentos.
  docker exec -u www-data --env-file "$ENV_FILE" -w /var/www/html moodle sh -c 'php admin/cli/install.php --non-interactive --agree-license --lang=en --wwwroot="$MOODLE_WWWROOT" --dataroot=/var/moodledata --dbtype=pgsql --dbhost="$MOODLE_DBHOST" --dbport="$MOODLE_DBPORT" --dbname="$MOODLE_DBNAME" --dbuser="$MOODLE_DBUSER" --dbpass="$MOODLE_DBPASS" --fullname="$MOODLE_FULLNAME" --shortname="$MOODLE_SHORTNAME" --adminuser="$MOODLE_ADMINUSER" --adminpass="$MOODLE_ADMINPASS" --adminemail="$MOODLE_ADMINEMAIL" --supportemail="$MOODLE_ADMINEMAIL"'
  rm -f "$ENV_FILE"
fi
ok

# Etapa 9: validar o HTTP na porta 80 e limpar segredos da memória do shell.
step "Validar o Moodle na porta 80"
attempt=0
until curl -fsS -o /dev/null --max-time 30 http://localhost/login/index.php; do
  attempt=$((attempt + 1))
  if [ "$attempt" -ge 12 ]; then
    log "Moodle nao respondeu na porta 80"
    exit 1
  fi
  sleep 10
done
unset DB_PASSWORD ADMIN_PASSWORD
ok
log "Implantacao do Moodle concluida"
