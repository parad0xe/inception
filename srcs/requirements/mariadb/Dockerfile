FROM alpine:3.23

RUN apk add --no-cache mariadb mariadb-client

RUN \
	mkdir -p /run/mysqld \
	&& chown mysql:mysql /run/mysqld

COPY ./conf/my.cnf /etc/my.cnf.d/mariadb-server.cnf
COPY --from=shared helpers.sh /usr/local/bin/
COPY ./scripts/ /usr/local/bin/

RUN \
	chmod +x \
	/usr/local/bin/entrypoint.sh \
	/usr/local/bin/healthcheck.sh

EXPOSE 3306

ENTRYPOINT ["/usr/local/bin/entrypoint.sh"]
