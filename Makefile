VOLUME_DIR = /home/hfegrach/data
COMPOSE = docker-compose -f srcs/docker-compose.yml

all: setup up

setup:
	@mkdir -p $(VOLUME_DIR)/mariadb $(VOLUME_DIR)/wordpress

up:
	$(COMPOSE) up -d --build

down:
	$(COMPOSE) down

clean: down
# 	rm -rf $(VOLUME_DIR)/mariadb $(VOLUME_DIR)/wordpress
	$(COMPOSE) down --rmi all

fclean: clean
	docker system prune -a -f

re: fclean all

.PHONY: setup all up down clean fclean re