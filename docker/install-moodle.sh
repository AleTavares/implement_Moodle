#!/bin/bash
# =============================================================================
# install-moodle.sh — ENTRYPOINT do container Moodle
# =============================================================================

set -euo pipefail

LOG_FILE="/var/log/moodle-install.log"
exec > >(tee -a "${LOG_FILE}") 2>&1

echo "[$(date -u +"%Y-%m-%dT%H:%M:%SZ")] Iniciando entrypoint do Moodle..."

# TODO: Configure as variáveis de conexão com o banco e de administração no arquivo .env.
DATA_DIR="${MOODLE_DATA_DIR:-/var/moodledata}"
LOCK_FILE="${DATA_DIR}/installed.lock"
CONFIG_LIVE="/var/www/html/config.php"
CONFIG_PERSISTED="${DATA_DIR}/config.php"

# 1. Aguardar banco de dados

DB_HOST="${MOODLE_DATABASE_HOST:-db}"
DB_PORT="${MOODLE_DATABASE_PORT_NUMBER:-5432}"
MAX_TRIES=30
WAIT_INTERVAL=10

echo "[$(date -u +"%Y-%m-%dT%H:%M:%SZ")] Aguardando banco de dados em ${DB_HOST}:${DB_PORT}..."

attempt=0
until nc -z "${DB_HOST}" "${DB_PORT}" 2>/dev/null; do
    attempt=$(( attempt + 1 ))
    if [ "${attempt}" -ge "${MAX_TRIES}" ]; then
        echo "ERRO: Banco de dados não disponível após ${MAX_TRIES} tentativas."
        exit 1
    fi
    echo "Tentativa ${attempt}/${MAX_TRIES}. Aguardando ${WAIT_INTERVAL}s..."
    sleep "${WAIT_INTERVAL}"
done

echo "Banco de dados disponível em ${DB_HOST}:${DB_PORT}."

# 2. Instalar ou iniciar Moodle

# 2. Instalar ou iniciar Moodle

if [ -f "${LOCK_FILE}" ] && [ -f "${CONFIG_PERSISTED}" ]; then
    echo "Moodle já instalado. Restaurando configuração persistida..."

    cp "${CONFIG_PERSISTED}" "${CONFIG_LIVE}"
    chown www-data:www-data "${CONFIG_LIVE}"
    chmod 0640 "${CONFIG_LIVE}"

elif [ -f "${LOCK_FILE}" ] && [ ! -f "${CONFIG_PERSISTED}" ]; then
    echo "ERRO: sentinela encontrada, mas configuração persistida ausente."
    exit 1

else
    echo "Iniciando instalação do Moodle via CLI..."

    php /var/www/html/admin/cli/install.php \
        --chmod=2777 \
        --lang=pt_br \
        --wwwroot="${MOODLE_URL}" \
        --dataroot="${DATA_DIR}" \
        --dbtype="${MOODLE_DATABASE_TYPE}" \
        --dbhost="${MOODLE_DATABASE_HOST}" \
        --dbname="${MOODLE_DATABASE_NAME}" \
        --dbuser="${MOODLE_DATABASE_USER}" \
        --dbpass="${MOODLE_DATABASE_PASSWORD}" \
        --dbport="${MOODLE_DATABASE_PORT_NUMBER}" \
        --fullname="${MOODLE_SITE_NAME}" \
        --shortname="Moodle" \
        --adminuser="${MOODLE_USERNAME}" \
        --adminpass="${MOODLE_PASSWORD}" \
        --adminemail="admin@example.com" \
        --non-interactive \
        --agree-license

    echo "Instalação concluída. Persistindo configuração..."

    cp "${CONFIG_LIVE}" "${CONFIG_PERSISTED}"
    chown www-data:www-data "${CONFIG_PERSISTED}"
    chmod 0640 "${CONFIG_PERSISTED}"

    touch "${LOCK_FILE}"
    chown www-data:www-data "${LOCK_FILE}"
fi

# 3. Corrigir permissões dos dados

echo "Ajustando permissões..."

if [ -d "${DATA_DIR}" ]; then
    chown -R www-data:www-data "${DATA_DIR}"
    chmod 0770 "${DATA_DIR}"
fi

# 4. Executar Apache

echo "Iniciando: $*"
exec "$@"
