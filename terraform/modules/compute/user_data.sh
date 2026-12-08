#!/bin/bash
# TODO: Ajuste a versão do docker-compose se uma versão mais recente for necessária
set -euo pipefail

# Log para arquivo — sem process substitution (incompatível com cloud-init)
LOG=/var/log/user-data.log
exec >> $LOG 2>&1

echo "[user-data] $(date) — Iniciando configuracao da EC2..."

# =============================================================================
# 1. Instalar Docker Engine 24+ via dnf (Amazon Linux 2023)
# =============================================================================
echo "[user-data] Instalando Docker..."
dnf install -y docker

echo "[user-data] Habilitando servico Docker..."
systemctl enable --now docker
usermod -aG docker ec2-user

# =============================================================================
# 2. Instalar Docker Compose v2 como plugin CLI
# =============================================================================
echo "[user-data] Instalando Docker Compose v2..."
mkdir -p /usr/local/lib/docker/cli-plugins

COMPOSE_VERSION="v2.29.7"
COMPOSE_URL="https://github.com/docker/compose/releases/download/$${COMPOSE_VERSION}/docker-compose-linux-x86_64"
curl -fsSL "$COMPOSE_URL" -o /usr/local/lib/docker/cli-plugins/docker-compose
chmod +x /usr/local/lib/docker/cli-plugins/docker-compose

echo "[user-data] Docker Compose: $(docker compose version)"

# =============================================================================
# 3. Preparar diretorio e arquivos da aplicacao
# =============================================================================
echo "[user-data] Preparando /opt/moodle..."
mkdir -p /opt/moodle

# =============================================================================
# 4. Gerar .env com as variaveis do RDS (substituidas pelo templatefile)
# =============================================================================
cat > /opt/moodle/.env << EOF
POSTGRES_DB=${db_name}
POSTGRES_USER=${db_user}
POSTGRES_PASSWORD=${db_password}
MOODLE_DATABASE_TYPE=pgsql
MOODLE_DATABASE_HOST=${db_host}
MOODLE_DATABASE_PORT_NUMBER=${db_port}
MOODLE_DATABASE_NAME=${db_name}
MOODLE_DATABASE_USER=${db_user}
MOODLE_DATABASE_PASSWORD=${db_password}
MOODLE_USERNAME=admin
MOODLE_PASSWORD=${moodle_admin_password}
MOODLE_SITE_NAME=Moodle Challenge AWS
# SSL obrigatorio no RDS PostgreSQL 15 (rds.force_ssl=1). Os caminhos
# inexistentes evitam que a libpq tente ler /root/.postgresql como usuario
# do Apache (erro "Permission denied" no certificado de cliente).
PGSSLMODE=require
PGSSLCERT=/tmp/nonexistent.crt
PGSSLKEY=/tmp/nonexistent.key
EOF

# =============================================================================
# 5. Criar docker-compose.yml
# =============================================================================
cat > /opt/moodle/docker-compose.yml << 'COMPOSEFILE'
services:
  moodle:
    image: bitnamilegacy/moodle:4.5.4
    restart: unless-stopped
    ports:
      - "80:8080"
    env_file:
      - .env
    volumes:
      - moodle_data:/bitnami/moodle
      - moodle_www:/bitnami/moodledata

volumes:
  moodle_data:
  moodle_www:
COMPOSEFILE

# =============================================================================
# 6. Subir Moodle
# =============================================================================
echo "[user-data] Subindo Moodle com docker compose..."
cd /opt/moodle
docker compose up -d

echo "[user-data] $(date) — Moodle iniciando na porta 80. Aguarde ~5 min."
