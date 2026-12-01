# Imagen combinada (Nginx + PHP-FPM 8.4 + worker de correo) para despliegue en PaaS (Render, Koyeb, Railway).
# Se construye desde la RAÍZ del repositorio:
#   docker build -f docker/render/Dockerfile .

# ---- Etapa 1: autoload optimizado sin dependencias de desarrollo --------------------------------------------------------------------
FROM composer:2.11.3 AS vendor
WORKDIR /app
COPY src/ ./
RUN composer install --no-dev --no-interaction --no-progress --no-scripts --no-plugins --classmap-authoritative --ignore-platform-reqs \
    && rm -rf /root/.composer /tmp/*

# ---- Etapa 2: Nginx + PHP-FPM 8.4 ---------------------------------------------------------------------------------------------------
FROM php:8.4.27-fpm

COPY --from=ghcr.io/mlocati/php-extension-installer:2.13.1 /usr/bin/install-php-extensions /usr/local/bin/
RUN apt-get update \
    && apt-get install -y --no-install-recommends nginx gettext-base ca-certificates \
    && rm -rf /var/lib/apt/lists/* \
    && install-php-extensions pdo_mysql intl zip opcache \
    && rm -f /usr/local/bin/install-php-extensions \
    && rm -f /etc/nginx/sites-enabled/default /etc/nginx/conf.d/default.conf

# Pool conservador pensado para planes gratuitos (512 MB RAM en Render Free).
ENV PORT=10000 \
    APP_ENV=production \
    XDEBUG_MODE=off \
    PHP_INI_SCAN_DIR=/usr/local/etc/php/conf.d:/usr/local/etc/php/env/production \
    PHP_FPM_MAX_CHILDREN=10 \
    PHP_FPM_START_SERVERS=2 \
    PHP_FPM_MIN_SPARE=1 \
    PHP_FPM_MAX_SPARE=4

COPY docker/php/zz-pool.conf /usr/local/etc/php-fpm.d/zz-pool.conf
COPY docker/php/php.ini /usr/local/etc/php/conf.d/99-app.ini
COPY docker/php/php.prod.ini /usr/local/etc/php/env/production/99-prod.ini
COPY docker/nginx/security-headers.conf /etc/nginx/snippets/security-headers.conf
COPY docker/render/nginx.conf.template /etc/nginx/templates/lucas.conf.template
COPY docker/render/start.sh /usr/local/bin/start-render.sh
RUN sed -i 's/\r$//' /usr/local/bin/start-render.sh && chmod 755 /usr/local/bin/start-render.sh

COPY --from=vendor --chown=root:root /app/ /var/www/html/
COPY --chown=root:root database/migrations /var/www/database/migrations
RUN rm -rf /var/www/html/tests /var/www/html/storage \
    && mkdir -p /var/www/html/storage/adjuntos \
    && chown -R root:root /var/www/html /var/www/database \
    && find /var/www/html /var/www/database -type d -exec chmod 755 {} + \
    && find /var/www/html /var/www/database -type f -exec chmod 644 {} + \
    && chown -R www-data:www-data /var/www/html/storage && chmod -R 750 /var/www/html/storage

WORKDIR /var/www/html
EXPOSE 10000

CMD ["/bin/sh", "/usr/local/bin/start-render.sh"]
