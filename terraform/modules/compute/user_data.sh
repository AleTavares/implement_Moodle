#!/bin/bash
# user_data.sh — inicializacao da EC2 (Amazon Linux 2023)
# Instala Docker e Compose v2, obtem os arquivos Docker do repositorio,
# configura o Moodle para usar o RDS PostgreSQL externo e sobe o container.
# Sem container PostgreSQL local. Idempotente e re-executavel via
# `systemctl start moodle-deploy` ou /usr/local/bin/moodle-deploy.sh.
set -euo pipefail

APP_DIR=/opt/moodle
REPO_URL='${repo_url}'
DB_HOST='${db_host}'
DB_PORT='${db_port}'
DB_NAME='${db_name}'
DB_USER='${db_user}'
DB_PASSWORD='${db_password}'
LOG=/var/log/moodle-deploy.log
COMPOSE_VERSION="2.32.4"

log() { echo "[$(date -u +%FT%TZ)] $*" | tee -a "$LOG"; }

export DEPLOY_REPO_URL="$REPO_URL"
export DEPLOY_DB_HOST="$DB_HOST" DEPLOY_DB_PORT="$DB_PORT" DEPLOY_DB_NAME="$DB_NAME"
export DEPLOY_DB_USER="$DB_USER" DEPLOY_DB_PASSWORD="$DB_PASSWORD"

# ---------------------------------------------------------------------------
# 1. Docker Engine (pacote nativo do AL2023) e Compose v2 (binario oficial
#    do GitHub, versao fixa, checksum SHA-256 verificado). Idempotente.
# ---------------------------------------------------------------------------
install_docker() {
  if ! command -v docker >/dev/null 2>&1; then
    dnf install -y docker
  fi
  systemctl enable --now docker

  local plugin=/usr/local/lib/docker/cli-plugins/docker-compose
  if [ ! -x "$plugin" ] || ! docker compose version >/dev/null 2>&1; then
    mkdir -p /usr/local/lib/docker/cli-plugins
    local tmp
    tmp=$(mktemp -d)
    curl -fsSL -o "$tmp/docker-compose-linux-x86_64" \
      "https://github.com/docker/compose/releases/download/v$COMPOSE_VERSION/docker-compose-linux-x86_64"
    curl -fsSL -o "$tmp/docker-compose-linux-x86_64.sha256" \
      "https://github.com/docker/compose/releases/download/v$COMPOSE_VERSION/docker-compose-linux-x86_64.sha256"
    ( cd "$tmp" && sha256sum -c docker-compose-linux-x86_64.sha256 ) >> "$LOG" 2>&1
    install -m 0755 "$tmp/docker-compose-linux-x86_64" "$plugin"
    rm -rf "$tmp"
  fi
  docker compose version >> "$LOG" 2>&1
}

# ---------------------------------------------------------------------------
# 2. Arquivos Docker do repositorio (Dockerfile, compose, entrypoint).
#    git clone com fallback para tarball do codeload e retentativas.
# ---------------------------------------------------------------------------
fetch_repo() {
  if [ -d "$APP_DIR/docker" ] && [ -f "$APP_DIR/docker/Dockerfile" ]; then
    log "Repositorio ja presente em $APP_DIR"
    return 0
  fi
  local attempt
  for attempt in 1 2 3; do
    if git clone --depth 1 "$REPO_URL" "$APP_DIR" >> "$LOG" 2>&1; then
      log "Clone concluido (tentativa $attempt)"
      return 0
    fi
    log "Clone falhou (tentativa $attempt); tentando tarball do codeload"
    local repo_path tarball
    repo_path=$(printf '%s' "$REPO_URL" | sed -e 's|https://github.com/||' -e 's|\.git$||')
    tarball=$(mktemp -d)
    if curl -fsSL -o "$tarball/repo.tgz" "https://codeload.github.com/$repo_path/tar.gz/refs/heads/main" \
       || curl -fsSL -o "$tarball/repo.tgz" "https://codeload.github.com/$repo_path/tar.gz/refs/heads/master"; then
      mkdir -p "$APP_DIR"
      tar -xzf "$tarball/repo.tgz" -C "$APP_DIR" --strip-components=1
      rm -rf "$tarball"
      log "Repositorio obtido via codeload"
      return 0
    fi
    rm -rf "$tarball"
    sleep $((attempt * 10))
  done
  log "ERRO: nao foi possivel obter o repositorio em $REPO_URL"
  return 1
}

