#!/bin/sh

set -e

. /usr/local/bin/helpers.sh

S_REDIS_PASS=$(get_secret "/run/secrets/redis_pass")

REDIS_CONF="/etc/redis/redis.conf"

{
	cat /etc/redis/redis.conf.template
	printf 'requirepass %s\n' "$S_REDIS_PASS"
} > $REDIS_CONF

exec redis-server $REDIS_CONF
