DATADIR := $(HOME)/data
COMPOSE := docker compose -f srcs/docker-compose.yml

MANDATORY_VOLUMES := $(DATADIR)/mariadb $(DATADIR)/wordpress

BONUS_PROFILES := --profile bonus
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
	@./scripts/clean-data.sh "$(DATADIR)"

re: fclean all

info: ps
	-@COMPOSE="$(COMPOSE) $(BONUS_PROFILES)" ./scripts/info.sh

$(DATADIR)/%:
	mkdir -p $@

.PHONY: all up down ps logs clean fclean re info bonus
