#!/bin/bash
# TODO: Revise as configuracoes deste arquivo antes do deploy.
set -euo pipefail

: "${MOODLE_DATABASE_HOST:=db}"
: "${MOODLE_DATABASE_PORT_NUMBER:=5432}"
: "${MOODLE_DATABASE_NAME:=moodle}"
: "${MOODLE_DATABASE_USER:=moodle}"
: "${MOODLE_DATABASE_PASSWORD:=changeme_strong_password}"
: "${MOODLE_USERNAME:=admin}"
: "${MOODLE_PASSWORD:=Admin1234!}"
: "${MOODLE_SITE_NAME:=Moodle Challenge}"
: "${MOODLE_WWWROOT:=http://localhost:8080}"

echo "Aguardando o PostgreSQL..."

for attempt in $(seq 1 60); do
    if php -r '$s=@fsockopen(getenv("MOODLE_DATABASE_HOST"), (int)getenv("MOODLE_DATABASE_PORT_NUMBER"), $e, $m, 2); exit($s ? 0 : 1);'; then
        break
    fi

    if [ "$attempt" -eq 60 ]; then
        echo "ERRO: PostgreSQL indisponível após 5 minutos."
        exit 1
    fi

    sleep 5
done

if [ ! -f /var/www/html/config.php ]; then
    echo "Primeira inicialização: instalando Moodle..."

    cd /var/www/html

    php admin/cli/install.php \
        --lang=pt_br \
        --wwwroot="$MOODLE_WWWROOT" \
        --dataroot=/var/moodledata \
        --dbtype=pgsql \
        --dbhost="$MOODLE_DATABASE_HOST" \
        --dbport="$MOODLE_DATABASE_PORT_NUMBER" \
        --dbname="$MOODLE_DATABASE_NAME" \
        --dbuser="$MOODLE_DATABASE_USER" \
        --dbpass="$MOODLE_DATABASE_PASSWORD" \
        --prefix=mdl_ \
        --fullname="$MOODLE_SITE_NAME" \
        --shortname="Moodle" \
        --adminuser="$MOODLE_USERNAME" \
        --adminpass="$MOODLE_PASSWORD" \
        --adminemail=admin@example.com \
        --non-interactive \
        --agree-license

    chown www-data:www-data /var/www/html/config.php
fi

echo "Iniciando Apache..."
exec apache2-foreground

