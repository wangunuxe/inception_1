LOGIN     := jili
DATA_DIR  := /home/$(LOGIN)/data
COMPOSE   := docker compose -f srcs/docker-compose.yml

all: up

up: data_dirs
	$(COMPOSE) up -d --build

down:
	$(COMPOSE) down

stop:
	$(COMPOSE) stop

start:
	$(COMPOSE) start

restart: down up

logs:
	$(COMPOSE) logs -f

ps:
	$(COMPOSE) ps

data_dirs:
	mkdir -p $(DATA_DIR)/db $(DATA_DIR)/wordpress

clean: down
	docker system prune -f

fclean: clean
	-docker volume rm db_data wp_data
	sudo rm -rf $(DATA_DIR)

re: fclean all

.PHONY: all up down stop start restart logs ps data_dirs clean fclean re
