FROM alpine:3.23

RUN apk add --no-cache redis

RUN mkdir -p /data/redis /data/log/ /etc/redis/\
	&& chown redis:redis /data/redis/ /data/log/ /etc/redis/

COPY ./conf/redis.conf /etc/redis/redis.conf
COPY --from=shared helpers.sh /usr/local/bin/
COPY ./scripts/ /usr/local/bin/

RUN chmod +x \
	/usr/local/bin/entrypoint.sh

EXPOSE 6379

CMD ["/usr/local/bin/entrypoint.sh", "/etc/redis/redis.conf"]
