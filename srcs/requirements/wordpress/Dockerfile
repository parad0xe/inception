FROM alpine:3.23

ARG ARG_WP_CLI_VERSION=2.12.0
ARG ARG_WORDPRESS_VERSION=7.1.5

ENV WWW_USER=wordpress

RUN \
	apk add --no-cache su-exec \
	php84 php84-fpm php84-phar php84-mysqli \
	php84-mbstring php84-openssl php84-curl \
	php84-xml php84-dom php84-zip php84-fileinfo \
	php84-exif php84-intl php84-pecl-imagick php84-pecl-igbinary php84-tokenizer

WORKDIR /tmp

RUN \
	apk add --no-cache --virtual .build-deps curl gpg gpg-agent \
	&& curl -fsSL -o wp-cli.phar https://github.com/wp-cli/wp-cli/releases/download/v${ARG_WP_CLI_VERSION}/wp-cli-${ARG_WP_CLI_VERSION}.phar \
	&& curl -fsSL -o wp-cli.phar.asc https://github.com/wp-cli/wp-cli/releases/download/v${ARG_WP_CLI_VERSION}/wp-cli-${ARG_WP_CLI_VERSION}.phar.asc \
	&& curl -fsSL https://raw.githubusercontent.com/wp-cli/builds/gh-pages/wp-cli.pgp | gpg --import \
	&& gpg --verify wp-cli.phar.asc wp-cli.phar \
	&& install -m 755 wp-cli.phar /usr/local/bin/wp \
	&& rm -rf wp-cli.phar wp-cli.phar.asc /root/.gnupg \
	&& apk del .build-deps

RUN \
	mkdir -p /usr/src/wordpress \
	&& php -d memory_limit=512M /usr/local/bin/wp core download \
		--allow-root \
		--version=${ARG_WORDPRESS_VERSION} \
		--path=/usr/src/wordpress \
	&& rm -rf /root/.wp-cli

ARG ARG_WWW_UID
ARG ARG_WWW_GID

ENV WP_CLI_CACHE_DIR=/tmp/wp-cli-cache

RUN \
	: "${ARG_WWW_UID:?ARG_WWW_UID is not defined}" \
	&& : "${ARG_WWW_GID:?ARG_WWW_GID is not defined}" \
	&& addgroup -g "$ARG_WWW_GID" "$WWW_USER" \
	&& adduser -u "$ARG_WWW_UID" -G "$WWW_USER" -D -H -s /sbin/nologin "$WWW_USER"

COPY ./conf/php-fpm.conf /etc/php84/php-fpm.conf
COPY ./conf/www.conf /etc/php84/php-fpm.d/www.conf
COPY --from=shared helpers.sh /usr/local/bin/
COPY ./scripts/ /usr/local/bin/

RUN sed -i "s/::WWW_USER::/$WWW_USER/g" /etc/php84/php-fpm.d/www.conf

RUN \
	chmod +x \
	/usr/local/bin/entrypoint.sh \
	/usr/local/bin/healthcheck.sh

WORKDIR /var/www/html

EXPOSE 9000

ENTRYPOINT ["/usr/local/bin/entrypoint.sh"]
