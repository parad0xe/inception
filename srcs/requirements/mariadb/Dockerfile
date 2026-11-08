FROM alpine:3.23

RUN apk add --no-cache mariadb mariadb-client

RUN mkdir -p /run/mysqld \
	&& chown mysql:mysql /run/mysqld

COPY ./tools/ /usr/local/bin/
RUN chmod +x /usr/local/bin/entrypoint.sh

EXPOSE 3306

ENTRYPOINT ["/usr/local/bin/entrypoint.sh"]

