#!/bin/bash
# =============================================================================
# user_data.sh — Bootstrap da EC2 para o Moodle Docker AWS Challenge
#
# Executado pelo cloud-init NO PRIMEIRO BOOT apenas.
# No reboot: Docker sobe pelo systemd, contêineres sobem pela política restart.
#
# Variáveis injetadas pelo templatefile() do Terraform (dados NÃO secretos):
#   rds_host, rds_port, db_name, db_username
#   ssm_db_password_name, ssm_moodle_admin_password_name
#   moodle_admin_user, moodle_site_name
#
# Senhas buscadas do SSM em runtime pelo LabRole — nunca entram no script.
#
# TODO: Após validação no Lab, registre o resultado no diário da spec.
# =============================================================================
set -euo pipefail
exec > >(tee /var/log/user-data.log | logger -t user-data) 2>&1

echo "[bootstrap] Iniciando bootstrap do Moodle — $(date)"

# =============================================================================
# 1. Atualizar o sistema e instalar dependências
# =============================================================================
dnf update -y
dnf install -y docker git

# =============================================================================
# 2. Habilitar e iniciar o Docker
# =============================================================================
systemctl enable --now docker
usermod -aG docker ec2-user

# =============================================================================
# 3. Instalar Docker Compose v2 como plugin
# =============================================================================
COMPOSE_DIR="/usr/local/lib/docker/cli-plugins"
mkdir -p "$COMPOSE_DIR"
# Versão fixa para reprodutibilidade — verifique releases em github.com/docker/compose
COMPOSE_VERSION="v2.27.1"
curl -fsSL \
  "https://github.com/docker/compose/releases/download/$${COMPOSE_VERSION}/docker-compose-linux-x86_64" \
  -o "$COMPOSE_DIR/docker-compose"
chmod +x "$COMPOSE_DIR/docker-compose"
docker compose version

# =============================================================================
# 4. Buscar o DNS público da EC2 via IMDSv2 (para o wwwroot do Moodle)
# IMDSv2 obrigatório: primeiro obtém token, depois usa o token na requisição.
# =============================================================================
echo "[bootstrap] Obtendo DNS público via IMDSv2..."
IMDS_TOKEN=$(curl -fsSL -X PUT \
  "http://169.254.169.254/latest/api/token" \
  -H "X-aws-ec2-metadata-token-ttl-seconds: 60")
EC2_PUBLIC_DNS=$(curl -fsSL \
  "http://169.254.169.254/latest/meta-data/public-hostname" \
  -H "X-aws-ec2-metadata-token: $IMDS_TOKEN")
MOODLE_WWWROOT="http://$${EC2_PUBLIC_DNS}"
echo "[bootstrap] wwwroot: $MOODLE_WWWROOT"

# =============================================================================
# 5. Buscar senhas do SSM SecureString via LabRole
# As senhas nunca aparecem no script em texto — só em variáveis de memória.
# =============================================================================
echo "[bootstrap] Buscando credenciais do SSM..."
DB_PASSWORD=$(aws ssm get-parameter \
  --name "${ssm_db_password_name}" \
  --with-decryption \
  --region us-east-1 \
  --query "Parameter.Value" \
  --output text)

MOODLE_ADMIN_PASSWORD=$(aws ssm get-parameter \
  --name "${ssm_moodle_admin_password_name}" \
  --with-decryption \
  --region us-east-1 \
  --query "Parameter.Value" \
  --output text)
echo "[bootstrap] Credenciais obtidas do SSM."

# =============================================================================
# 6. Preparar diretório de trabalho e arquivos de configuração
# =============================================================================
MOODLE_DIR="/opt/moodle"
mkdir -p "$MOODLE_DIR"

# .env com permissões restritas — apenas root/ec2-user podem ler
cat > "$MOODLE_DIR/.env" <<EOF
POSTGRES_DB=${db_name}
POSTGRES_USER=${db_username}
POSTGRES_PASSWORD=$${DB_PASSWORD}
MOODLE_DATABASE_HOST=${rds_host}
MOODLE_DATABASE_PORT_NUMBER=${rds_port}
MOODLE_DATABASE_NAME=${db_name}
MOODLE_DATABASE_USER=${db_username}
MOODLE_DATABASE_PASSWORD=$${DB_PASSWORD}
MOODLE_USERNAME=${moodle_admin_user}
MOODLE_PASSWORD=$${MOODLE_ADMIN_PASSWORD}
MOODLE_SITE_NAME=${moodle_site_name}
MOODLE_WWWROOT=$${MOODLE_WWWROOT}
EOF
chmod 600 "$MOODLE_DIR/.env"
chown root:docker "$MOODLE_DIR/.env"

# =============================================================================
# 7. Criar docker-compose.yml para a EC2
# Sobe apenas o serviço Moodle — banco é o RDS.
# A imagem é buildada localmente a partir do Dockerfile do repo.
# =============================================================================
cat > "$MOODLE_DIR/docker-compose.yml" <<'COMPOSEOF'
# Docker Compose para EC2 — apenas Moodle (banco = RDS externo)
# TODO: Este arquivo é gerado pelo user_data.sh no primeiro boot.
services:
  moodle:
    build:
      context: /opt/moodle/app
      dockerfile: Dockerfile
    restart: unless-stopped
    ports:
      - "80:80"
    env_file:
      - /opt/moodle/.env
    environment:
      - MOODLE_DATABASE_TYPE=pgsql
    volumes:
      - moodle_data:/var/www/html
      - moodle_www:/var/moodledata

volumes:
  moodle_data:
  moodle_www:
COMPOSEOF

# =============================================================================
# 8. Copiar arquivos Docker do repositório para o contexto de build
# Usa os arquivos versionados no diretório docker/ do repositório público.
# =============================================================================
echo "[bootstrap] Preparando contexto de build Docker..."
mkdir -p "$MOODLE_DIR/app"

# Faz clone anônimo do branch main para obter o Dockerfile e o entrypoint.
REPO_DIR="/opt/moodle-repo"
if [ ! -d "$REPO_DIR/.git" ]; then
  echo "[bootstrap] Clonando repositório..."
  git clone --depth=1 --branch main \
    "https://github.com/NxcolasDev/implement_Moodle.git" "$REPO_DIR"
fi

# Copia Dockerfile e entrypoint para o contexto de build
if [ -f "$REPO_DIR/docker/Dockerfile" ] && [ -f "$REPO_DIR/docker/entrypoint.sh" ]; then
  cp "$REPO_DIR/docker/Dockerfile" "$MOODLE_DIR/app/"
  cp "$REPO_DIR/docker/entrypoint.sh" "$MOODLE_DIR/app/"
  # NÃO copia .env — credenciais ficam em /opt/moodle/.env
  echo "[bootstrap] Arquivos Docker copiados do repositório."
else
  echo "[bootstrap] Dockerfile ou entrypoint.sh ausente no branch main do GitHub."
  exit 1
fi

# =============================================================================
# 9. Build inicial e subida dos contêineres
# =============================================================================
echo "[bootstrap] Iniciando build e subida do Moodle..."
cd "$MOODLE_DIR"
docker compose up -d --build

echo "[bootstrap] Bootstrap concluído — $(date)"
echo "[bootstrap] Moodle disponível em: $MOODLE_WWWROOT"
echo "[bootstrap] NOTA: A instalação do Moodle pode levar 3-5 minutos após o boot."
echo "[bootstrap] Acompanhe: docker compose logs -f moodle"
