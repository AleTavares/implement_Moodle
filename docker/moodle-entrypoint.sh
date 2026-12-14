#!/bin/sh
# moodle-entrypoint.sh — inicializacao do contêiner Moodle
# Gera config.php a partir das variaveis de ambiente, espera o PostgreSQL,
# instala o banco quando vazio e sobe o Apache.
# wwwroot: usa MOODLE_WWWROOT se definida; senao deriva do Host HTTP
# (funciona em localhost:8080 e no DNS publico da EC2 sem redirect loop).
set -eu

write_config() {
    umask 027
    cat > /var/www/html/config.php.new <<'PHP'
<?php
// Configuracao gerada pelo moodle-entrypoint.sh — nao editar manualmente.
unset($CFG);
global $CFG;
$CFG = new stdClass();
$CFG->dbtype = 'pgsql';
$CFG->dblibrary = 'native';
$CFG->dbhost = getenv('MOODLE_DATABASE_HOST');
$CFG->dbname = getenv('MOODLE_DATABASE_NAME');
$CFG->dbuser = getenv('MOODLE_DATABASE_USER');
$CFG->dbpass = getenv('MOODLE_DATABASE_PASSWORD');
$CFG->prefix = 'mdl_';
$CFG->dboptions = [
    'dbpersist' => false,
    'dbport' => getenv('MOODLE_DATABASE_PORT_NUMBER'),
    'dbsocket' => false,
];
// wwwroot: prioridade para MOODLE_WWWROOT; fallback dinamico pelo Host HTTP
// (evita o loop de redirecionamento quando a variavel nao esta definida).
$moodlewwwroot = getenv('MOODLE_WWWROOT');
if ($moodlewwwroot === false || $moodlewwwroot === '') {
    $scheme = (isset($_SERVER['HTTPS']) && $_SERVER['HTTPS'] !== 'off') ? 'https' : 'http';
    $host = isset($_SERVER['HTTP_HOST']) ? $_SERVER['HTTP_HOST'] : 'localhost';
    $moodlewwwroot = $scheme . '://' . $host;
}
$CFG->wwwroot = $moodlewwwroot;
$CFG->dataroot = '/var/moodledata';
$CFG->admin = 'admin';
$CFG->directorypermissions = 02770;
require_once(__DIR__ . '/lib/setup.php');
PHP
    chown root:www-data /var/www/html/config.php.new
    chmod 0640 /var/www/html/config.php.new
    mv /var/www/html/config.php.new /var/www/html/config.php
}

if [ "$1" = "apache2-foreground" ]; then
    cd /var/www/html

    # (Re)gera o config.php gerenciado pelo entrypoint. Arquivos de
    # instalacao manual (sem o marcador) sao preservados.
    if [ ! -f config.php ] || grep -Fq 'gerada pelo' config.php; then
        write_config
    fi

    if grep -Fq 'gerada pelo' config.php; then
        # Aguarda o banco aceitar conexoes
        attempt=0
        until db_status=$(php -r '
            try {
                $db = new PDO(
                    "pgsql:host=".getenv("MOODLE_DATABASE_HOST").
                    ";port=".getenv("MOODLE_DATABASE_PORT_NUMBER").
                    ";dbname=".getenv("MOODLE_DATABASE_NAME").";connect_timeout=3",
                    getenv("MOODLE_DATABASE_USER"),
                    getenv("MOODLE_DATABASE_PASSWORD")
                );
                echo $db->query("SELECT COUNT(*) FROM information_schema.tables WHERE table_schema = current_schema()")->fetchColumn();
            } catch (PDOException $e) {
                exit(1);
            }
        '); do
            attempt=$((attempt + 1))
            if [ "$attempt" -ge 60 ]; then
                echo "O banco de dados nao ficou disponivel para o Moodle." >&2
                exit 1
            fi
            sleep 5
        done
        # Instala o schema do Moodle quando o banco esta vazio
        if [ "$db_status" = "0" ]; then
            runuser -u www-data -- php admin/cli/install_database.php \
                --agree-license --lang=en \
                --fullname="$MOODLE_SITE_NAME" --shortname=Moodle \
                --adminuser="$MOODLE_USERNAME" --adminpass="$MOODLE_PASSWORD" \
                --adminemail=admin@example.org
        fi
    fi
fi

exec docker-php-entrypoint "$@"
