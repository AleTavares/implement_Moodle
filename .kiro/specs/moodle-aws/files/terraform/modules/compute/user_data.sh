#!/bin/bash
# Boot da EC2: instala Docker + Compose v2, sobe o Moodle e o instala apontando para o RDS.
# Renderizado por templatefile(): variáveis do bash sem chaves ($VAR) ou escapadas ($${VAR}).
set -euxo pipefail
exec > >(tee /var/log/user-data.log) 2>&1

# Docker (pacote do AL2023, versão >= 24)
dnf install -y docker
systemctl enable --now docker
usermod -aG docker ec2-user

# Docker Compose v2 como plugin do CLI
mkdir -p /usr/local/lib/docker/cli-plugins
curl -fsSL https://github.com/docker/compose/releases/download/v2.29.7/docker-compose-linux-x86_64 -o /usr/local/lib/docker/cli-plugins/docker-compose
chmod +x /usr/local/lib/docker/cli-plugins/docker-compose

# Imagem do Moodle a partir do Dockerfile do repositório
mkdir -p /opt/moodle && cd /opt/moodle
echo "${dockerfile_b64}" | base64 -d > Dockerfile
DOCKER_BUILDKIT=0 docker build -t moodle-app:local .

# Compose da EC2: só o Moodle (o banco é o RDS)
cat > docker-compose.yml <<'YAML'
services:
  moodle:
    image: moodle-app:local
    restart: unless-stopped
    ports:
      - "80:80"
    volumes:
      - moodle_www:/var/www/html
      - moodle_data:/var/moodledata
volumes:
  moodle_www:
  moodle_data:
YAML
docker compose up -d

# DNS público via IMDSv2
TOKEN=$(curl -sX PUT http://169.254.169.254/latest/api/token -H "X-aws-ec2-metadata-token-ttl-seconds: 300")
DNS=$(curl -sH "X-aws-ec2-metadata-token: $TOKEN" http://169.254.169.254/latest/meta-data/public-hostname)

# Aguarda o RDS aceitar conexões
until timeout 3 bash -c "</dev/tcp/${db_host}/5432"; do sleep 10; done

# Instalação idempotente do Moodle via CLI
if ! docker compose exec -T moodle test -f /var/www/html/config.php; then
  docker compose exec -T -u www-data moodle php admin/cli/install.php --non-interactive --agree-license --lang=en --wwwroot="http://$DNS" --dataroot=/var/moodledata --dbtype=pgsql --dbhost='${db_host}' --dbname='${db_name}' --dbuser='${db_user}' --dbpass='${db_pass}' --dbport=5432 --fullname="Moodle Challenge" --shortname=moodle --adminuser=admin --adminpass='${admin_pass}' --adminemail=admin@example.com
fi

# wwwroot dinâmico: o DNS público muda quando o Learner Lab para/reinicia a EC2
docker compose exec -T -u www-data moodle sed -i "s|^\$CFG->wwwroot.*|\$CFG->wwwroot = 'http://' . (\$_SERVER['HTTP_HOST'] ?? '$DNS');|" /var/www/html/config.php
