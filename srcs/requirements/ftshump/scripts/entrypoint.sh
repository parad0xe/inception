#!/bin/sh

set -e

. /usr/local/bin/helpers.sh

SSH_UID="1000"
SSH_GID="1000"

S_SSH_USER_PASS=$(get_secret "/run/secrets/ssh_user_pass")

ENV_SSH_USER_NAME=$(get_env "SSH_USER_NAME")

config_user \
	"$SSH_UID" \
	"$SSH_GID" \
	"$ENV_SSH_USER_NAME" \
	"$S_SSH_USER_PASS"

exec /usr/sbin/sshd -D -e
