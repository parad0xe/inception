DATADIR := $(HOME)/data
COMPOSE := docker compose -f srcs/docker-compose.yml

MANDATORY_VOLUMES := $(DATADIR)/mariadb $(DATADIR)/wordpress

BONUS_MODULES := redis
BONUS_PROFILES := $(foreach var,$(BONUS_MODULES),--profile $(var))
BONUS_VOLUMES := $(DATADIR)/redis

all: up

up: $(MANDATORY_VOLUMES)
	$(COMPOSE) up -d --build

bonus: $(MANDATORY_VOLUMES) $(BONUS_VOLUMES)
	$(COMPOSE) $(BONUS_PROFILES) up -d --build --force-recreate

down:
	$(COMPOSE) $(BONUS_PROFILES) down

ps:
	$(COMPOSE) $(BONUS_PROFILES) ps -a

logs:
	$(COMPOSE) $(BONUS_PROFILES) logs -f

clean: down

fclean:
	$(COMPOSE) $(BONUS_PROFILES) down -v --rmi all
	@if [ -d $(DATADIR) ]; then \
		docker run --rm -v $(DATADIR):/data alpine:3.23 find /data -mindepth 1 -delete \
		&& rmdir $(DATADIR); \
	fi

re: fclean all

info: ps
	@echo
	@echo "== wordpress users"
	-@docker exec wordpress wp --allow-root user list --fields=user_login,roles
	@echo
	@echo "== wordpress url and version"
	-@docker exec wordpress wp --allow-root option get siteurl
	-@docker exec wordpress wp --allow-root core version
	@echo
	@echo "== mariadb reaches wordpress:9000"
	-@docker exec mariadb nc -zv wordpress 9000
	@echo
	@echo "== nginx reaches wordpress:9000"
	-@docker exec nginx nc -zv wordpress 9000
	@echo
	@echo "== pid 1"
	-@docker exec mariadb cat /proc/1/comm
	-@docker exec wordpress cat /proc/1/comm
	-@docker exec nginx cat /proc/1/comm
	@echo
	@echo "== restart policy"
	-@docker inspect -f '{{.Name}} {{.HostConfig.RestartPolicy.Name}}' mariadb wordpress nginx
	@echo
	@echo "== volumes"
	-@docker volume inspect -f '{{.Name}} -> {{index .Options "device"}}' inception_mariadb_data inception_wordpress_data
	@echo
	@echo "== networks"
	-@docker network inspect -f '{{.Name}} (internal: {{.Internal}}): {{range .Containers}}{{.Name}} {{.IPv4Address}}  {{end}}' inception_frontend inception_backend
	-@if docker container inspect redis >/dev/null 2>&1; then \
		echo; \
		echo "== redis"; \
		docker exec redis cat /proc/1/comm; \
		docker inspect -f '{{.Name}} {{.HostConfig.RestartPolicy.Name}}' redis; \
		docker volume inspect -f '{{.Name}} -> {{index .Options "device"}}' inception_redis_data; \
		docker exec redis sh -c 'REDISCLI_AUTH=$$(cat /run/secrets/redis_pass) redis-cli ping'; \
		docker exec wordpress nc -zv redis 6379; \
		docker exec wordpress wp --allow-root plugin is-active redis-cache \
			&& docker exec wordpress wp --allow-root redis status | grep -E '^(Status|Ping):' \
			|| echo "redis-cache plugin is not active"; \
	fi
	@echo
	@echo "== images"
	-@$(COMPOSE) $(BONUS_PROFILES) images

$(DATADIR)/%:
	mkdir -p $@

.PHONY: all up down ps logs clean fclean re info bonus
