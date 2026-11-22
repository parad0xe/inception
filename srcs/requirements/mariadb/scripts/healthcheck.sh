#!/bin/sh

set -e

. /usr/local/bin/helpers.sh

MYSQL_PWD=$(get_secret "/run/secrets/mariadb_user_pass")
ENV_MARIADB_USER_NAME=$(get_env "MARIADB_USER_NAME")

export MYSQL_PWD
exec mariadb-admin ping --silent -u "$ENV_MARIADB_USER_NAME"
