# Moodle 4.1 - PHP 8.1 - Apache
FROM php:8.1-apache

# hadolint ignore=DL3008
RUN apt-get update && apt-get install -y --no-install-recommends \
    pkg-config \
    libonig-dev \
    libzip-dev \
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
    && docker-php-ext-configure gd --with-jpeg \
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
        sodium \
    && rm -rf /var/lib/apt/lists/*

# Configuracoes PHP, diretorio de dados e Apache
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
    } > /usr/local/etc/php/conf.d/moodle-recommended.ini \
    && mkdir -p /var/moodledata \
    && chown -R www-data:www-data /var/moodledata \
    && chmod 0770 /var/moodledata \
    && ln -s /var/moodledata /var/www/moodledata \
    && a2enmod rewrite

# Versao do Moodle
ENV MOODLE_VERSION=4.1

# Download e instalacao do Moodle
RUN curl -fsSL \
    "https://download.moodle.org/download.php/direct/stable401/moodle-latest-401.tgz" \
    -o /tmp/moodle.tgz \
    && tar -xzf /tmp/moodle.tgz -C /tmp \
    && cp -r /tmp/moodle/. /var/www/html/ \
    && rm -rf /tmp/moodle.tgz /tmp/moodle \
    && chown -R www-data:www-data /var/www/html

EXPOSE 80

# Inicializador do Moodle
COPY entrypoint.sh /usr/local/bin/moodle-entrypoint

RUN chmod +x /usr/local/bin/moodle-entrypoint

ENTRYPOINT ["/usr/local/bin/moodle-entrypoint"]
CMD ["apache2-foreground"]


