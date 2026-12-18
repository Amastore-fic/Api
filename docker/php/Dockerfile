# Etapa base: PHP + extensiones que Laravel necesita para PostgreSQL, MongoDB y Redis
FROM php:8.4.27-fpm-alpine AS base

RUN apk add --no-cache \
    postgresql-dev \
    libzip-dev \
    icu-dev \
    oniguruma-dev \
    openssl-dev \
    linux-headers \
    git \
    unzip \
    $PHPIZE_DEPS

RUN docker-php-ext-install pdo pdo_pgsql pgsql zip intl mbstring bcmath

# Extension de MongoDB (la usa el paquete mongodb/laravel-mongodb)
RUN pecl install mongodb \
    && docker-php-ext-enable mongodb

# Extension de Redis (phpredis): la usa la cache de Laravel
RUN pecl install redis \
    && docker-php-ext-enable redis

COPY --from=composer:2 /usr/bin/composer /usr/bin/composer

WORKDIR /var/www/html

# Etapa de desarrollo: agrega Xdebug para poder depurar paso a paso
FROM base AS development

RUN pecl install xdebug \
    && docker-php-ext-enable xdebug

COPY docker/php/xdebug.ini /usr/local/etc/php/conf.d/xdebug.ini

CMD ["php-fpm"]

# Etapa de produccion: una sola imagen que responde HTTP por si misma.
# Corre Nginx + PHP-FPM + el worker de la cola con supervisord (docker/produccion/).
# No necesita docker-compose: basta con construirla y pasarle las variables de entorno
# (ver README, seccion Despliegue).
FROM base AS production

RUN docker-php-ext-install opcache \
    && apk add --no-cache nginx supervisor su-exec \
    && cp "$PHP_INI_DIR/php.ini-production" "$PHP_INI_DIR/php.ini" \
    && mkdir -p /run/nginx \
    && rm -f /etc/nginx/http.d/default.conf

COPY docker/produccion/php.ini $PHP_INI_DIR/conf.d/zz-comprasegura.ini
COPY docker/produccion/nginx.conf /etc/nginx/comprasegura.conf.plantilla
COPY docker/produccion/supervisord.conf /etc/supervisord.conf
COPY docker/produccion/arranque.sh /usr/local/bin/arranque
# Por si el archivo llega con fin de linea de Windows (CRLF), que rompe el script
RUN sed -i 's/\r$//' /usr/local/bin/arranque && chmod +x /usr/local/bin/arranque

COPY . .
RUN composer install --no-dev --optimize-autoloader --no-interaction \
    && chown -R www-data:www-data /var/www/html/storage /var/www/html/bootstrap/cache

# Valores por defecto; la plataforma puede sobrescribir cualquiera
ENV APP_ENV=production \
    APP_DEBUG=false \
    LOG_CHANNEL=stderr \
    LOG_LEVEL=info \
    PORT=80 \
    EJECUTAR_MIGRACIONES=true \
    EJECUTAR_COLA=true \
    TRUSTED_PROXIES=*

# Imagenes que suben los vendedores: la plataforma debe montar aqui almacenamiento
# persistente; si no, se pierden cada vez que se recrea el contenedor
VOLUME ["/var/www/html/storage/app/public"]

EXPOSE 80

HEALTHCHECK --interval=30s --timeout=5s --start-period=90s --retries=3 \
    CMD wget -qO /dev/null "http://127.0.0.1:${PORT}/up" || exit 1

ENTRYPOINT ["arranque"]
CMD ["web"]
