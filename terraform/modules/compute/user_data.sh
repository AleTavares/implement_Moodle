#!/bin/bash
set -Eeuo pipefail
exec > >(tee -a /var/log/moodle-bootstrap.log | logger -t moodle-bootstrap -s 2>/dev/console) 2>&1

dnf update -y
dnf install -y docker
systemctl enable --now docker
usermod -aG docker ec2-user

# Docker Engine on AL2023 does not bundle Compose; install the pinned plugin.
install -d -m 0755 /usr/local/lib/docker/cli-plugins
curl -fsSL \
  https://github.com/docker/compose/releases/download/v5.7.2/docker-compose-linux-x86_64 \
  -o /usr/local/lib/docker/cli-plugins/docker-compose
chmod 0755 /usr/local/lib/docker/cli-plugins/docker-compose

install -d -o ec2-user -g ec2-user -m 0750 /home/ec2-user/moodle
cat > /home/ec2-user/moodle/.env <<'ENVFILE'
MOODLE_DATABASE_TYPE=pgsql
MOODLE_DATABASE_HOST=${db_endpoint}
MOODLE_DATABASE_PORT_NUMBER=5432
MOODLE_DATABASE_NAME=${db_name}
MOODLE_DATABASE_USER=${db_username}
MOODLE_DATABASE_PASSWORD=${db_password}
MOODLE_USERNAME=admin
MOODLE_PASSWORD=${admin_password}
MOODLE_SITE_NAME=Moodle Challenge
ENVFILE
IMDS_TOKEN=$(curl -fsS -X PUT -H 'X-aws-ec2-metadata-token-ttl-seconds: 21600' http://169.254.169.254/latest/api/token)
PUBLIC_HOST=$(curl -fsS -H "X-aws-ec2-metadata-token: $IMDS_TOKEN" http://169.254.169.254/latest/meta-data/public-hostname)
printf 'MOODLE_HOST=http://%s\n' "$PUBLIC_HOST" >> /home/ec2-user/moodle/.env
chown ec2-user:ec2-user /home/ec2-user/moodle/.env
chmod 0600 /home/ec2-user/moodle/.env

cat > /home/ec2-user/moodle/compose.yaml <<'COMPOSE'
services:
  moodle:
    image: bitnamilegacy/moodle:5.0.2
    restart: unless-stopped
    ports:
      - "80:8080"
    env_file:
      - .env
    environment:
      PGSSLMODE: require
      PGSSLCERT: /nonexistent/moodle-client.crt
      PGSSLKEY: /nonexistent/moodle-client.key
COMPOSE
chown ec2-user:ec2-user /home/ec2-user/moodle/compose.yaml

cd /home/ec2-user/moodle
runuser -u ec2-user -- docker compose up -d

echo "Moodle containers started; bootstrap log: /var/log/moodle-bootstrap.log"
