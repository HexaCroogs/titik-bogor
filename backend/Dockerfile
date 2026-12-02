# syntax=docker/dockerfile:1

# Production image of the Titik Bogor API. Four stages:
#   base  PHP 8.3 with the extensions the app needs
#   build installs the packages and prepares the admin panel's files
#   app   what runs PHP (the web server, the queue worker and the scheduler all use it)
#   web   Caddy, the web server that handles https (it also serves the static files)

############################
# base: PHP and its extensions
############################
FROM php:8.3-fpm-alpine AS base

COPY --from=ghcr.io/mlocati/php-extension-installer:latest /usr/bin/install-php-extensions /usr/local/bin/

RUN install-php-extensions bcmath exif gd intl opcache pcntl pdo_pgsql zip \
    && mv "$PHP_INI_DIR/php.ini-production" "$PHP_INI_DIR/php.ini"

RUN { \
        echo 'expose_php=Off'; \
        echo 'memory_limit=256M'; \
        echo 'upload_max_filesize=5M'; \
        echo 'post_max_size=8M'; \
        echo 'opcache.enable=1'; \
        echo 'opcache.memory_consumption=128'; \
        echo 'opcache.max_accelerated_files=10000'; \
        echo 'opcache.validate_timestamps=0'; \
        echo 'realpath_cache_size=4096K'; \
        echo 'realpath_cache_ttl=600'; \
    } > "$PHP_INI_DIR/conf.d/zz-titik-bogor.ini"

WORKDIR /var/www/html

############################
# build: packages and admin panel files
############################
FROM base AS build

COPY --from=composer:2 /usr/bin/composer /usr/bin/composer
ENV COMPOSER_ALLOW_SUPERUSER=1 \
    COMPOSER_MEMORY_LIMIT=-1

COPY composer.json composer.lock ./
RUN composer install --no-dev --no-scripts --no-autoloader --no-interaction --prefer-dist

COPY . .

# Scribe (the tool that writes the API docs) is a development package, so it is not installed
# here, but its settings file would still be loaded on every start and fail. The finished docs
# are already in public/docs, which Caddy serves as ordinary files.
RUN rm -f config/scribe.php

# No database and no .env exist while the image is built, so the commands below run with
# harmless in-memory drivers. (The scripts in composer.json are skipped for the same reason;
# the two artisan commands here are the parts of them the production image needs.)
RUN composer dump-autoload --no-dev --classmap-authoritative --no-scripts \
    && export APP_ENV=production CACHE_STORE=array SESSION_DRIVER=array QUEUE_CONNECTION=sync \
    && php artisan package:discover --ansi \
    && (php artisan filament:assets || php artisan filament:upgrade) \
    && mkdir -p storage/app/private storage/app/public storage/framework/cache/data \
        storage/framework/sessions storage/framework/views storage/logs bootstrap/cache

############################
# app: PHP-FPM (also runs the queue worker and the scheduler)
############################
FROM base AS app

COPY --from=build /var/www/html /var/www/html
RUN chown -R www-data:www-data storage bootstrap/cache

EXPOSE 9000
CMD ["php-fpm"]

############################
# web: Caddy with the public folder
############################
FROM caddy:2-alpine AS web

COPY --from=build /var/www/html/public /var/www/html/public
