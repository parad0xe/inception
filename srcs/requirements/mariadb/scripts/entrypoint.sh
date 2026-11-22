#!/bin/sh

set -e

. /usr/local/bin/helpers.sh

DATADIR="/var/lib/mysql"

sql_escape() {
	printf '%s' "$1" | sed -e 's/\\/\\\\/g' -e "s/'/''/g"
}

load_config() {
	S_MARIADB_ROOT_PASS=$(get_secret "/run/secrets/mariadb_root_pass")
	S_MARIADB_ROOT_PASS=$(sql_escape "$S_MARIADB_ROOT_PASS")

	S_MARIADB_USER_PASS=$(get_secret "/run/secrets/mariadb_user_pass")
	S_MARIADB_USER_PASS=$(sql_escape "$S_MARIADB_USER_PASS")

	ENV_MARIADB_DATABASE=$(get_env "MARIADB_DATABASE")
	sql_assert_name "$ENV_MARIADB_DATABASE"

	ENV_MARIADB_USER_NAME=$(get_env "MARIADB_USER_NAME")
	sql_assert_name "$ENV_MARIADB_USER_NAME"
}

install_db() {
	local init_marker="$DATADIR/.db_installed"

	if [ ! -f "$init_marker" ]; then
		if [ -n "$(ls -A "$DATADIR")" ]; then
			echo "$DATADIR is not empty but was never fully initialized" >&2
			return 1
		fi

		mariadb-install-db --user=mysql --datadir="$DATADIR" --skip-test-db
		touch "$init_marker"
	fi
}

configure_db() {
	mariadbd --user=mysql --bootstrap <<-EOF
	FLUSH PRIVILEGES;

	CREATE DATABASE IF NOT EXISTS $ENV_MARIADB_DATABASE;
	CREATE USER IF NOT EXISTS '$ENV_MARIADB_USER_NAME'@'%' IDENTIFIED BY '$S_MARIADB_USER_PASS';
	ALTER USER 'root'@'localhost' IDENTIFIED BY '$S_MARIADB_ROOT_PASS';

	GRANT ALL PRIVILEGES ON $ENV_MARIADB_DATABASE.* TO '$ENV_MARIADB_USER_NAME'@'%';
	ALTER USER '$ENV_MARIADB_USER_NAME'@'%' IDENTIFIED BY '$S_MARIADB_USER_PASS';
	EOF
}

load_config
install_db
configure_db

exec mariadbd --user=mysql
