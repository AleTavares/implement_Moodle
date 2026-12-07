#!/bin/bash
# =============================================================================
# user_data.sh — Bootstrap da EC2: Docker + Moodle 4.1 (imagem propria)
#
# Variaveis injetadas pelo Terraform templatefile():
#   db_host, db_port, db_name, db_user, db_password, moodle_admin_pass
#
# Log completo: /var/log/user-data.log
# TODO: Para depurar, acesse a EC2 via SSH: tail -f /var/log/user-data.log
# =============================================================================
set -euo pipefail
exec > >(tee /var/log/user-data.log | logger -t user-data) 2>&1

echo "=== [1/7] Atualizando pacotes ==="
dnf update -y

echo "=== [2/7] Instalando Docker Engine e git ==="
dnf install -y docker git

echo "=== [3/7] Habilitando Docker e instalando Compose v2 ==="
systemctl enable --now docker
usermod -aG docker ec2-user

COMPOSE_DIR="/usr/local/lib/docker/cli-plugins"
mkdir -p "$${COMPOSE_DIR}"
curl -fsSL \
  "https://github.com/docker/compose/releases/latest/download/docker-compose-linux-x86_64" \
  -o "$${COMPOSE_DIR}/docker-compose"
chmod +x "$${COMPOSE_DIR}/docker-compose"
docker compose version

echo "=== [4/7] Clonando repositorio e construindo imagem ==="
mkdir -p /opt/moodle
cd /opt/moodle
git clone https://github.com/biel334/implement_Moodle repo
cd repo/docker
docker build -t moodle-local:latest .

echo "=== [5/7] Obtendo DNS publico via IMDSv2 ==="
IMDS_TOKEN=$$(curl -sf -X PUT "http://169.254.169.254/latest/api/token" \
  -H "X-aws-ec2-metadata-token-ttl-seconds: 60" || echo "")
if [ -n "$${IMDS_TOKEN}" ]; then
  PUBLIC_DNS=$$(curl -sf \
    -H "X-aws-ec2-metadata-token: $${IMDS_TOKEN}" \
    "http://169.254.169.254/latest/meta-data/public-hostname" || echo "localhost")
else
  PUBLIC_DNS="localhost"
fi
WWWROOT="http://$${PUBLIC_DNS}"
echo "wwwroot: $${WWWROOT}"

echo "=== [6/7] Aguardando RDS (${db_host}:${db_port}) ==="
RDS_READY=0
for ATTEMPT in 1 2 3 4 5 6 7 8 9 10 11 12 13 14 15 16 17 18 19 20 21 22 23 24 25 26 27 28 29 30; do
  if bash -c "</dev/tcp/${db_host}/${db_port}" 2>/dev/null; then
    echo "RDS acessivel na tentativa $${ATTEMPT}."
    RDS_READY=1
    break
  fi
  echo "Tentativa $${ATTEMPT}/30 — aguardando RDS..."
  sleep 10
done
if [ "$${RDS_READY}" -eq 0 ]; then
  echo "AVISO: RDS nao respondeu em 300s. Continuando assim mesmo."
fi

echo "=== [7/7] Subindo conteiner e instalando Moodle via CLI ==="
docker volume create moodle_data || true
docker volume create moodle_www  || true

docker run -d \
  --name moodle \
  --restart unless-stopped \
  -p 80:80 \
  -v moodle_data:/var/www/html \
  -v moodle_www:/var/moodledata \
  moodle-local:latest

echo "Aguardando Apache iniciar..."
APACHE_READY=0
for ATTEMPT in 1 2 3 4 5 6 7 8 9 10 11 12 13 14 15 16 17 18 19 20 21 22 23 24; do
  if curl -sf --max-time 5 "http://localhost/" > /dev/null 2>&1; then
    echo "Apache OK."
    APACHE_READY=1
    break
  fi
  sleep 10
done

echo "Instalando Moodle via CLI (admin/cli/install.php)..."
docker exec moodle \
  su -s /bin/bash www-data -c "php -d max_execution_time=600 admin/cli/install.php \
    --non-interactive \
    --agree-license \
    --wwwroot='$${WWWROOT}' \
    --dataroot=/var/moodledata \
    --dbtype=pgsql \
    --dbhost='${db_host}' \
    --dbport='${db_port}' \
    --dbname='${db_name}' \
    --dbuser='${db_user}' \
    --dbpass='${db_password}' \
    --adminuser=admin \
    --adminpass='${moodle_admin_pass}' \
    --fullname='Moodle Challenge' \
    --shortname=moodle \
    --lang=pt_br"

echo "=== Bootstrap concluido. Moodle em $${WWWROOT} ==="
