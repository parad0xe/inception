#!/bin/sh

get_secret() {
	local secret_file="$1"

	if [ ! -s "$secret_file" ]; then
		echo "missing or empty secret file: $secret_file" >&2
		return 1
	fi

	cat "$secret_file"
}

get_env() {
	local env="$1"
	local value

	value=$(printenv "$env") || {
		echo "missing env variable: $env" >&2
		return 1
	}

	if [ -z "$value" ]; then
		echo "empty env variable: $env" >&2
		return 1
	fi

	echo "$value"
}

sql_assert_name() {
	local value="$1"

	case "$value" in
		*[!A-Za-z0-9_]*)
			echo "invalid sql name: $value" >&2
			return 1
			;;
	esac
}

host_exists() {
	timeout 1 getent hosts "$1" >/dev/null 2>&1
}

config_user() {
	local uid="$1"
	local gid="$2"
	local username="$3"
	local userpass="$4"
	local home="$5"
	local create="0"
	local lastuser
	local output

	lastuser=$(awk -F: -v uid="$uid" '$3 == uid { print $1 }' /etc/passwd)

	if [ -n "$lastuser" ]; then
		if [ "$lastuser" != "$username" ]; then
			deluser "$lastuser"
			create="1"
		fi
	else
		create="1"
	fi

	if [ "$create" = "1" ]; then
		addgroup -g "$gid" "$username"
		if [ -n "$home" ]; then
			adduser -u "$uid" -G "$username" -H -h "$home" -D -s /bin/sh "$username"
		else
			adduser -u "$uid" -G "$username" -D -s /bin/sh "$username"
		fi
		echo "user $username created"
	fi

	if ! output=$(printf '%s:%s\n' "$username" "$userpass" | chpasswd 2>&1); then
		echo "$output" >&2
		return 1
	fi
}
