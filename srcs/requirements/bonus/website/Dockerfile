FROM alpine:3.23.4

RUN apk add --no-cache nginx

COPY html/ /var/www/html/
COPY conf/default.conf /etc/nginx/http.d/default.conf

EXPOSE 80

CMD ["nginx", "-g", "daemon off;"]