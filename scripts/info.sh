#!/bin/sh

: "${COMPOSE:?COMPOSE is not defined}"

ACTIVE_SERVICES=$($COMPOSE ps --format '{{.Name}}')

wp_cli() {
	docker exec wordpress sh -c 'exec su-exec "$WWW_USER" wp "$@"' wp "$@"
}

section() {
	echo
	echo "== $1"
}

section "wordpress users"
wp_cli user list --fields=user_login,roles

section "wordpress url and version"
echo "domain: $(wp_cli option get siteurl)"
echo "version: $(wp_cli core version)"

section "mariadb reaches wordpress:9000"
docker exec mariadb nc -zv wordpress 9000

section "nginx reaches wordpress:9000"
docker exec nginx nc -zv wordpress 9000

section "pid 1"
for container in $ACTIVE_SERVICES; do
	echo "service($container): $(docker exec "$container" cat /proc/1/comm)"
done

section "restart policy"
docker inspect -f '{{.Name}} {{.HostConfig.RestartPolicy.Name}}' $ACTIVE_SERVICES

section "volumes"
docker volume inspect -f '{{.Name}} -> {{index .Options "device"}}' \
	inception_mariadb_data inception_wordpress_data

section "networks"
docker network inspect \
	-f '{{.Name}} (internal: {{.Internal}}): {{range .Containers}}{{.Name}} {{.IPv4Address}}  {{end}}' \
	inception_frontend inception_backend

if docker container inspect redis >/dev/null 2>&1; then
	section "redis"
	echo "service(redis): $(docker exec redis cat /proc/1/comm)"
	docker inspect -f '{{.Name}} {{.HostConfig.RestartPolicy.Name}}' redis
	docker volume inspect -f '{{.Name}} -> {{index .Options "device"}}' inception_redis_data
	docker exec wordpress nc -zv redis 6379
	if wp_cli plugin is-active redis-cache; then
		wp_cli redis status | grep -E '^(Status|Ping):'
	else
		echo "redis-cache plugin is not active"
	fi
fi

section "images"
$COMPOSE images
