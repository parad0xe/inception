#!/bin/sh

set -e

. /usr/local/bin/helpers.sh

ROOTDIR="/var/www/html"

ENV_REDIS_HOST=$(get_env "REDIS_HOST")

REDIS_AVAILABLE="false"
if host_exists "$ENV_REDIS_HOST"; then
	REDIS_AVAILABLE="true"
fi

as_www_user() {
	su-exec "$ENV_WWW_USER" "$@"
}

wp_cli() {
	as_www_user wp --path="$ROOTDIR" "$@"
}

load_config() {
	S_MARIADB_USER_PASS=$(get_secret "/run/secrets/mariadb_user_pass")
	S_WP_ADMIN_PASS=$(get_secret "/run/secrets/wp_admin_pass")
	S_WP_USER_PASS=$(get_secret "/run/secrets/wp_user_pass")
	S_REDIS_PASS=$(get_secret "/run/secrets/redis_pass")

	ENV_MARIADB_DATABASE=$(get_env "MARIADB_DATABASE")
	sql_assert_name "$ENV_MARIADB_DATABASE"

	ENV_MARIADB_USER_NAME=$(get_env "MARIADB_USER_NAME")
	sql_assert_name "$ENV_MARIADB_USER_NAME"

	ENV_DOMAIN_NAME=$(get_env "DOMAIN_NAME")
	ENV_WP_TITLE=$(get_env "WP_TITLE")
	ENV_WP_ADMIN_NAME=$(get_env "WP_ADMIN_NAME")
	ENV_WP_ADMIN_EMAIL=$(get_env "WP_ADMIN_EMAIL")
	ENV_WP_USER_NAME=$(get_env "WP_USER_NAME")
	ENV_WP_USER_EMAIL=$(get_env "WP_USER_EMAIL")

	ENV_WWW_USER=$(get_env "WWW_USER")

	WP_URL="https://$ENV_DOMAIN_NAME"
}

prepare_volume() {
	local group

	group=$(id -gn "$ENV_WWW_USER")
	find "$ROOTDIR" \( ! -user "$ENV_WWW_USER" -o ! -group "$group" \) \
		-exec chown -h "$ENV_WWW_USER:$group" {} +
}

deploy_files() {
	local init_marker="$ROOTDIR/.wp_deployed"

	if [ ! -f "$init_marker" ]; then
		if [ -n "$(ls -A "$ROOTDIR")" ]; then
			echo "$ROOTDIR is not empty but was never fully deployed" >&2
			return 1
		fi

		as_www_user cp -R /usr/src/wordpress/. "$ROOTDIR/"
		as_www_user touch "$init_marker"
	fi
}

create_config() {
	if [ ! -f "$ROOTDIR/wp-config.php" ]; then
		wp_cli config create \
			--dbhost="mariadb" \
			--dbname="$ENV_MARIADB_DATABASE" \
			--dbuser="$ENV_MARIADB_USER_NAME" \
			--dbpass="$S_MARIADB_USER_PASS"
	fi

	wp_cli config set DB_PASSWORD "$S_MARIADB_USER_PASS" --quiet
}

install_site() {
	if ! wp_cli core is-installed --url="$WP_URL"; then
		wp_cli core install --skip-email \
			--url="$WP_URL" \
			--title="$ENV_WP_TITLE" \
			--admin_user="$ENV_WP_ADMIN_NAME" \
			--admin_password="$S_WP_ADMIN_PASS" \
			--admin_email="$ENV_WP_ADMIN_EMAIL"
	fi
}

create_user() {
	if ! wp_cli user get "$ENV_WP_USER_NAME" >/dev/null 2>&1; then
		wp_cli user create "$ENV_WP_USER_NAME" "$ENV_WP_USER_EMAIL" \
			--role=author \
			--user_pass="$S_WP_USER_PASS"
	fi
}

configure_redis() {
	wp_cli config set WP_REDIS_HOST "$ENV_REDIS_HOST" --quiet
	wp_cli config set WP_REDIS_PASSWORD "['default', '$S_REDIS_PASS']" --raw --quiet

	if [ "$REDIS_AVAILABLE" = "true" ]; then
		wp_cli config set WP_REDIS_DISABLED false --raw --quiet
	else
		wp_cli config set WP_REDIS_DISABLED true --raw --quiet
	fi
}

enable_redis_cache() {
	if [ "$REDIS_AVAILABLE" != "true" ]; then
		return 0
	fi

	if ! wp_cli plugin is-installed redis-cache; then
		wp_cli plugin install redis-cache
	fi
	wp_cli plugin activate redis-cache
	[ -f "$ROOTDIR/wp-content/object-cache.php" ] || wp_cli redis enable
}

load_config
prepare_volume
deploy_files
create_config
configure_redis
install_site
create_user
enable_redis_cache

exec php-fpm84 -F
