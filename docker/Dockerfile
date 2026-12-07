# =============================================================================
# Dockerfile — Moodle 4.1 customizado com extensões PHP obrigatórias
# Base: php:8.1-apache (imagem oficial PHP com Apache)
#
# Referência de extensões obrigatórias:
#   https://moodledev.io/docs/gettingstarted/requirements
#
# Requisitos: 1.5 (Moodle 4.1+), 1.11 (extensões PHP obrigatórias), 2.4 (# TODO:)
# =============================================================================

FROM php:8.1-apache

# -----------------------------------------------------------------------------
# Instala as dependências de sistema necessárias para as extensões PHP
# e ferramentas utilitárias do ambiente de produção.
# Versões fixadas (regra DL3008 do hadolint) — Debian 13 (trixie).
# -----------------------------------------------------------------------------
RUN apt-get update && apt-get install -y --no-install-recommends \
    # pkg-config — necessário para que o configure do PHP encontre as bibliotecas
    pkg-config=1.8.1-4 \
    # Dependência de oniguruma para a extensão mbstring (codificação multibyte)
    libonig-dev=6.9.9-1+b1 \
    # Dependência de libzip para a extensão zip
    libzip-dev=1.11.3-2 \
    # Dependência de libicu para a extensão intl (internacionalização)
    libicu-dev=76.1-4 \
    # Dependência de libpq para a extensão pdo_pgsql (PostgreSQL)
    libpq-dev=17.12-0+deb13u1 \
    # Dependências de libpng e libjpeg para a extensão gd (imagens)
    libpng-dev=1.6.48-1+deb13u6 \
    libjpeg62-turbo-dev=1:2.1.5-4 \
    # Dependência de libsodium para a extensão sodium (criptografia Moodle 4.1+)
    libsodium-dev=1.0.18-1+deb13u1 \
    # Dependência de libxml2 para a extensão simplexml
    libxml2-dev=2.12.7+dfsg+really2.9.14-2.1+deb13u3 \
    # Dependência de libcurl para a extensão curl
    libcurl4-openssl-dev=8.14.1-2+deb13u7 \
    # Ferramentas de rede e utilitários gerais
    curl=8.14.1-2+deb13u7 \
    unzip=6.0-29+deb13u1 \
    git=1:2.47.3-0+deb13u1 \
    # sudo — necessário para o entrypoint rodar o instalador CLI como www-data
    sudo=1.9.16p2-3+deb13u5 \
    # Cliente PostgreSQL — usado pelo entrypoint para aguardar o banco estar pronto
    postgresql-client=17+278+deb13u1 \
    && rm -rf /var/lib/apt/lists/*

# -----------------------------------------------------------------------------
# Configura a extensão gd (suporte a JPEG) e instala as extensões PHP
# obrigatórias para o Moodle 4.x em uma única camada (regra DL3059).
#
# Extensões NÃO instaladas aqui pois já vêm embutidas no PHP:
#   - iconv, openssl, ctype, zlib, json (built-in no PHP 8+)
# -----------------------------------------------------------------------------
RUN docker-php-ext-configure gd --with-jpeg \
    && docker-php-ext-install \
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
    # Driver PDO para PostgreSQL (conexão com o banco de dados)
    pdo_pgsql \
    # Extensão nativa pgsql (exigida pelo driver native/pgsql do Moodle)
    pgsql \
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
# Configura o OPcache e os parâmetros PHP recomendados para o Moodle
# em uma única camada (regra DL3059).
# max_input_vars elevado é necessário para formulários longos do Moodle.
# -----------------------------------------------------------------------------
RUN { \
    echo 'opcache.enable=1'; \
    echo 'opcache.memory_consumption=256'; \
    echo 'opcache.interned_strings_buffer=16'; \
    echo 'opcache.max_accelerated_files=10000'; \
    echo 'opcache.revalidate_freq=60'; \
    echo 'opcache.use_cwd=1'; \
    } > /usr/local/etc/php/conf.d/opcache-recommended.ini \
    && { \
    echo 'max_input_vars=5000'; \
    echo 'post_max_size=128M'; \
    echo 'upload_max_filesize=128M'; \
    echo 'memory_limit=256M'; \
    echo 'max_execution_time=300'; \
    } > /usr/local/etc/php/conf.d/moodle-recommended.ini

# -----------------------------------------------------------------------------
# Baixa e instala o Moodle 4.1 a partir do repositório oficial.
# O tarball é extraído DIRETAMENTE em /var/www/html (DocumentRoot do Apache),
# com --strip-components=1 para remover o diretório raiz do arquivo
# (evita o comportamento indefinido de "cp -r" — regra SC2336).
# -----------------------------------------------------------------------------
ENV MOODLE_VERSION=4.1

RUN curl -fsSL \
    "https://download.moodle.org/download.php/direct/stable401/moodle-latest-401.tgz" \
    -o /tmp/moodle.tgz \
    && tar -xzf /tmp/moodle.tgz --directory=/var/www/html --strip-components=1 \
    && rm -f /tmp/moodle.tgz \
    && chown -R www-data:www-data /var/www/html

# -----------------------------------------------------------------------------
# Prepara o moodledata (fora do DocumentRoot, exigido pelo Moodle), cria o
# symlink /var/www/moodledata -> /var/moodledata para o caminho padrão e
# habilita o mod_rewrite do Apache — tudo em uma única camada (DL3059).
# -----------------------------------------------------------------------------
RUN mkdir -p /var/moodledata \
    && chown -R www-data:www-data /var/moodledata \
    && chmod 0770 /var/moodledata \
    && ln -s /var/moodledata /var/www/moodledata \
    && a2enmod rewrite

# -----------------------------------------------------------------------------
# Copia o arquivo de configuração do VirtualHost customizado para o Apache
# Nota: o arquivo apache-moodle.conf é opcional; sem ele, o Apache usa o
# VirtualHost padrão que já aponta para /var/www/html
# -----------------------------------------------------------------------------
# COPY apache-moodle.conf /etc/apache2/sites-available/000-default.conf

# Porta exposta pelo contêiner (mapeada para 8080 no host via docker-compose.yml)
EXPOSE 80

# -----------------------------------------------------------------------------
# Entrypoint customizado
# Aguarda o banco, executa o instalador CLI do Moodle na primeira execução
# e depois inicia o Apache. Substitui o CMD padrão da imagem base.
# -----------------------------------------------------------------------------
COPY entrypoint.sh /usr/local/bin/entrypoint.sh
RUN chmod +x /usr/local/bin/entrypoint.sh

CMD ["/usr/local/bin/entrypoint.sh"]
