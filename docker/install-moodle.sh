#!/bin/bash
# =============================================================================
# install-moodle.sh — ENTRYPOINT do container Moodle
#
# Responsabilidades:
#   1. Aguarda o banco de dados ficar disponível (via nc).
#   2. Instala o Moodle via CLI na primeira execução, ou restaura o symlink
#      do config.php em reinícios subsequentes.
#   3. Corrige permissões dos diretórios de dados.
#   4. Executa o CMD passado (normalmente apache2-foreground).
#
# Estratégia de persistência do config.php:
#   - Após a instalação, config.php é copiado para /var/moodledata/config.php
#     (volume persistente) e /var/www/html/config.php é substituído por um
#     symlink. Isso garante que o config.php sobreviva à recriação do container.
#
# TODO: Adicione lógica de atualização automática (php admin/cli/upgrade.php)
#       quando uma nova versão do Moodle for detectada na imagem.
# =============================================================================

set -euo pipefail

# Redireciona stdout e stderr para o log e mantém saída no terminal.
LOG_FILE="/var/log/moodle-install.log"
exec > >(tee -a "${LOG_FILE}") 2>&1

echo "[$(date -u +"%Y-%m-%dT%H:%M:%SZ")] Iniciando entrypoint do Moodle..."

# =============================================================================
# Variáveis de caminho — definidas uma única vez para todo o script.
# =============================================================================

DATA_DIR="${MOODLE_DATA_DIR:-/var/moodledata}"
LOCK_FILE="${DATA_DIR}/installed.lock"
CONFIG_PERSISTED="${DATA_DIR}/config.php"
CONFIG_LIVE="/var/www/html/config.php"

# =============================================================================
# 1. Aguardar banco de dados
# =============================================================================

DB_HOST="${MOODLE_DATABASE_HOST:-db}"
DB_PORT="${MOODLE_DATABASE_PORT_NUMBER:-5432}"
MAX_TRIES=30
WAIT_INTERVAL=10

echo "[$(date -u +"%Y-%m-%dT%H:%M:%SZ")] Aguardando banco de dados em ${DB_HOST}:${DB_PORT}..."

attempt=0
until nc -z "${DB_HOST}" "${DB_PORT}" 2>/dev/null; do
    attempt=$(( attempt + 1 ))
    if [ "${attempt}" -ge "${MAX_TRIES}" ]; then
        echo "[$(date -u +"%Y-%m-%dT%H:%M:%SZ")] ERRO: Banco de dados não disponível após ${MAX_TRIES} tentativas (${DB_HOST}:${DB_PORT}). Verifique o host, a porta, o Security Group (RDS) e o estado da instância RDS no console AWS. Abortando."
        exit 1
    fi
    echo "[$(date -u +"%Y-%m-%dT%H:%M:%SZ")] Tentativa ${attempt}/${MAX_TRIES} — banco ainda não disponível. Aguardando ${WAIT_INTERVAL}s..."
    sleep "${WAIT_INTERVAL}"
done

echo "[$(date -u +"%Y-%m-%dT%H:%M:%SZ")] Banco de dados disponível em ${DB_HOST}:${DB_PORT}."

# =============================================================================
# 2. Instalar ou restaurar o Moodle
#
# Quatro estados possíveis:
#   A. Primeira instalação: nem installed.lock nem config.php no volume.
#   B. Container recriado: installed.lock existe, config.php no volume existe,
#      mas /var/www/html/config.php não existe ou não é symlink.
#   C. Reinício normal: tudo em ordem, symlink já presente.
#   D. Estado inconsistente: installed.lock existe mas config.php no volume
#      não existe. Remove o lock e retorna ao estado A.
# =============================================================================

if [ -f "${LOCK_FILE}" ] && [ ! -f "${CONFIG_PERSISTED}" ]; then
    # Estado D — inconsistente: lock existe mas config.php no volume sumiu.
    echo "[$(date -u +"%Y-%m-%dT%H:%M:%SZ")] AVISO: ${LOCK_FILE} encontrado mas ${CONFIG_PERSISTED} não existe no volume. Estado inconsistente — removendo sentinela para reinstalar."
    rm -f "${LOCK_FILE}"
fi

if [ ! -f "${LOCK_FILE}" ]; then
    # Estado A — primeira instalação (ou reinstalação após estado D).
    echo "[$(date -u +"%Y-%m-%dT%H:%M:%SZ")] Iniciando instalação do Moodle via CLI..."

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
        --adminemail="admin@localhost" \
        --non-interactive \
        --agree-license

    echo "[$(date -u +"%Y-%m-%dT%H:%M:%SZ")] Instalação concluída. Persistindo config.php no volume..."

    # Copiar config.php gerado para o volume e criar symlink.
    cp "${CONFIG_LIVE}" "${CONFIG_PERSISTED}"
    chown www-data:www-data "${CONFIG_PERSISTED}"
    chmod 0640 "${CONFIG_PERSISTED}"
    # Substituir o arquivo original pelo symlink apontando para o volume.
    ln -sf "${CONFIG_PERSISTED}" "${CONFIG_LIVE}"

    # Criar sentinela de instalação concluída.
    touch "${LOCK_FILE}"
    chown www-data:www-data "${LOCK_FILE}"

    echo "[$(date -u +"%Y-%m-%dT%H:%M:%SZ")] config.php persistido em ${CONFIG_PERSISTED}. Sentinela criado."

else
    # Estados B e C — Moodle já instalado.
    if [ ! -L "${CONFIG_LIVE}" ] || [ "$(readlink "${CONFIG_LIVE}")" != "${CONFIG_PERSISTED}" ]; then
        # Estado B — container recriado: symlink ausente ou incorreto.
        echo "[$(date -u +"%Y-%m-%dT%H:%M:%SZ")] Moodle já instalado. Restaurando symlink de config.php..."
        ln -sf "${CONFIG_PERSISTED}" "${CONFIG_LIVE}"
        echo "[$(date -u +"%Y-%m-%dT%H:%M:%SZ")] Symlink restaurado: ${CONFIG_LIVE} -> ${CONFIG_PERSISTED}"
    else
        # Estado C — reinício normal.
        echo "[$(date -u +"%Y-%m-%dT%H:%M:%SZ")] Moodle já instalado e config.php em vigor. Prosseguindo."
    fi
fi

# =============================================================================
# 3. Corrigir permissões
# =============================================================================

echo "[$(date -u +"%Y-%m-%dT%H:%M:%SZ")] Ajustando permissões..."

if [ -d "${DATA_DIR}" ]; then
    chown -R www-data:www-data "${DATA_DIR}"
    chmod 0770 "${DATA_DIR}"
    # Restaurar permissão do config.php após o chown recursivo.
    if [ -f "${CONFIG_PERSISTED}" ]; then
        chmod 0640 "${CONFIG_PERSISTED}"
    fi
fi

# =============================================================================
# 4. Executar o CMD (apache2-foreground ou outro comando passado)
# =============================================================================

echo "[$(date -u +"%Y-%m-%dT%H:%M:%SZ")] Iniciando: $*"
exec "$@"
