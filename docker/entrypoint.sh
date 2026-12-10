#!/bin/bash
# =============================================================================
# entrypoint.sh — Inicialização idempotente do Moodle
#
# Responsabilidades:
#   1. Aguarda o banco PostgreSQL aceitar conexões (espera finita: 60s)
#   2. Se config.php não existir E instalação não estiver completa:
#      executa o instalador CLI do Moodle (admin/cli/install.php)
#   3. Inicia o Apache em primeiro plano (exec para ser PID 1)
#
# Variáveis esperadas (injetadas pelo docker-compose.yml):
#   MOODLE_DATABASE_HOST, MOODLE_DATABASE_PORT_NUMBER, MOODLE_DATABASE_NAME,
#   MOODLE_DATABASE_USER, MOODLE_DATABASE_PASSWORD,
#   MOODLE_USERNAME, MOODLE_PASSWORD, MOODLE_SITE_NAME, MOODLE_WWWROOT
#
# TODO: Para a EC2 (Fase 2), este mesmo script é reutilizado —
#       MOODLE_DATABASE_HOST aponta para o endpoint do RDS e
#       MOODLE_WWWROOT aponta para o DNS público da EC2.
# =============================================================================
set -euo pipefail

MOODLE_DIR="/var/www/html"
MOODLE_DATA="/var/moodledata"
CONFIG_PHP="${MOODLE_DIR}/config.php"
INSTALL_MARKER="${MOODLE_DATA}/.installed"

# Valores padrão para variáveis opcionais
MOODLE_DATABASE_PORT_NUMBER="${MOODLE_DATABASE_PORT_NUMBER:-5432}"
MOODLE_WWWROOT="${MOODLE_WWWROOT:-http://localhost:8080}"
MOODLE_SITE_NAME="${MOODLE_SITE_NAME:-Moodle Challenge}"
MOODLE_USERNAME="${MOODLE_USERNAME:-admin}"

# -----------------------------------------------------------------------------
# Função: aguarda o banco aceitar conexões (máximo MAX_WAIT segundos)
# pg_isready não requer senha — apenas verifica se o servidor aceita conexões.
# -----------------------------------------------------------------------------
wait_for_db() {
    local host="${MOODLE_DATABASE_HOST}"
    local port="${MOODLE_DATABASE_PORT_NUMBER}"
    local user="${MOODLE_DATABASE_USER}"
    local db="${MOODLE_DATABASE_NAME}"
    local max_wait=60
    local elapsed=0

    echo "[entrypoint] Aguardando PostgreSQL em ${host}:${port} ..."
    until pg_isready -h "${host}" -p "${port}" -U "${user}" -d "${db}" -q; do
        if [ "${elapsed}" -ge "${max_wait}" ]; then
            echo "[entrypoint] ERRO: banco não respondeu em ${max_wait}s. Verifique logs do serviço db."
            exit 1
        fi
        echo "[entrypoint] Banco não pronto ainda. Aguardando 3s... (${elapsed}s / ${max_wait}s)"
        sleep 3
        elapsed=$((elapsed + 3))
    done
    echo "[entrypoint] Banco pronto."
}

# -----------------------------------------------------------------------------
# Função: instala o Moodle via CLI (idempotente)
# Usa o marcador ${MOODLE_DATA}/.installed para não reinstalar.
# Se a instalação for interrompida (sem marcador), reinstala sem apagar dados.
# A senha NÃO é exibida em logs — usamos variável de ambiente sem echo.
# -----------------------------------------------------------------------------
install_moodle() {
    echo "[entrypoint] Iniciando instalação do Moodle via CLI..."

    # Garante que moodledata existe e tem permissão correta
    mkdir -p "${MOODLE_DATA}"
    chown -R www-data:www-data "${MOODLE_DATA}"
    chmod 0770 "${MOODLE_DATA}"

    # Executa o instalador CLI como www-data para respeitar permissões do Apache
    # --agree-license evita prompt interativo
    # --non-interactive suprime confirmações
    # A senha do admin é passada pela variável de ambiente — nunca aparece no ps
    sudo -u www-data php "${MOODLE_DIR}/admin/cli/install.php" \
        --lang=pt_br \
        --wwwroot="${MOODLE_WWWROOT}" \
        --dataroot="${MOODLE_DATA}" \
        --dbtype=pgsql \
        --dbhost="${MOODLE_DATABASE_HOST}" \
        --dbport="${MOODLE_DATABASE_PORT_NUMBER}" \
        --dbname="${MOODLE_DATABASE_NAME}" \
        --dbuser="${MOODLE_DATABASE_USER}" \
        --dbpass="${MOODLE_DATABASE_PASSWORD}" \
        --prefix=mdl_ \
        --fullname="${MOODLE_SITE_NAME}" \
        --shortname="moodle" \
        --adminuser="${MOODLE_USERNAME}" \
        --adminpass="${MOODLE_PASSWORD}" \
        --adminemail="admin@example.com" \
        --agree-license \
        --non-interactive

    # Marca instalação completa — impede reexecução em reinícios
    touch "${INSTALL_MARKER}"
    echo "[entrypoint] Instalação concluída."
}

