FROM alpine:3.23

RUN \
	apk add --no-cache php84 php84-fpm \
	php84-session \
	php84-pdo php84-mysqli php84-pdo_mysql \
	php84-mbstring php84-opcache

ARG ARG_ADMINER_VERSION=6.3.1
ARG ARG_ADMINER_SHA256SUM=a9aed04e4e68c4e46283804a69ee70cad4fbf23203b46470b760868b2fd9bd76


WORKDIR /tmp

RUN \
	apk add --no-cache --virtual .build-deps curl \
	&& curl -fSsL -o adminer.php https://github.com/vrana/adminer/releases/download/v$ARG_ADMINER_VERSION/adminer-$ARG_ADMINER_VERSION.php \
	&& echo "${ARG_ADMINER_SHA256SUM}  /tmp/adminer.php" | sha256sum -c - \
	&& mkdir -p /var/www/html \
	&& mv adminer.php /var/www/html \
	&& apk del .build-deps

WORKDIR /var/www/html

COPY ./conf/php-fpm.conf /etc/php84/php-fpm.conf
COPY ./conf/www.conf /etc/php84/php-fpm.d/www.conf
COPY ./scripts/ /usr/local/bin/

RUN \
	chmod +x \
	/usr/local/bin/entrypoint.sh \
	/usr/local/bin/healthcheck.sh

EXPOSE 9000

ENTRYPOINT ["/usr/local/bin/entrypoint.sh"]
