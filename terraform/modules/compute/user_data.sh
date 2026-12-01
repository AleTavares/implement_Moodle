# TODO: Revise as configuracoes deste arquivo antes de executar o deploy.
#!/bin/bash
set -euo pipefail

dnf update -y
dnf install -y docker git curl

systemctl enable --now docker

mkdir -p /usr/local/lib/docker/cli-plugins

curl -fsSL \
  https://github.com/docker/compose/releases/download/v2.29.7/docker-compose-linux-x86_64 \
  -o /usr/local/lib/docker/cli-plugins/docker-compose

chmod +x /usr/local/lib/docker/cli-plugins/docker-compose

docker --version
docker compose version

# Descobre o DNS publico da propria instancia EC2 usando IMDSv2
TOKEN=$(curl -fsS -X PUT \
  -H "X-aws-ec2-metadata-token-ttl-seconds: 21600" \
  http://169.254.169.254/latest/api/token)

PUBLIC_DNS=$(curl -fsS \
  -H "X-aws-ec2-metadata-token: $TOKEN" \
  http://169.254.169.254/latest/meta-data/public-hostname)

if [ -z "$PUBLIC_DNS" ]; then
  echo "ERRO: nao foi possivel obter o DNS publico da EC2."
  exit 1
fi

git clone --depth 1 "${github_repo_url}" /opt/implement_Moodle

cd /opt/implement_Moodle/docker

cat > .env <<EOF
MOODLE_DATABASE_HOST=${db_host}
MOODLE_DATABASE_PORT_NUMBER=${db_port}
MOODLE_DATABASE_NAME=${db_name}
MOODLE_DATABASE_USER=${db_username}
MOODLE_DATABASE_PASSWORD=${db_password}
MOODLE_USERNAME=admin
MOODLE_PASSWORD=${moodle_admin_password}
MOODLE_SITE_NAME=Moodle Challenge
MOODLE_WWWROOT=http://$PUBLIC_DNS
EOF

chmod 600 .env

docker compose -f docker-compose.aws.yml up -d --build


