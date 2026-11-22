FROM alpine:3.23

RUN apk add --no-cache mariadb mariadb-client

RUN mkdir -p /run/mysqld \
	&& chown mysql:mysql /run/mysqld

COPY ./tools/ /usr/local/bin/
RUN chmod +x /usr/local/bin/entrypoint.sh

COPY ./conf/my.cnf /etc/my.cnf.d/mariadb-server.cnf

EXPOSE 3306

ENTRYPOINT ["/usr/local/bin/entrypoint.sh"]
