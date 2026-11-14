#!/bin/bash
# =============================================================================
# user_data.sh — Bootstrap da EC2: Docker + Docker Compose v2 + Moodle 4.x
#
# Executado uma única vez no primeiro boot da instância EC2.
# Variáveis interpoladas pelo Terraform templatefile():
#   db_host     — endpoint do RDS PostgreSQL (sem porta)
#   db_port     — porta do RDS (padrão 5432)
#   db_name     — nome do banco de dados
#   db_user     — usuário do banco de dados
#   db_password — senha do banco de dados
#
# Log completo disponível em: /var/log/user-data.log
# =============================================================================
set -euo pipefail
exec > >(tee /var/log/user-data.log | logger -t user-data) 2>&1

echo "=== [1/7] Atualizando pacotes do sistema ==="
dnf update -y

echo "=== [2/7] Instalando Docker Engine ==="
dnf install -y docker

echo "=== [3/7] Habilitando e iniciando o serviço Docker ==="
systemctl enable --now docker

echo "=== [4/7] Instalando Docker Compose v2 como plugin CLI ==="
COMPOSE_DIR="/usr/local/lib/docker/cli-plugins"
mkdir -p "$COMPOSE_DIR"
curl -fsSL \
  "https://github.com/docker/compose/releases/latest/download/docker-compose-linux-x86_64" \
  -o "$COMPOSE_DIR/docker-compose"
chmod +x "$COMPOSE_DIR/docker-compose"
docker compose version

echo "=== [5/7] Configurando usuário ec2-user ==="
usermod -aG docker ec2-user

echo "=== [6/7] Criando arquivos de configuração do Moodle em /opt/moodle/ ==="
mkdir -p /opt/moodle

# .env com as credenciais do RDS interpoladas pelo templatefile()
# TODO: Ajuste MOODLE_SITE_NAME e MOODLE_USERNAME conforme necessário.
cat > /opt/moodle/.env <<'ENVFILE'
MOODLE_DATABASE_TYPE=pgsql
MOODLE_DATABASE_HOST=${db_host}
MOODLE_DATABASE_PORT_NUMBER=${db_port}
MOODLE_DATABASE_NAME=${db_name}
MOODLE_DATABASE_USER=${db_user}
MOODLE_DATABASE_PASSWORD=${db_password}
MOODLE_USERNAME=admin
MOODLE_PASSWORD=Admin1234!
MOODLE_SITE_NAME=Moodle Challenge
ENVFILE

# docker-compose.yml com apenas o serviço moodle — o banco é o RDS externo.
# A imagem bitnami/moodle aceita as variáveis de ambiente acima diretamente.
cat > /opt/moodle/docker-compose.yml <<'COMPOSEFILE'
services:
  moodle:
    image: bitnami/moodle:4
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

echo "=== [7/7] Iniciando o Moodle com Docker Compose ==="
docker compose -f /opt/moodle/docker-compose.yml up -d

echo "=== Bootstrap concluído. Moodle iniciando em background. ==="
echo "    Aguarde 2-3 minutos e acesse: http://$(curl -sf http://169.254.169.254/latest/meta-data/public-hostname || echo '<PUBLIC_DNS>')"
