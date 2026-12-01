#!/bin/sh

: "${COMPOSE:?COMPOSE is not defined}"

ACTIVE_SERVICES=$($COMPOSE ps --format '{{.Name}}')

wp_cli() {
	docker exec wordpress sh -c 'exec su-exec "$WWW_USER" wp "$@"' wp "$@"
}

is_active() {
	echo "$ACTIVE_SERVICES" | grep -qx "$1"
}

section() {
	echo
	echo "== $1"
}

item() {
	printf '%-26s %s\n' "$1" "$2"
}

reach() {
	if docker exec "$1" nc -z -w 2 "$2" "$3" 2>/dev/null; then
		item "$1 -> $2:$3" "open"
	else
		item "$1 -> $2:$3" "closed"
	fi
}

used_volumes() {
	for service in $ACTIVE_SERVICES; do
		docker inspect -f '{{range .Mounts}}{{if eq .Type "volume"}}{{println .Name}}{{end}}{{end}}' "$service"
	done | sort -u
}

used_networks() {
	for service in $ACTIVE_SERVICES; do
		docker inspect -f '{{range $name, $_ := .NetworkSettings.Networks}}{{println $name}}{{end}}' "$service"
	done | sort -u
}

show_services() {
	local pid1
	local restart

	section "services"
	for service in $ACTIVE_SERVICES; do
		pid1=$(docker exec "$service" cat /proc/1/comm)
		restart=$(docker inspect -f '{{.HostConfig.RestartPolicy.Name}}' "$service")
		item "$service" "pid1=$pid1 restart=$restart"
	done
}

show_connectivity() {
	section "connectivity"
	reach nginx wordpress 9000
	if is_active adminer; then
		reach nginx adminer 9000
	fi

	reach wordpress mariadb 3306
	if is_active redis; then
		reach wordpress redis 6379
	fi

	if is_active ftp; then
		reach ftp 127.0.0.1 2000
	fi

	if is_active ftshump; then
		reach ftshump 127.0.0.1 4242
	fi

	if is_active adminer; then
		reach adminer mariadb 3306
	fi
}

show_wordpress() {
	section "wordpress"
	item "url" "$(wp_cli option get siteurl)"
	item "version" "$(wp_cli core version)"
	wp_cli user list --fields=user_login,roles --format=csv | tail -n +2 |
		while IFS=, read -r login roles; do
			item "user $login" "$roles"
		done
}

show_redis() {
	is_active redis || return 0

	section "redis"
	if ! wp_cli plugin is-active redis-cache; then
		item "object cache" "redis-cache plugin is not active"
		return 0
	fi
	wp_cli redis status | grep -E '^(Status|Ping):' |
		while IFS=: read -r key value; do
			item "$(echo "$key" | tr '[:upper:]' '[:lower:]')" "${value# }"
		done
}

show_volumes() {
	section "volumes"
	for volume in $(used_volumes); do
		item "$volume" "$(docker volume inspect -f '{{index .Options "device"}}' "$volume")"
	done
}

show_networks() {
	local internal
	local members

	section "networks"
	for network in $(used_networks); do
		internal=$(docker network inspect -f '{{.Internal}}' "$network")
		members=$(docker network inspect -f '{{range .Containers}}{{.Name}} {{end}}' "$network")
		item "$network" "internal=$internal $members"
	done
}

show_images() {
	local image
	local size

	section "images"
	for service in $ACTIVE_SERVICES; do
		image=$(docker inspect -f '{{.Config.Image}}' "$service")
		size=$(docker image inspect -f '{{.Size}}' "$image" | awk '{ printf "%.1f MB", $1 / 1000 / 1000 }')
		item "$service" "$image $size"
	done
}

show_services
show_connectivity
show_wordpress
show_redis
show_volumes
show_networks
show_images
