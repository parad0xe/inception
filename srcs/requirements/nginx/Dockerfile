FROM alpine:3.23

RUN apk add --no-cache nginx openssl apache2-utils

COPY ./conf/nginx.conf /etc/nginx/nginx.conf
COPY ./conf/server.conf /etc/nginx/http.d/server.conf
COPY --from=shared helpers.sh /usr/local/bin/
COPY ./scripts/ /usr/local/bin/

RUN \
	chmod +x \
	/usr/local/bin/entrypoint.sh

EXPOSE 443

ENTRYPOINT ["/usr/local/bin/entrypoint.sh"]
