FROM alpine:3.23

RUN apk add --no-cache redis

RUN mkdir -p /data \
	&& chown redis:redis /data

COPY ./conf/redis.conf /etc/redis/redis.conf.template
COPY --from=shared helpers.sh /usr/local/bin/
COPY ./scripts/ /usr/local/bin/

RUN chmod +x \
	/usr/local/bin/entrypoint.sh

EXPOSE 6379

CMD ["/usr/local/bin/entrypoint.sh"]
