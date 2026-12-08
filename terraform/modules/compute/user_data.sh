#!/bin/bash
# =============================================================================
# user_data.sh — boot da EC2: instala Docker, sobe e instala o Moodle no RDS
# =============================================================================
# Este arquivo é um TEMPLATE do Terraform (templatefile): "$${...}" com uma
# chave é preenchido pelo Terraform antes do envio; variáveis do próprio shell
# são escritas com "$$" para o Terraform não tentar interpretá-las.
# Roda uma única vez, como root, no primeiro boot da instância.
# Log completo: /var/log/user-data.log
# =============================================================================
# TODO: em produção, buscar as senhas no AWS Secrets Manager ou SSM Parameter
#       Store em vez de recebê-las no user_data (limitação do Learn Lab).
set -euo pipefail
exec > >(tee -a /var/log/user-data.log) 2>&1
echo "== user_data iniciado em $(date -u +%Y-%m-%dT%H:%M:%SZ)"

# -----------------------------------------------------------------------------
# 1. Docker Engine (pacote do Amazon Linux 2023)
# -----------------------------------------------------------------------------
dnf install -y docker
systemctl enable --now docker

# -----------------------------------------------------------------------------
# 2. Plugins do Docker CLI: Compose v2 e buildx (versões fixas, releases oficiais)
#    O "docker compose build" exige o buildx, que o dnf não instala.
# -----------------------------------------------------------------------------
# TODO: avaliar a migração para o Compose v5 (linha atual do projeto).
COMPOSE_VERSION="v2.40.3"
BUILDX_VERSION="v0.39.1"
PLUGIN_DIR="/usr/local/lib/docker/cli-plugins"
mkdir -p "$${PLUGIN_DIR}"
curl -fsSL -o "$${PLUGIN_DIR}/docker-compose" \
  "https://github.com/docker/compose/releases/download/$${COMPOSE_VERSION}/docker-compose-linux-x86_64"
curl -fsSL -o "$${PLUGIN_DIR}/docker-buildx" \
  "https://github.com/docker/buildx/releases/download/$${BUILDX_VERSION}/buildx-$${BUILDX_VERSION}.linux-amd64"
chmod +x "$${PLUGIN_DIR}/docker-compose" "$${PLUGIN_DIR}/docker-buildx"
docker compose version
docker buildx version

# -----------------------------------------------------------------------------
# 3. Arquivos do Moodle em /opt/moodle (o repositório é privado: nada é clonado)
#    Heredoc com delimitador entre aspas: o shell não expande "$" do conteúdo.
# -----------------------------------------------------------------------------
APP_DIR="/opt/moodle"
mkdir -p "$${APP_DIR}"

cat > "$${APP_DIR}/Dockerfile" <<'DOCKERFILE_EOF'
${dockerfile}
DOCKERFILE_EOF

cat > "$${APP_DIR}/docker-compose.yml" <<'COMPOSE_EOF'
${compose_prod}
COMPOSE_EOF

# Valores entre aspas simples: o Compose não interpreta "$" dentro deles.
cat > "$${APP_DIR}/.env" <<'ENV_EOF'
MOODLE_DB_HOST='${db_host}'
MOODLE_DB_PORT='${db_port}'
MOODLE_DB_NAME='${db_name}'
MOODLE_DB_USER='${db_username}'
MOODLE_DB_PASSWORD='${db_password}'
MOODLE_ADMIN_PASSWORD='${moodle_admin_password}'
ENV_EOF
chmod 600 "$${APP_DIR}/.env"

# -----------------------------------------------------------------------------
# 4. DNS público da instância via IMDSv2 (token obrigatório) → wwwroot do Moodle
# -----------------------------------------------------------------------------
IMDS="http://169.254.169.254/latest"
IMDS_TOKEN="$(curl -fsS -X PUT "$${IMDS}/api/token" \
  -H "X-aws-ec2-metadata-token-ttl-seconds: 300")"
PUBLIC_DNS="$(curl -fsS -H "X-aws-ec2-metadata-token: $${IMDS_TOKEN}" \
  "$${IMDS}/meta-data/public-hostname")"
echo "MOODLE_WWWROOT='http://$${PUBLIC_DNS}'" >> "$${APP_DIR}/.env"

# -----------------------------------------------------------------------------
# 5. Build da imagem e início do contêiner
# -----------------------------------------------------------------------------
cd "$${APP_DIR}"
docker compose up -d --build

# -----------------------------------------------------------------------------
# 6. Espera o RDS aceitar conexões na porta (até 60 x 10 s = 10 min)
# -----------------------------------------------------------------------------
DB_HOST='${db_host}'
DB_PORT='${db_port}'
for tentativa in $(seq 1 60); do
  if timeout 5 bash -c "</dev/tcp/$${DB_HOST}/$${DB_PORT}" 2>/dev/null; then
    echo "RDS acessível em $${DB_HOST}:$${DB_PORT}"
    break
  fi
  if [ "$${tentativa}" -eq 60 ]; then
    echo "ERRO: RDS inacessível em $${DB_HOST}:$${DB_PORT} após 10 min; Moodle não instalado."
    exit 1
  fi
  echo "Aguardando o RDS (tentativa $${tentativa}/60)..."
  sleep 10
done

# -----------------------------------------------------------------------------
# 7. Instalação do Moodle via CLI — só se ainda não houver config.php
#    As aspas simples fazem as variáveis serem lidas DENTRO do contêiner
#    (vindas do .env), então símbolos nas senhas não quebram o comando.
# -----------------------------------------------------------------------------
if docker compose exec -T moodle test -f /var/www/html/config.php; then
  echo "config.php já existe: instalação ignorada."
else
  docker compose exec -T -u www-data moodle sh -c 'cd /var/www/html && php admin/cli/install.php \
    --non-interactive --agree-license --lang=en \
    --wwwroot="$${MOODLE_WWWROOT}" --dataroot=/var/moodledata \
    --dbtype=pgsql --dbhost="$${MOODLE_DB_HOST}" --dbport="$${MOODLE_DB_PORT}" \
    --dbname="$${MOODLE_DB_NAME}" --dbuser="$${MOODLE_DB_USER}" --dbpass="$${MOODLE_DB_PASSWORD}" \
    --fullname="Moodle Challenge" --shortname="moodle" \
    --adminuser=admin --adminpass="$${MOODLE_ADMIN_PASSWORD}" --adminemail=admin@example.com'
fi

echo "== Moodle disponível em http://$${PUBLIC_DNS} ($(date -u +%Y-%m-%dT%H:%M:%SZ))"
