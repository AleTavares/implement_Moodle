#=============================================================================
# Dockerfile — Moodle 4.1 customizado
# Base: PHP 8.1 + Apache
# =============================================================================

FROM php:8.1-apache

# TODO: Adicione extensões opcionais caso os plugins utilizados pelo Moodle exijam.

# Dependências do sistema e bibliotecas necessárias às extensões PHP.
RUN apt-get update && apt-get install -y --no-install-recommends \
    pkg-config \
    libonig-dev \
    libzip-dev \
    netcat-openbsd \
    libicu-dev \
    libpq-dev \
    libpng-dev \
    libjpeg-dev \
    libsodium-dev \
    libxml2-dev \
    libcurl4-openssl-dev \
    curl \
    unzip \
    git \
    && rm -rf /var/lib/apt/lists/*

# Configuração e instalação das extensões PHP.
RUN docker-php-ext-configure gd --with-jpeg \
    && docker-php-ext-install \
        mbstring \
        curl \
        zip \
        simplexml \
        intl \
        pdo_pgsql \
        pgsql \
        gd \
        opcache \
        sodium

# Configuração do OPcache.
RUN { \
    echo 'opcache.enable=1'; \
    echo 'opcache.memory_consumption=256'; \
    echo 'opcache.interned_strings_buffer=16'; \
    echo 'opcache.max_accelerated_files=10000'; \
    echo 'opcache.revalidate_freq=60'; \
    echo 'opcache.use_cwd=1'; \
} > /usr/local/etc/php/conf.d/opcache-recommended.ini

# Configurações PHP recomendadas para o Moodle.
RUN { \
    echo 'max_input_vars=5000'; \
    echo 'post_max_size=128M'; \
    echo 'upload_max_filesize=128M'; \
    echo 'memory_limit=256M'; \
    echo 'max_execution_time=300'; \
} > /usr/local/etc/php/conf.d/moodle-recommended.ini

# Versão do Moodle utilizada no desafio.
ENV MOODLE_VERSION=4.1

# Download e instalação dos arquivos do Moodle.
RUN curl -fsSL \
    "https://download.moodle.org/download.php/direct/stable401/moodle-latest-401.tgz" \
    -o /tmp/moodle.tgz \
    && tar -xzf /tmp/moodle.tgz -C /tmp \
    && cp -a /tmp/moodle/. /var/www/html/ \
    && rm -rf /tmp/moodle.tgz /tmp/moodle \
    && chown -R www-data:www-data /var/www/html

# Diretório persistente dos dados do Moodle.
RUN mkdir -p /var/moodledata \
    && chown -R www-data:www-data /var/moodledata \
    && chmod 0770 /var/moodledata

# Habilita o módulo rewrite do Apache.
RUN a2enmod rewrite

# Habilita AllowOverride All para o Moodle respeitar .htaccess.
RUN sed -i '/<Directory \/var\/www\/>/,/<\/Directory>/ s/AllowOverride None/AllowOverride All/' \
    /etc/apache2/apache2.conf

# Copia o script compartilhado de instalação.
# O arquivo install-moodle.sh deverá existir no diretório docker/.
COPY install-moodle.sh /usr/local/bin/install-moodle.sh

RUN chmod 0755 /usr/local/bin/install-moodle.sh

# O script instala o Moodle quando necessário e depois inicia o Apache.
ENTRYPOINT ["/usr/local/bin/install-moodle.sh"]

CMD ["apache2-foreground"]

EXPOSE 80