# -----------------------------------------------------------------------------
# Lógica principal
# -----------------------------------------------------------------------------

# Passo 1: aguarda o banco
wait_for_db

# Passo 2: verifica se já está instalado
if [ -f "${INSTALL_MARKER}" ] && [ -f "${CONFIG_PHP}" ]; then
    echo "[entrypoint] Moodle já instalado (marcador encontrado). Pulando instalação."

elif [ -f "${CONFIG_PHP}" ] && ! [ -f "${INSTALL_MARKER}" ]; then
    # config.php existe mas marcador não — instalação anterior pode ter sido interrompida.
    # Verificamos o estado do banco injetando as credenciais diretamente via php -d
    # para evitar dependência de sudo -E (bloqueado por env_reset no sudoers padrão Debian).
    echo "[entrypoint] config.php encontrado sem marcador. Verificando estado do banco..."

    # Escreve script PHP em arquivo temporário injetando as credenciais
    # diretamente no código — evita getenv() (bloqueado pelo env_reset do sudo)
    # e php -d define() (que não cria constantes acessíveis no script).
    # O arquivo temporário é removido imediatamente após o uso.
    DB_CHECK_SCRIPT=$(mktemp /tmp/db_check_XXXXXX.php)
    # shellcheck disable=SC2016 — interpolação intencional do shell nas aspas duplas
    cat > "${DB_CHECK_SCRIPT}" << PHPEOF
<?php
\$host = '${MOODLE_DATABASE_HOST}';
\$port = '${MOODLE_DATABASE_PORT_NUMBER}';
\$name = '${MOODLE_DATABASE_NAME}';
\$user = '${MOODLE_DATABASE_USER}';
\$pass = '${MOODLE_DATABASE_PASSWORD}';

try {
    \$pdo = new PDO(
        "pgsql:host={\$host};port={\$port};dbname={\$name}",
        \$user,
        \$pass,
        [PDO::ATTR_ERRMODE => PDO::ERRMODE_EXCEPTION]
    );
    \$tables = (int)\$pdo
        ->query("SELECT COUNT(*) FROM information_schema.tables
                 WHERE table_schema='public' AND table_name LIKE 'mdl_%'")
        ->fetchColumn();
    \$ver = 0;
    if (\$tables > 10) {
        \$ver = (int)\$pdo
            ->query("SELECT COUNT(*) FROM mdl_config WHERE name='version'")
            ->fetchColumn();
    }
    echo "tables={\$tables},version={\$ver}";
} catch (PDOException \$e) {
    echo "error=" . str_replace(["\n","\r"], ' ', \$e->getMessage());
}
PHPEOF
    chmod 600 "${DB_CHECK_SCRIPT}"

    # Roda como root (o entrypoint já roda como root) — credenciais estão no script
    DB_RESULT=$(php "${DB_CHECK_SCRIPT}" 2>/dev/null)
    rm -f "${DB_CHECK_SCRIPT}"

    echo "[entrypoint] Verificação do banco: ${DB_RESULT}"

    if echo "${DB_RESULT}" | grep -q "^error="; then
        echo "[entrypoint] ERRO DE CONEXÃO: ${DB_RESULT}"
        echo "[entrypoint] Verifique MOODLE_DATABASE_HOST, MOODLE_DATABASE_USER e MOODLE_DATABASE_PASSWORD."
        exit 1
    fi

    # Extrai valores numericos com sed (compativel com qualquer shell Debian)
    TABLE_COUNT=$(echo "${DB_RESULT}" | sed 's/.*tables=\([0-9]*\).*/\1/')
    VERSION_OK=$(echo "${DB_RESULT}"  | sed 's/.*version=\([0-9]*\).*/\1/')
    TABLE_COUNT="${TABLE_COUNT:-0}"
    VERSION_OK="${VERSION_OK:-0}"

    if [ "${TABLE_COUNT}" -gt "10" ] && [ "${VERSION_OK}" -gt "0" ]; then
        echo "[entrypoint] Banco completo (${TABLE_COUNT} tabelas, mdl_config.version presente). Criando marcador."
        touch "${INSTALL_MARKER}"
    elif [ "${TABLE_COUNT}" -gt "10" ] && [ "${VERSION_OK}" -eq "0" ]; then
        echo "[entrypoint] DIAGNOSTICO: ${TABLE_COUNT} tabelas mas mdl_config.version ausente."
        echo "[entrypoint] Instalacao interrompida antes de concluir."
        echo "[entrypoint] Para recuperar: docker compose down -v && docker compose up -d"
        exit 1
    else
        echo "[entrypoint] Banco vazio (${TABLE_COUNT} tabelas). Instalando..."
        install_moodle
    fi

else
    # Primeira execução — nem config.php nem marcador existem
    install_moodle
fi

# Passo 3: inicia o Apache em primeiro plano (PID 1 do contêiner)
echo "[entrypoint] Iniciando Apache..."
exec apache2-foreground
