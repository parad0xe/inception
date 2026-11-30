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
