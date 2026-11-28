# =============================================================================
# Dockerfile — Moodle 4.1 com extensões PHP obrigatórias e instalação via CLI
# Base: php:8.1-apache (imagem oficial PHP com Apache)
#
# Referência de extensões obrigatórias:
#   https://moodledev.io/docs/gettingstarted/requirements
#
# CORREÇÃO B2: adicionado driver nativo `pgsql` (pg_connect) além de pdo_pgsql.
# O Moodle 4.1 usa pgsql_native_moodle_database que chama pg_connect().
#
# ENTRYPOINT: entrypoint.sh faz instalação idempotente via CLI antes de
# iniciar o Apache. Reutilizado na EC2 (Fase 2) apontando para o RDS.
# =============================================================================

FROM php:8.1-apache

# -----------------------------------------------------------------------------
# Instala as dependências de sistema necessárias para as extensões PHP,
# pg_isready (usado no entrypoint para aguardar o banco) e sudo
# -----------------------------------------------------------------------------
RUN apt-get update && apt-get install -y --no-install-recommends \
    # pkg-config — necessário para que o configure do PHP encontre as bibliotecas
    pkg-config \
    # Dependência de oniguruma para a extensão mbstring (codificação multibyte)
    libonig-dev \
    # Dependência de libzip para a extensão zip
    libzip-dev \
    # Dependência de libicu para a extensão intl (internacionalização)
    libicu-dev \
    # Dependência de libpq para as extensões pgsql e pdo_pgsql (PostgreSQL)
    libpq-dev \
    # Dependências de libpng e libjpeg para a extensão gd (imagens)
    libpng-dev \
    libjpeg-dev \
    # Dependência de libsodium para a extensão sodium (criptografia Moodle 4.1+)
    libsodium-dev \
    # Dependência de libxml2 para a extensão simplexml
    libxml2-dev \
    # Dependência de libcurl para a extensão curl
    libcurl4-openssl-dev \
    # postgresql-client: fornece pg_isready para o healthcheck no entrypoint
    postgresql-client \
    # sudo: permite que o entrypoint.sh execute comandos como www-data
    sudo \
    # Ferramentas de rede e utilitários gerais
    curl \
    unzip \
    git \
    && rm -rf /var/lib/apt/lists/*

# -----------------------------------------------------------------------------
# Configura e instala a extensão gd com suporte a JPEG
# (precisa de configuração prévia ao install para habilitar libjpeg)
# -----------------------------------------------------------------------------
RUN docker-php-ext-configure gd --with-jpeg

# -----------------------------------------------------------------------------
# Instala as extensões PHP obrigatórias para o Moodle 4.x
#
# Extensões NÃO instaladas aqui pois já vêm embutidas no PHP:
#   - iconv   (built-in)
#   - openssl (built-in)
#   - ctype   (built-in)
#   - zlib    (built-in)
#   - json    (built-in no PHP 8+)
# -----------------------------------------------------------------------------
RUN docker-php-ext-install \
    # Codificação multibyte de strings (obrigatório para i18n no Moodle)
    mbstring \
    # Cliente HTTP (utilizado para integração de plugins e notificações)
    curl \
    # Compressão/descompressão de arquivos ZIP (upload de plugins/cursos)
    zip \
    # Parsing de XML simples (feeds RSS e comunicação SOAP)
    simplexml \
    # Internacionalização e formatação de datas/números por locale
    intl \
    # Driver nativo PostgreSQL — pg_connect() usado pelo Moodle 4.1 (B2 corrigido)
    pgsql \
    # Driver PDO para PostgreSQL (compatibilidade adicional)
    pdo_pgsql \
    # Processamento de imagens (thumbnails, avatares de usuários)
    gd \
    # Cache de opcodes PHP (melhora performance de produção)
    opcache \
    # Funções criptográficas modernas (obrigatório no Moodle 4.1+)
    sodium

# TODO: Adicione aqui extensões PHP opcionais necessárias para plugins adicionais.
# Exemplos de extensões comuns em ambientes Moodle avançados:
#
#   RUN docker-php-ext-install xmlrpc   # Integração com sistemas externos via XML-RPC
#   RUN pecl install redis && docker-php-ext-enable redis  # Cache Redis/sessões distribuídas
#   RUN pecl install apcu  && docker-php-ext-enable apcu   # Cache local APCu (alternativa ao Redis)
#   RUN docker-php-ext-install ldap     # Autenticação via LDAP/Active Directory

# -----------------------------------------------------------------------------
# Configura o OPcache com parâmetros recomendados para o Moodle em produção
# -----------------------------------------------------------------------------
RUN { \
    echo 'opcache.enable=1'; \
    echo 'opcache.memory_consumption=256'; \
    echo 'opcache.interned_strings_buffer=16'; \
    echo 'opcache.max_accelerated_files=10000'; \
    echo 'opcache.revalidate_freq=60'; \
    echo 'opcache.use_cwd=1'; \
} > /usr/local/etc/php/conf.d/opcache-recommended.ini

# -----------------------------------------------------------------------------
# Configura o PHP com parâmetros recomendados para o Moodle
# (max_input_vars elevado é necessário para formulários longos do Moodle)
# -----------------------------------------------------------------------------
RUN { \
    echo 'max_input_vars=5000'; \
    echo 'post_max_size=128M'; \
    echo 'upload_max_filesize=128M'; \
    echo 'memory_limit=256M'; \
    echo 'max_execution_time=300'; \
} > /usr/local/etc/php/conf.d/moodle-recommended.ini

# -----------------------------------------------------------------------------
# Baixa e instala o Moodle 4.1 a partir do repositório oficial
# O código é extraído em /var/www/html (DocumentRoot padrão do Apache)
# -----------------------------------------------------------------------------
ENV MOODLE_VERSION=4.1

RUN curl -fsSL \
    "https://download.moodle.org/download.php/direct/stable401/moodle-latest-401.tgz" \
    -o /tmp/moodle.tgz \
    && tar -xzf /tmp/moodle.tgz -C /tmp \
    && cp -r /tmp/moodle/. /var/www/html/ \
    && rm -rf /tmp/moodle.tgz /tmp/moodle \
    && chown -R www-data:www-data /var/www/html

# -----------------------------------------------------------------------------
# Cria o diretório moodledata fora do DocumentRoot (exigido pelo Moodle)
# e ajusta permissões para o usuário do Apache
# -----------------------------------------------------------------------------
RUN mkdir -p /var/moodledata \
    && chown -R www-data:www-data /var/moodledata \
    && chmod 0770 /var/moodledata

# -----------------------------------------------------------------------------
# Cria symlink /var/www/moodledata -> /var/moodledata para que o instalador
# web do Moodle encontre o diretório no caminho padrão sem precisar de
# permissões de escrita em /var/www
# -----------------------------------------------------------------------------
RUN ln -s /var/moodledata /var/www/moodledata

# -----------------------------------------------------------------------------
# Habilita os módulos Apache necessários para o Moodle
# (rewrite é obrigatório para URLs limpas)
# -----------------------------------------------------------------------------
RUN a2enmod rewrite

# -----------------------------------------------------------------------------
# Permite que www-data execute o instalador CLI do Moodle via sudo
# sem precisar de senha (necessário para o entrypoint.sh)
# TODO: Em produção remova esta regra sudo após a instalação inicial
# -----------------------------------------------------------------------------
RUN echo "www-data ALL=(ALL) NOPASSWD: /usr/local/bin/php" >> /etc/sudoers.d/www-data \
    && chmod 0440 /etc/sudoers.d/www-data

# -----------------------------------------------------------------------------
# Copia o entrypoint.sh e garante finais de linha LF e permissão de execução
# O entrypoint aguarda o banco, instala o Moodle via CLI e inicia o Apache
# TODO: Revise o entrypoint.sh antes do deploy na EC2 (Fase 2)
# -----------------------------------------------------------------------------
COPY entrypoint.sh /usr/local/bin/entrypoint.sh
RUN sed -i 's/\r$//' /usr/local/bin/entrypoint.sh \
    && chmod +x /usr/local/bin/entrypoint.sh

# Porta exposta pelo contêiner (mapeada para 8080 no host via docker-compose.yml)
EXPOSE 80

# Ponto de entrada: instalação idempotente + Apache
ENTRYPOINT ["/usr/local/bin/entrypoint.sh"]
