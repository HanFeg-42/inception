FROM alpine:3.23.4

RUN apk add --no-cache \
    php83 \
    php83-fpm \
    php83-mysqli \
    php83-pdo \
    php83-session \
    wget

WORKDIR /var/www/adminer

RUN wget -O index.php https://www.adminer.org/latest.php

RUN sed -i 's/listen = 127.0.0.1:9000/listen = 0.0.0.0:9000/' \
    /etc/php83/php-fpm.d/www.conf

RUN ln -s /usr/bin/php83 /usr/bin/php

EXPOSE 9000

CMD ["php-fpm83", "-F"]