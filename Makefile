
build:
	docker build -t mariadb srcs/requirements/mariadb

run:
	docker run --rm --name mariadb mariadb

clean:
	docker container stop mariadb
