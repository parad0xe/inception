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
	sudo rm -rf $(DATADIR)

re: fclean all

$(DATADIR)/%:
	mkdir -p $@

.PHONY: all up down ps logs clean fclean re
