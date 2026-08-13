# syntax=docker/dockerfile:1
FROM alpine:3.23

# Install Nginx and OpenSSL -> executes a shell in Alpine
RUN apk update && apk add --no-cache nginx openssl

# copy the nginx.conf file to the container's /etc/nginx directory
COPY ./conf/nginx.conf /etc/nginx/nginx.conf

# marks that the container listens on port 443 for HTTPS traffic
EXPOSE 9090

ENTRYPOINT ["nginx"]

CMD ["-g", "daemon off;"]