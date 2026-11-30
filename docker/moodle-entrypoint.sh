#!/bin/bash
# TODO: Ajuste MOODLE_SITE_URL se o DNS da EC2 mudar após terraform apply
set -e

CONFIG_FILE="/var/www/html/config.php"

# Gera o config.php se ainda não existir
if [ ! -f "$CONFIG_FILE" ]; then
    echo "[entrypoint] Gerando config.php a partir das variáveis de ambiente..."

    # Detecta o IP público da instância (funciona localmente e na EC2)
    SITE_URL="${MOODLE_SITE_URL:-http://localhost:8080}"

    cat > "$CONFIG_FILE" << EOF
<?php
unset(\$CFG);
global \$CFG;
\$CFG = new stdClass();

\$CFG->dbtype    = '${MOODLE_DATABASE_TYPE:-pgsql}';
\$CFG->dblibrary = 'native';
\$CFG->dbhost    = '${MOODLE_DATABASE_HOST:-db}';
\$CFG->dbname    = '${MOODLE_DATABASE_NAME:-moodle}';
\$CFG->dbuser    = '${MOODLE_DATABASE_USER:-moodle}';
\$CFG->dbpass    = '${MOODLE_DATABASE_PASSWORD:-changeme}';
\$CFG->prefix    = 'mdl_';
\$CFG->dboptions = array(
    'dbpersist' => 0,
    'dbport'    => ${MOODLE_DATABASE_PORT_NUMBER:-5432},
    'dbsocket'  => '',
    'dbcollation' => 'utf8mb4_unicode_ci',
);

\$CFG->wwwroot   = '${SITE_URL}';
\$CFG->dataroot  = '/var/moodledata';
\$CFG->admin     = 'admin';

\$CFG->directorypermissions = 0777;

require_once(__DIR__ . '/lib/setup.php');
EOF

    chown www-data:www-data "$CONFIG_FILE"
    echo "[entrypoint] config.php gerado com sucesso."
else
    echo "[entrypoint] config.php já existe, mantendo configuração atual."
fi

# Garante permissões corretas nos diretórios de dados
chown -R www-data:www-data /var/moodledata 2>/dev/null || true

# Executa o comando original do container (apache2-foreground)
exec docker-php-entrypoint "$@"
