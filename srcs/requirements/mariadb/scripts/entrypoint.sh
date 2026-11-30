#!/bin/sh

set -e

. /usr/local/bin/helpers.sh

DATADIR="/var/lib/mysql"

S_MARIADB_ROOT_PASS=$(get_secret "/run/secrets/mariadb_root_pass")
S_MARIADB_USER_PASS=$(get_secret "/run/secrets/mariadb_user_pass")

ENV_MARIADB_DATABASE=$(get_env "MARIADB_DATABASE")
sql_assert_name "$ENV_MARIADB_DATABASE"

ENV_MARIADB_USER_NAME=$(get_env "MARIADB_USER_NAME")
sql_assert_name "$ENV_MARIADB_USER_NAME"

sql_escape() {
	printf '%s' "$1" | sed -e 's/\\/\\\\/g' -e "s/'/''/g"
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
	local root_pass
	local user_pass

	root_pass=$(sql_escape "$S_MARIADB_ROOT_PASS")
	user_pass=$(sql_escape "$S_MARIADB_USER_PASS")

	mariadbd --user=mysql --bootstrap <<-EOF
	FLUSH PRIVILEGES;

	CREATE DATABASE IF NOT EXISTS $ENV_MARIADB_DATABASE;
	CREATE USER IF NOT EXISTS '$ENV_MARIADB_USER_NAME'@'%' IDENTIFIED BY '$user_pass';
	ALTER USER 'root'@'localhost' IDENTIFIED BY '$root_pass';

	GRANT ALL PRIVILEGES ON $ENV_MARIADB_DATABASE.* TO '$ENV_MARIADB_USER_NAME'@'%';
	ALTER USER '$ENV_MARIADB_USER_NAME'@'%' IDENTIFIED BY '$user_pass';
	EOF
}

install_db
configure_db

exec mariadbd --user=mysql
