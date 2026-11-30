#!/bin/sh

set -e

. /usr/local/bin/helpers.sh

SERVER_CONF_PATH="/etc/nginx/http.d/server.conf"
HTPASSWD_PATH="/etc/nginx/.htpasswd"

ENV_DOMAIN_NAME=$(get_env "DOMAIN_NAME")
ENV_ADMINER_HOST=$(get_env "ADMINER_HOST")

generate_ssl_certificate() {
	local keypath="/etc/ssl/private/server.key"
	local crtpath="/etc/ssl/certs/server.crt"

	if [ ! -f "$crtpath" ] || [ ! -f "$keypath" ]; then
		openssl req -x509 -newkey rsa:2048 \
			-days 365 -noenc \
			-keyout $keypath \
			-out $crtpath \
			-subj "/CN=$ENV_DOMAIN_NAME" \
			-addext "subjectAltName=DNS:$ENV_DOMAIN_NAME"
	fi
}

generate_adminer_htpasswd() {
	local username
	local password
	local output

	if ! getent hosts "$ENV_ADMINER_HOST" >/dev/null; then
		return 0
	fi

	username=$(get_env "ADMINER_USER_NAME")
	password=$(get_secret "/run/secrets/adminer_user_pass")

	if ! output=$(printf '%s' "$password" | htpasswd -B -C 10 -i -c "$HTPASSWD_PATH" "$username" 2>&1); then
		echo "$output" >&2
		return 1
	fi
}

generate_ssl_certificate
generate_adminer_htpasswd

sed -i "s/::DOMAIN_NAME::/$ENV_DOMAIN_NAME/g" "$SERVER_CONF_PATH"

exec nginx
