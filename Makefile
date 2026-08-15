VOLUME_DIR = /home/hfegrach/data

setup:
	@mkdir -p $(VOLUME_DIR)/mariadb $(VOLUME_DIR)/wordpress

all: setup up

up:
	docker-compose -f srcs/docker-compose.yml up -d --build

down:
	docker-compose -f srcs/docker-compose.yml down

clean: down
	rm -rf $(VOLUME_DIR)/mariadb $(VOLUME_DIR)/wordpress

fclean: clean
	docker system prune -a -f

re: fclean all

.PHONY: setup all up down clean fclean re