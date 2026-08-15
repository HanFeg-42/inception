FROM alpine:3.23.4

RUN apk update && apk add --no-cache \
    php83 \
    php83-fpm \
    php83-mysqli \
    php83-json \
    php83-curl \
    php83-dom \
    php83-exif \
    php83-fileinfo \
    php83-gd \
    php83-mbstring \
    php83-xml \
    php83-zip \
    php83-opcache \
    php83-phar \
    php83-session \
    mariadb-client \
    curl \
    tar

RUN ln -s /usr/bin/php83 /usr/bin/php

# WP-CLI: command-line tool to install/configure WordPress without a browser
RUN curl -O https://raw.githubusercontent.com/wp-cli/builds/gh-pages/phar/wp-cli.phar \
    && chmod +x wp-cli.phar \
    && mv wp-cli.phar /usr/local/bin/wp

WORKDIR /var/www/html

RUN sed -i 's/listen = 127.0.0.1:9000/listen = 0.0.0.0:9000/' /etc/php83/php-fpm.d/www.conf

COPY tools/setup.sh /setup.sh
RUN chmod +x /setup.sh

COPY conf/php.ini /etc/php83/conf.d/zz-custom.ini

EXPOSE 9000

ENTRYPOINT ["/setup.sh"]