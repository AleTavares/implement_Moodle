#!/bin/bash
set -euo pipefail

# TODO: Ajuste as tentativas de espera pelo RDS e pelo health check do Moodle
# conforme o tempo de provisionamento do seu ambiente AWS.

# Redirecionar stdout e stderr para o log do user-data
exec > >(tee /var/log/user-data.log | logger -t user-data) 2>&1

echo "=== Iniciando provisionamento da instancia EC2 ==="
date

# ---------------------------------------------------------------------------
# 1. Atualizar pacotes
# ---------------------------------------------------------------------------
echo "--- Atualizando pacotes do sistema ---"
dnf update -y

# ---------------------------------------------------------------------------
# 2. Instalar Docker CE via repositorio oficial
# ---------------------------------------------------------------------------
echo "--- Instalando Docker CE ---"
dnf install -y dnf-plugins-core
dnf config-manager --add-repo https://download.docker.com/linux/rhel/docker-ce.repo
dnf install -y docker-ce docker-ce-cli containerd.io docker-buildx-plugin docker-compose-plugin

echo "--- Verificando versao do Docker ---"
docker --version

echo "--- Verificando Docker Compose v2 ---"
docker compose version

# ---------------------------------------------------------------------------
# 3. Iniciar e habilitar Docker
# ---------------------------------------------------------------------------
systemctl enable docker
systemctl start docker

# ---------------------------------------------------------------------------
# 4. Instalar git e netcat
# ---------------------------------------------------------------------------
echo "--- Instalando git e netcat ---"
dnf install -y git nc || dnf install -y git nmap-ncat

# ---------------------------------------------------------------------------
# 5. Clonar ou atualizar repositorio
# ---------------------------------------------------------------------------
echo "--- Clonando repositorio: ${repository_url} (ref: ${repository_ref}) ---"
if [ -d /opt/moodle/.git ]; then
  cd /opt/moodle
  git fetch origin
  git checkout ${repository_ref}
  git pull origin ${repository_ref}
else
  git clone --branch ${repository_ref} ${repository_url} /opt/moodle
fi

cd /opt/moodle

# ---------------------------------------------------------------------------
# 6. Obter DNS publico da instancia via metadata service (IMDSv2)
# ---------------------------------------------------------------------------
IMDS_TOKEN=$(curl -X PUT "http://169.254.169.254/latest/api/token" \
  -H "X-aws-ec2-metadata-token-ttl-seconds: 21600")

EC2_DNS=$(curl -s -H "X-aws-ec2-metadata-token: $${IMDS_TOKEN}" \
  http://169.254.169.254/latest/meta-data/public-hostname)

# ---------------------------------------------------------------------------
# 7. Criar arquivo de ambiente AWS (antes do build: o Compose precisa das
#    variaveis para interpolar o docker-compose.aws.yml em qualquer
#    subcomando, inclusive build). O arquivo contem credenciais — criado
#    com umask restritivo e permissoes 600.
# ---------------------------------------------------------------------------
echo "--- Criando /opt/moodle/.env.aws ---"
umask 077
cat > /opt/moodle/.env.aws << ENVEOF
MOODLE_DATABASE_TYPE=pgsql
MOODLE_DATABASE_HOST=${db_host}
MOODLE_DATABASE_PORT_NUMBER=${db_port}
MOODLE_DATABASE_NAME=${db_name}
MOODLE_DATABASE_USER=${db_username}
MOODLE_DATABASE_PASSWORD=${db_password}
MOODLE_USERNAME=${moodle_username}
MOODLE_PASSWORD=${moodle_password}
MOODLE_SITE_NAME=${moodle_site_name}
MOODLE_URL=http://$${EC2_DNS}
MOODLE_DATA_DIR=/var/moodledata
ENVEOF
chmod 600 /opt/moodle/.env.aws

# ---------------------------------------------------------------------------
# 8. Aguardar disponibilidade TCP do RDS
# ---------------------------------------------------------------------------
echo "--- Aguardando RDS em ${db_host}:${db_port} ---"
MAX_ATTEMPTS=30
ATTEMPT=0
until nc -z ${db_host} ${db_port}; do
  ATTEMPT=$(( ATTEMPT + 1 ))
  if [ $${ATTEMPT} -ge $${MAX_ATTEMPTS} ]; then
    echo "ERRO: RDS nao ficou disponivel apos $${MAX_ATTEMPTS} tentativas."
    exit 1
  fi
  echo "Tentativa $${ATTEMPT}/$${MAX_ATTEMPTS} — aguardando 10s..."
  sleep 10
done
echo "RDS disponivel!"

# ---------------------------------------------------------------------------
# 9. Construir imagem Docker (com o env-file: a interpolacao do Compose
#    exige as variaveis ja no build)
# ---------------------------------------------------------------------------
echo "--- Construindo imagem Docker ---"
docker compose --env-file /opt/moodle/.env.aws -f docker/docker-compose.aws.yml build

# ---------------------------------------------------------------------------
# 10. Iniciar Moodle
# ---------------------------------------------------------------------------
echo "--- Iniciando Moodle ---"
docker compose --env-file /opt/moodle/.env.aws -f docker/docker-compose.aws.yml up -d

# ---------------------------------------------------------------------------
# 11. Verificar health do Moodle via HTTP
#     Esgotadas as tentativas sem resposta, encerra com erro para que o
#     provisionamento nao seja reportado como concluido.
# ---------------------------------------------------------------------------
echo "--- Aguardando Moodle responder em http://localhost/ ---"
MAX_HEALTH=60
HEALTH_ATTEMPT=0
until curl -sf http://localhost/ -o /dev/null; do
  HEALTH_ATTEMPT=$(( HEALTH_ATTEMPT + 1 ))
  if [ $${HEALTH_ATTEMPT} -ge $${MAX_HEALTH} ]; then
    echo "ERRO: Moodle nao respondeu HTTP 200 apos $${MAX_HEALTH} tentativas. Verifique /var/log/user-data.log, docker compose logs moodle e o estado do RDS."
    exit 1
  fi
  echo "Health check $${HEALTH_ATTEMPT}/$${MAX_HEALTH} — aguardando 10s..."
  sleep 10
done

echo "=== Provisionamento concluido ==="
date
