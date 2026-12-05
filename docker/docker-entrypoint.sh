#!/bin/bash
set -Eeuo pipefail

MOODLE_ROOT=/var/www/html

if [[ ! -f "$MOODLE_ROOT/config.php" ]]; then
    echo "Aguardando PostgreSQL ficar disponível..."
    until php -r '
        $conn = @pg_connect(sprintf(
            "host=%s port=%s dbname=%s user=%s password=%s",
            getenv("MOODLE_DATABASE_HOST"),
            getenv("MOODLE_DATABASE_PORT_NUMBER"),
            getenv("MOODLE_DATABASE_NAME"),
            getenv("MOODLE_DATABASE_USER"),
            getenv("MOODLE_DATABASE_PASSWORD")
        ));
        exit($conn ? 0 : 1);
    '; do
        sleep 2
    done

    echo "Instalando Moodle no PostgreSQL..."
    runuser -u www-data -- php "$MOODLE_ROOT/admin/cli/install.php" \
        --lang=en \
        --non-interactive \
        --agree-license \
        --wwwroot="${MOODLE_WWWROOT:-http://localhost:8080}" \
        --dataroot=/var/moodledata \
        --dbtype=pgsql \
        --dbhost="$MOODLE_DATABASE_HOST" \
        --dbport="$MOODLE_DATABASE_PORT_NUMBER" \
        --dbname="$MOODLE_DATABASE_NAME" \
        --dbuser="$MOODLE_DATABASE_USER" \
        --dbpass="$MOODLE_DATABASE_PASSWORD" \
        --prefix=mdl_ \
        --fullname="$MOODLE_SITE_NAME" \
        --shortname=MoodleChallenge \
        --adminuser="$MOODLE_USERNAME" \
        --adminpass="$MOODLE_PASSWORD" \
        --adminemail="${MOODLE_EMAIL:-admin@example.com}"
fi

exec docker-php-entrypoint "$@"
