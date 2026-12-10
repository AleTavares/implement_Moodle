#!/bin/bash
exec > /var/log/user-data.log 2>&1
set -euxo pipefail

# Install Docker Engine
dnf install -y docker

# Start Docker and enable on reboot
systemctl enable --now docker

# Install Docker Compose v2 plugin
mkdir -p /usr/local/lib/docker/cli-plugins
curl -SL https://github.com/docker/compose/releases/download/v2.24.5/docker-compose-linux-x86_64 -o /usr/local/lib/docker/cli-plugins/docker-compose
chmod +x /usr/local/lib/docker/cli-plugins/docker-compose

# Expand root filesystem if EBS was resized
growpart /dev/nvme0n1 1 || true
xfs_growfs / || true

# Create build dir and write Dockerfile
mkdir -p /opt/moodle/build
cat > /opt/moodle/build/Dockerfile << 'DOCKERFILE_EOF'
FROM php:8.1-apache
RUN apt-get update && apt-get install -y --no-install-recommends pkg-config libonig-dev libzip-dev libicu-dev libpq-dev libpng-dev libjpeg-dev libsodium-dev libxml2-dev libcurl4-openssl-dev curl unzip git && rm -rf /var/lib/apt/lists/*
RUN docker-php-ext-configure gd --with-jpeg
RUN docker-php-ext-install mbstring curl zip simplexml intl pdo_pgsql gd opcache sodium
RUN printf 'max_input_vars=5000\npost_max_size=128M\nupload_max_filesize=128M\nmemory_limit=256M\nmax_execution_time=300\n' > /usr/local/etc/php/conf.d/moodle.ini
ENV MOODLE_VERSION=4.1
RUN curl -fsSL 'https://download.moodle.org/download.php/direct/stable401/moodle-latest-401.tgz' -o /tmp/moodle.tgz && tar -xzf /tmp/moodle.tgz -C /tmp && cp -r /tmp/moodle/. /var/www/html/ && rm -rf /tmp/moodle.tgz /tmp/moodle && chown -R www-data:www-data /var/www/html
RUN mkdir -p /var/moodledata && chown -R www-data:www-data /var/moodledata && chmod 0770 /var/moodledata && ln -s /var/moodledata /var/www/moodledata
RUN a2enmod rewrite
EXPOSE 80
DOCKERFILE_EOF

# Build Moodle image
docker build -t moodle-local:latest /opt/moodle/build/

# Write Docker Compose file
cat > /opt/moodle/docker-compose.yml << COMPOSE_EOF
services:
  moodle:
    image: moodle-local:latest
    ports:
      - "80:80"
    environment:
      MOODLE_DATABASE_TYPE: pgsql
      MOODLE_DATABASE_HOST: ${db_host}
      MOODLE_DATABASE_PORT_NUMBER: "${db_port}"
      MOODLE_DATABASE_NAME: ${db_name}
      MOODLE_DATABASE_USER: ${db_user}
      MOODLE_DATABASE_PASSWORD: ${db_password}
    restart: unless-stopped
COMPOSE_EOF

# Start Moodle
docker compose -f /opt/moodle/docker-compose.yml up -d

# TODO: adicione configurações opcionais aqui
