FROM alpine:3.23.4

RUN apk update && apk add --no-cache mariadb mariadb-client

RUN sed -i 's/^skip-networking/#skip-networking/' /etc/my.cnf.d/mariadb-server.cnf

RUN mkdir -p /run/mysqld && chown mysql:mysql /run/mysqld

COPY conf/my.cnf /etc/my.cnf.d/my.cnf

COPY tools/setup.sh /setup.sh

RUN chmod +x /setup.sh

EXPOSE 3306

ENTRYPOINT ["/setup.sh"]