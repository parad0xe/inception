DATADIR := $(HOME)/data
COMPOSE := docker compose -f srcs/docker-compose.yml

all: up

up: $(DATADIR)/mariadb $(DATADIR)/wordpress
	$(COMPOSE) up -d --build

down:
	$(COMPOSE) down

ps:
	$(COMPOSE) ps -a

logs:
	$(COMPOSE) logs -f

clean: down

fclean:
	$(COMPOSE) down -v --rmi all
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
	@echo
	@echo "== images"
	-@$(COMPOSE) images

$(DATADIR)/%:
	mkdir -p $@

.PHONY: all up down ps logs clean fclean re info
