#!/bin/sh

set -e

. /usr/local/bin/helpers.sh

CONF_FILE="$1"
if [ -z "$CONF_FILE" ]; then
	echo "Missing configuration file path"
	exit 1
fi

S_REDIS_PASS=$(get_secret "/run/secrets/redis_pass")


if grep -qE '^[[:space:]]*requirepass[[:space:]]+' "$CONF_FILE"; then
    sed -i "s/^[[:space:]]*requirepass[[:space:]].*/requirepass $S_REDIS_PASS/" "$CONF_FILE"
else
    echo "requirepass $S_REDIS_PASS" >> "$CONF_FILE"
fi

exec redis-server $CONF_FILE
