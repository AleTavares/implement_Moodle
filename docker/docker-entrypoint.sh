#!/bin/bash
set -euo pipefail

# Entry point do Moodle:
# - Instala o Moodle na primeira inicializacao.
# - Sincroniza wwwroot nas inicializacoes seguintes.
# TODO: Ajuste as variaveis de ambiente conforme necessario no docker/.env

CONFIG_FILE="/var/www/html/config.php"

if [ ! -f "$CONFIG_FILE" ]; then
    echo "[entrypoint] Iniciando instalacao nao-interativa do Moodle..."

    # Aguardar PostgreSQL (ate 150 segundos).
    echo "[entrypoint] Aguardando PostgreSQL em ${MOODLE_DATABASE_HOST}:${MOODLE_DATABASE_PORT_NUMBER:-5432}..."

    DB_READY=0

    for i in $(seq 1 30); do
        if pg_isready \
            -h "${MOODLE_DATABASE_HOST}" \
            -p "${MOODLE_DATABASE_PORT_NUMBER:-5432}" \
            -U "${MOODLE_DATABASE_USER}" \
            -d "${MOODLE_DATABASE_NAME}" -q; then

            echo "[entrypoint] PostgreSQL disponivel."
            DB_READY=1
            break
        fi

        echo "[entrypoint] Tentativa $i/30 - aguardando 5s..."
        sleep 5
    done

    if [ "$DB_READY" -ne 1 ]; then
        echo "[entrypoint] ERRO: PostgreSQL nao respondeu apos 30 tentativas." >&2
        exit 1
    fi

    php /var/www/html/admin/cli/install.php \
        --non-interactive \
        --agree-license \
        --wwwroot="${MOODLE_WWWROOT:-http://localhost:8080}" \
        --dataroot=/var/moodledata \
        --dbtype=pgsql \
        --dbhost="${MOODLE_DATABASE_HOST}" \
        --dbport="${MOODLE_DATABASE_PORT_NUMBER:-5432}" \
        --dbname="${MOODLE_DATABASE_NAME}" \
        --dbuser="${MOODLE_DATABASE_USER}" \
        --dbpass="${MOODLE_DATABASE_PASSWORD}" \
        --fullname="${MOODLE_SITE_NAME:-Moodle Challenge}" \
        --shortname="moodle" \
        --adminuser="${MOODLE_USERNAME:-admin}" \
        --adminpass="${MOODLE_PASSWORD}" \
        --adminemail="admin@example.com"

    echo "[entrypoint] Instalacao concluida."

else
    echo "[entrypoint] Moodle ja instalado - pulando instalacao."

    # Atualizar wwwroot quando o endereco atual estiver definido.
    if [ -n "${MOODLE_WWWROOT:-}" ]; then
        echo "[entrypoint] Sincronizando wwwroot..."

        # Backup do arquivo original.
        cp -p "$CONFIG_FILE" "${CONFIG_FILE}.bak"

        # Atualizar exclusivamente a declaracao de wwwroot.
        if php - "$CONFIG_FILE" "$MOODLE_WWWROOT" <<'PHP'
<?php
$file = $argv[1];
$url = $argv[2];

$config = file_get_contents($file);

if ($config === false) {
    fwrite(STDERR, "ERRO: nao foi possivel ler config.php.\n");
    exit(1);
}

$pattern = '~(\$CFG->wwwroot\s*=\s*)[\'"][^\'"]*[\'"]\s*;~';

$count = 0;

$updated = preg_replace_callback(
    $pattern,
    function ($matches) use ($url) {
        return $matches[1] . var_export($url, true) . ';';
    },
    $config,
    1,
    $count
);

if ($updated === null || $count !== 1) {
    fwrite(STDERR, "ERRO: declaracao de wwwroot nao encontrada ou nao atualizada.\n");
    exit(1);
}

if (!preg_match($pattern, $updated, $check)) {
    fwrite(STDERR, "ERRO: nao foi possivel validar wwwroot.\n");
    exit(1);
}

// Comparar o valor gravado literalmente.
$actual = trim(substr($check[0], strpos($check[0], '=') + 1));
$actual = rtrim($actual, ';');
$actual = trim($actual);

if ($actual !== var_export($url, true)) {
    fwrite(STDERR, "ERRO: o wwwroot gravado difere do esperado.\n");
    exit(1);
}

$bytes = file_put_contents($file, $updated, LOCK_EX);

if ($bytes !== strlen($updated)) {
    fwrite(STDERR, "ERRO: gravacao incompleta de config.php.\n");
    exit(1);
}

$saved = file_get_contents($file);

if ($saved !== $updated) {
    fwrite(STDERR, "ERRO: conteudo gravado difere do esperado.\n");
    exit(1);
}

echo "[entrypoint] wwwroot sincronizado e validado.\n";
PHP
        then
            echo "[entrypoint] Sincronizacao concluida."
        else
            echo "[entrypoint] ERRO: sincronizacao de wwwroot falhou." >&2
            cp -p "${CONFIG_FILE}.bak" "$CONFIG_FILE"
            exit 1
        fi
    fi
fi

echo "[entrypoint] Iniciando Apache..."
exec apache2-foreground
