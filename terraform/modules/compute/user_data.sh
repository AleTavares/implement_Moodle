#!/bin/bash
# user_data.sh — bootstrap do Moodle na EC2 (renderizado pelo templatefile do Terraform)
# Instala Docker 24+ e Compose v2, clona o repositório, gera o .env apontando
# para o RDS e sobe apenas o serviço moodle (o banco é o RDS, não o contêiner db).
# TODO: Trocar o build local por uma imagem publicada (ECR/GHCR) para acelerar o boot
set -euxo pipefail
exec > >(tee /var/log/user-data.log) 2>&1

dnf install -y docker git
systemctl enable --now docker

# Docker Compose v2 como plugin do CLI
mkdir -p /usr/local/lib/docker/cli-plugins
curl -fsSL "https://github.com/docker/compose/releases/latest/download/docker-compose-linux-x86_64" \
  -o /usr/local/lib/docker/cli-plugins/docker-compose
chmod +x /usr/local/lib/docker/cli-plugins/docker-compose
docker compose version

# Buildx: o Docker do AL2023 não traz o plugin e o "compose build" exige buildx >= 0.17
BUILDX_VERSION=$(curl -fsSL https://api.github.com/repos/docker/buildx/releases/latest | grep -m1 '"tag_name"' | cut -d'"' -f4)
curl -fsSL "https://github.com/docker/buildx/releases/download/$${BUILDX_VERSION}/buildx-$${BUILDX_VERSION}.linux-amd64" \
  -o /usr/local/lib/docker/cli-plugins/docker-buildx
chmod +x /usr/local/lib/docker/cli-plugins/docker-buildx
docker buildx version

git clone --depth 1 "${repo_url}" /opt/moodle
cd /opt/moodle/docker

umask 077
cat > .env <<ENV
POSTGRES_DB=${db_name}
POSTGRES_USER=${db_username}
POSTGRES_PASSWORD=${db_password}
MOODLE_DATABASE_HOST=${db_host}
MOODLE_DATABASE_PORT_NUMBER=${db_port}
MOODLE_DATABASE_NAME=${db_name}
MOODLE_DATABASE_USER=${db_username}
MOODLE_DATABASE_PASSWORD=${db_password}
MOODLE_USERNAME=admin
MOODLE_PASSWORD=${admin_password}
MOODLE_SITE_NAME=Moodle Challenge
ENV

# Na EC2 o Moodle responde na porta 80 (liberada no SG)
cat > docker-compose.override.yml <<'YML'
services:
  moodle:
    ports:
      - "80:80"
YML

# --no-deps: não sobe o contêiner db local, o banco é o RDS
docker compose up -d --build --no-deps moodle
