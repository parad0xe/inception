#!/bin/sh

set -e

. /usr/local/bin/helpers.sh

VSFTPD_CONF="/etc/vsftpd/vsftpd.conf"
VSFTPD_USERLIST="/etc/vsftpd/vsftpd.userlist"

S_FTP_USER_PASS=$(get_secret "/run/secrets/ftp_user_pass")

ENV_FTP_USER_NAME=$(get_env "FTP_USER_NAME")
ENV_WWW_UID=$(get_env "WWW_UID")
ENV_WWW_GID=$(get_env "WWW_GID")

config_user() {
	local uid="$1"
	local gid="$2"
	local username="$3"
	local userpass="$4"
	local create="0"
	local lastuser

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
		adduser -u "$uid" -G "$username" -H -h /data -D -s /bin/sh "$username"
		echo "user $username created"
	fi

	if ! output=$(printf '%s:%s\n' "$username" "$userpass" | chpasswd 2>&1); then
		echo "$output" >&2
		return 1
	fi
}


config_user \
	"$ENV_WWW_UID" \
	"$ENV_WWW_GID" \
	"$ENV_FTP_USER_NAME" \
	"$S_FTP_USER_PASS"

echo "$ENV_FTP_USER_NAME" > "$VSFTPD_USERLIST"

exec vsftpd "$VSFTPD_CONF"