# ---------------------------------------------------------------------------
# 3. Ambiente com as variaveis do RDS (hostname sem porta; porta separada).
#    Escrita protegida (umask), sem eco da senha em logs.
# ---------------------------------------------------------------------------
write_env() {
  ( umask 077
    cp "$APP_DIR/docker/.env.example" "$APP_DIR/docker/.env"
    sed -i \
      -e "s|^POSTGRES_DB=.*|POSTGRES_DB=$DB_NAME|" \
      -e "s|^POSTGRES_USER=.*|POSTGRES_USER=$DB_USER|" \
      -e "s|^POSTGRES_PASSWORD=.*|POSTGRES_PASSWORD=$DB_PASSWORD|" \
      -e "s|^MOODLE_DATABASE_HOST=.*|MOODLE_DATABASE_HOST=$DB_HOST|" \
      -e "s|^MOODLE_DATABASE_PORT_NUMBER=.*|MOODLE_DATABASE_PORT_NUMBER=$DB_PORT|" \
      -e "s|^MOODLE_DATABASE_NAME=.*|MOODLE_DATABASE_NAME=$DB_NAME|" \
      -e "s|^MOODLE_DATABASE_USER=.*|MOODLE_DATABASE_USER=$DB_USER|" \
      -e "s|^MOODLE_DATABASE_PASSWORD=.*|MOODLE_DATABASE_PASSWORD=$DB_PASSWORD|" \
      "$APP_DIR/docker/.env" >> "$LOG" 2>&1
    chmod 600 "$APP_DIR/docker/.env" )
  log ".env do RDS gerado"
}

# ---------------------------------------------------------------------------
# 4. Compose para AWS: somente o servico moodle (RDS externo), porta 80,
#    volumes nomeados para persistencia e restart apos reboot.
# ---------------------------------------------------------------------------
write_compose() {
  cat > "$APP_DIR/docker/docker-compose.aws.yml" <<'YAML'
services:
  moodle:
    build:
      context: .
      dockerfile: Dockerfile
    restart: unless-stopped
    ports:
      - "80:80"
    env_file:
      - .env
    volumes:
      - moodle_data:/var/www/html
      - moodle_www:/var/moodledata

volumes:
  moodle_data:
  moodle_www:
YAML
  log "docker-compose.aws.yml gerado"
}

# ---------------------------------------------------------------------------
# 5. Build e subida do Moodle, com retentativas (build longo na primeira vez).
# ---------------------------------------------------------------------------
deploy_moodle() {
  local attempt
  for attempt in 1 2 3; do
    if ( cd "$APP_DIR/docker" \
         && docker compose -f docker-compose.aws.yml build ) >> "$LOG" 2>&1; then
      log "Imagem construida (tentativa $attempt)"
      break
    fi
    log "Build falhou (tentativa $attempt)"
    [ "$attempt" -eq 3 ] && return 1
    sleep $((attempt * 15))
  done
  ( cd "$APP_DIR/docker" && docker compose -f docker-compose.aws.yml up -d ) >> "$LOG" 2>&1
  log "docker compose up -d concluido"
  docker compose ls >> "$LOG" 2>&1 || true
  docker ps --format '{{.Names}} {{.Status}} {{.Ports}}' >> "$LOG" 2>&1 || true
}

main() {
  mkdir -p "$(dirname "$LOG")"
  log "== deploy iniciado =="
  dnf install -y git >> "$LOG" 2>&1 || true
  install_docker
  fetch_repo
  write_env
  write_compose
  deploy_moodle
  log "== deploy concluido =="
}

# ---------------------------------------------------------------------------
# 6. Executa agora (cloud-init) e instala unidade systemd para permitir
#    re-execucao manual e apos reboot (oneshot, idempotente).
# ---------------------------------------------------------------------------
if [ ! -f /usr/local/bin/moodle-deploy.sh ]; then
  cp "$0" /usr/local/bin/moodle-deploy.sh
  chmod 0755 /usr/local/bin/moodle-deploy.sh
fi
cat > /etc/systemd/system/moodle-deploy.service <<'UNIT'
[Unit]
Description=Deploy do Moodle (Docker + RDS)
After=network-online.target docker.service
Wants=network-online.target

[Service]
Type=oneshot
RemainAfterExit=yes
ExecStart=/usr/local/bin/moodle-deploy.sh apache2-deploy
Environment=REDEPLOY=1

[Install]
WantedBy=multi-user.target
UNIT
systemctl daemon-reload
systemctl enable moodle-deploy.service >> "$LOG" 2>&1 || true

main "$@"

# TODO: health check pos-deploy com ./scripts/health-check.sh http://<dns-publico> (tarefa 11).
