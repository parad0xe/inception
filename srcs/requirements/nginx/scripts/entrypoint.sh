#!/bin/sh

set -e

. /usr/local/bin/helpers.sh

SERVER_CONF_PATH="/etc/nginx/http.d/wordpress-server.conf"

load_config() {
	ENV_DOMAIN_NAME=$(get_env "DOMAIN_NAME")
}

configure_wordpress_server() {
	sed -i "s/::DOMAIN_NAME::/$ENV_DOMAIN_NAME/g" $SERVER_CONF_PATH 
}

generate_ssl_certificate() {
	local keypath="/etc/ssl/private/wordpress-server.key"
	local crtpath="/etc/ssl/certs/wordpress-server.crt"

	if [ ! -f "$crtpath" ] || [ ! -f "$keypath" ]; then
		openssl req -x509 -newkey rsa:2048 \
			-days 365 -noenc \
			-keyout $keypath \
			-out $crtpath \
			-subj "/CN=$ENV_DOMAIN_NAME" \
			-addext "subjectAltName=DNS:$ENV_DOMAIN_NAME"
	fi
}

load_config
configure_wordpress_server
generate_ssl_certificate

exec nginx
