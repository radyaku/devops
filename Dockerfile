# ==========================================
# Stage 1: Install PHP Dependencies (Composer)
# ==========================================
FROM php:8.3-cli-alpine AS composer_builder

RUN apk add --no-cache unzip

COPY --from=composer:2 /usr/bin/composer /usr/bin/composer

WORKDIR /app

# Salin manifest terlebih dahulu untuk memanfaatkan layer cache Docker
COPY composer.json composer.lock ./

# Instal dependensi production saja (membuang laravel/sail, phpunit, dll)
RUN composer install \
    --no-dev \
    --no-scripts \
    --no-autoloader \
    --prefer-dist \
    --no-interaction

# Salin seluruh source code dan generate autoloader yang teroptimasi
COPY . .

# Simulasi Source Encoding pada logika bisnis utama sebelum autoloader dibuat
RUN echo "=== Simulasi Source Encoding (app/ & routes/) ===" && \
    find app/Http/Controllers routes -type f -name "*.php" -exec sh -c ' \
        php -w "$1" > "$1.enc" && mv "$1.enc" "$1" && php -l "$1" \
    ' _ {} \;

RUN composer dump-autoload --optimize


# ==========================================
# Stage 2: Build Frontend Assets (Vite + Vue 3 + Tailwind)
# ==========================================
FROM node:20-alpine AS frontend_builder

WORKDIR /app

# Salin package manifest untuk cache layer npm
COPY package.json package-lock.json ./
RUN npm ci

# Salin source code frontend (resources/, vite.config.js, tailwind.config.js, dll)
COPY . .
RUN npm run build


# ==========================================
# Stage 3: Production Runtime (PHP-FPM)
# ==========================================
FROM php:8.2-fpm-alpine

# Instal library sistem & ekstensi PHP wajib untuk Laravel 11 + SQL + Redis
RUN apk add --no-cache \
    libpng-dev \
    libjpeg-turbo-dev \
    freetype-dev \
    libzip-dev \
    postgresql-dev \
    oniguruma-dev \
    $PHPIZE_DEPS \
    && docker-php-ext-configure gd --with-freetype --with-jpeg \
    && docker-php-ext-install -j$(nproc) \
        pdo_mysql \
        pdo_pgsql \
        mbstring \
        exif \
        pcntl \
        bcmath \
        gd \
        zip \
    && pecl install redis \
    && docker-php-ext-enable redis \
    && apk del $PHPIZE_DEPS

WORKDIR /var/www/html

# Salin aplikasi & vendor bersih dari Stage 1
COPY --from=composer_builder /app /var/www/html

# Salin aset static hasil compile (CSS/JS) dari Stage 2
COPY --from=frontend_builder /app/public/build /var/www/html/public/build

# Pastikan folder storage & cache bisa ditulis oleh proses PHP-FPM (www-data)
RUN chown -R www-data:www-data /var/www/html/storage /var/www/html/bootstrap/cache \
    && chmod -R 775 /var/www/html/storage /var/www/html/bootstrap/cache

EXPOSE 9000

CMD ["php-fpm"]
