FROM alpine:3.23

ARG WP_CLI_VERSION=2.12.0
ARG WORDPRESS_VERSION=7.1.5

RUN \
	apk add --no-cache \
	php84 php84-fpm php84-phar php84-mysqli \
	php84-mbstring php84-openssl php84-curl \
	php84-xml php84-dom php84-zip php84-fileinfo \
	php84-exif php84-intl php84-pecl-imagick php84-pecl-igbinary php84-tokenizer

WORKDIR /tmp

RUN \
	apk add --no-cache --virtual .build-deps curl gpg gpg-agent \
	&& curl -fsSL -o wp-cli.phar https://github.com/wp-cli/wp-cli/releases/download/v${WP_CLI_VERSION}/wp-cli-${WP_CLI_VERSION}.phar \
	&& curl -fsSL -o wp-cli.phar.asc https://github.com/wp-cli/wp-cli/releases/download/v${WP_CLI_VERSION}/wp-cli-${WP_CLI_VERSION}.phar.asc \
	&& curl -fsSL https://raw.githubusercontent.com/wp-cli/builds/gh-pages/wp-cli.pgp | gpg --import \
	&& gpg --verify wp-cli.phar.asc wp-cli.phar \
	&& install -m 755 wp-cli.phar /usr/local/bin/wp \
	&& rm -rf wp-cli.phar wp-cli.phar.asc /root/.gnupg \
	&& apk del .build-deps

RUN \
	mkdir -p /usr/src/wordpress \
	&& php -d memory_limit=512M /usr/local/bin/wp core download \
		--allow-root \
		--version=${WORDPRESS_VERSION} \
		--path=/usr/src/wordpress \
	&& rm -rf /root/.wp-cli

COPY ./conf/php-fpm.conf /etc/php84/php-fpm.conf
COPY ./conf/www.conf /etc/php84/php-fpm.d/www.conf
COPY --from=shared helpers.sh /usr/local/bin/
COPY ./scripts/ /usr/local/bin/

RUN \
	chmod +x \
	/usr/local/bin/entrypoint.sh \
	/usr/local/bin/healthcheck.sh

WORKDIR /var/www/html

EXPOSE 9000

ENTRYPOINT ["/usr/local/bin/entrypoint.sh"]
