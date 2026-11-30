#!/bin/sh

set -e

. /usr/local/bin/helpers.sh

VSFTPD_CONF="/etc/vsftpd/vsftpd.conf"
VSFTPD_USERLIST="/etc/vsftpd/vsftpd.userlist"

S_FTP_USER_PASS=$(get_secret "/run/secrets/ftp_user_pass")

ENV_FTP_USER_NAME=$(get_env "FTP_USER_NAME")
ENV_WWW_UID=$(get_env "WWW_UID")
ENV_WWW_GID=$(get_env "WWW_GID")

config_user \
	"$ENV_WWW_UID" \
	"$ENV_WWW_GID" \
	"$ENV_FTP_USER_NAME" \
	"$S_FTP_USER_PASS" \
	"/data"

echo "$ENV_FTP_USER_NAME" > "$VSFTPD_USERLIST"

exec vsftpd "$VSFTPD_CONF"
