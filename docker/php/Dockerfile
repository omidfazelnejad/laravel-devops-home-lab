FROM php:8.2-fpm-bookworm

# نصب پیش‌نیازهای سیستمی و کتابخانه‌های کامپایل
ARG OS_PATCH_DATE=static
RUN apt-get update && DEBIAN_FRONTEND=noninteractive apt-get upgrade -y && apt-get install -y --no-install-recommends \
    unzip \
    libzip-dev \
    libpng-dev \
    libjpeg62-turbo-dev \
    libfreetype6-dev \
    && docker-php-ext-configure gd --with-freetype --with-jpeg \
    && docker-php-ext-install -j"$(nproc)" \
        pdo_mysql \
        bcmath \
        gd \
        zip \
        exif \
    && rm -rf /var/lib/apt/lists/*

# افزودن کامپوزر از ایمیج رسمی
COPY --from=composer:2 /usr/bin/composer /usr/local/bin/composer

WORKDIR /var/www/html

# اعمال تنظیمات امنیتی PHP Runtime
COPY docker/php/security.ini /usr/local/etc/php/conf.d/99-security.ini

# اجرای پیش‌فرض ایمیج با کاربر غیرروت (Secure by Default)
USER 33:33
