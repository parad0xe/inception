# Developer documentation

This document explains how the project is built and how to work on it. For daily use, see [USER_DOC.md](USER_DOC.md).

## Table of contents

- [Requirements](#requirements)
- [Setup](#setup)
- [Structure](#structure)
- [Build](#build)
- [Startup](#startup)
- [Containers](#containers)
- [Data](#data)

## Requirements

- Docker with the Compose plugin (`docker compose`)
- `make`
- `openssl` (required to generate the secrets)

## Setup

Follow the [Configuration](README.md#configuration) steps of the README. This section details the values they create.

### Variables

| Variable | Used by | Role |
|---|---|---|
| `DOMAIN_NAME` | WordPress, NGINX | site URL, server name and TLS certificate |
| `MARIADB_DATABASE` | MariaDB, WordPress | database name |
| `MARIADB_USER_NAME` | MariaDB, WordPress | database user |
| `WP_TITLE` | WordPress | site title |
| `WP_ADMIN_NAME` | WordPress | administrator username |
| `WP_ADMIN_EMAIL` | WordPress | administrator email |
| `WP_USER_NAME` | WordPress | author username |
| `WP_USER_EMAIL` | WordPress | author email |
| `WWW_UID` | WordPress (build), FTP | UID and GID of the account that owns the website files |
| `FTP_USER_NAME` | FTP | FTP account username |
| `ADMINER_USER_NAME` | NGINX | Adminer HTTP authentication username |
| `SSH_USER_NAME` | ft_shmup | SSH account username |

`MARIADB_DATABASE` and `MARIADB_USER_NAME` only accept letters, digits and `_`.

Choose a `WWW_UID` outside 100-999 (Alpine system accounts) and different from your host UID.

### Secrets

| File | Used by |
|---|---|
| `secrets/mariadb_root_pass.txt` | MariaDB |
| `secrets/mariadb_user_pass.txt` | MariaDB, WordPress |
| `secrets/wp_admin_pass.txt` | WordPress |
| `secrets/wp_user_pass.txt` | WordPress |
| `secrets/redis_pass.txt` | Redis, WordPress |
| `secrets/ftp_user_pass.txt` | FTP |
| `secrets/adminer_user_pass.txt` | NGINX |
| `secrets/ssh_user_pass.txt` | ft_shmup |

WordPress always receives `redis_pass`. The file is required even without the bonus.

NGINX always receives `adminer_user_pass`. The file is required even without the bonus.

Each file is mounted in `/run/secrets/<name>`, without the `.txt` extension. An entrypoint stops if a secret or a variable is missing or empty.

## Structure

```
.
├── Makefile
├── scripts/                # scripts run by the Makefile
├── secrets/                # password files, ignored by git
└── srcs/
    ├── docker-compose.yml
    ├── .env                # configuration, ignored by git
    ├── .env.example
    ├── shared/
    │   └── helpers.sh      # helpers shared by all the images
    └── requirements/
        └── <service>/      # mariadb, nginx, wordpress, and the bonus services
            ├── Dockerfile
            ├── conf/       # service configuration files
            └── scripts/    # entrypoint, and healthcheck when needed
```

## Build

`make` runs `docker compose -f srcs/docker-compose.yml up -d --build`. Images are tagged `<service>:inception-1.0.0`.

`make bonus` runs the same command with `--profile bonus` and `--force-recreate`. Commands targeting a bonus service also need `--profile bonus`.

Rebuild and restart a single service:

```bash
docker compose -f srcs/docker-compose.yml up -d --build <service>
```

The WordPress image pins its versions with build arguments:

| Argument | Default |
|---|---|
| `ARG_WP_CLI_VERSION` | `2.12.0` |
| `ARG_WORDPRESS_VERSION` | `7.1.5` |

Build with another version:

```bash
docker compose -f srcs/docker-compose.yml build --build-arg ARG_WORDPRESS_VERSION=<version> wordpress
```

The Adminer image pins its version with build arguments:

| Argument | Default |
|---|---|
| `ARG_ADMINER_VERSION` | `6.3.1` |
| `ARG_ADMINER_SHA256SUM` | checksum of `adminer-6.3.1.php` |

Changing the version requires the checksum of the new file.

The ft_shmup image clones and compiles the game from its repository. Docker caches this step: rebuild with `--no-cache` to get the latest version.

`srcs/shared` is an additional build context. A change to `helpers.sh` rebuilds all the images.

### Adding a bonus service

1. Declare the service with `profiles: [bonus]` in `docker-compose.yml`
2. Add its data directory to `BONUS_VOLUMES` in the `Makefile`, if it has a volume

## Startup

Services start in order, each one waiting for the previous one to be healthy: MariaDB, WordPress, then NGINX. A bonus service starts before the services that depend on it.

| Service | Healthcheck |
|---|---|
| MariaDB | `mariadb-admin ping` |
| WordPress | php-fpm listens on port `9000` |
| Nginx | None |
| Redis | authenticated `redis-cli ping` returns `PONG` |
| FTP | None |
| Adminer | php-fpm listens on port `9000` |
| Static site | None |
| ft_shmup | None |

Each entrypoint ends with `exec`. The service runs as PID 1, except FTP and the static site: they run under `docker-init` (`init: true`), because vsftpd and `httpd` ignore `SIGTERM` as PID 1.

`.db_installed` and `.wp_deployed` prevent a second initialization. If a data directory is not empty but has no marker, the entrypoint stops. Run `make fclean` to start from a clean state.

### MariaDB

1. Reads the secrets and variables
2. Initializes the data directory with `mariadb-install-db` if `.db_installed` is missing
3. Creates the database and the user, and applies the passwords. This step runs at every start
4. Starts `mariadbd`

### WordPress

1. Reads the secrets and variables
2. Gives back to `wordpress` the files that do not belong to it. This step runs at every start
3. Copies the WordPress files into the volume if `.wp_deployed` is missing
4. Creates `wp-config.php` if missing, then sets the database password. This step runs at every start
5. Writes the Redis settings, with the object cache disabled if Redis is not reachable. This step runs at every start
6. Installs the site and creates the author account if missing
7. Enables the Redis object cache if Redis is reachable
8. Starts php-fpm, whose workers run as `wordpress`

Steps 3 to 7 run as `wordpress` with `su-exec`.

### NGINX

1. Generates a self-signed certificate if missing
2. Creates the Adminer authentication file with bcrypt if the `adminer` hostname resolves. This step runs at every start
3. Writes `DOMAIN_NAME` into the server configuration
4. Starts NGINX

### Redis

1. Reads the secrets
2. Generates the configuration from the template and the secrets. This step runs at every start
3. Starts `redis-server`

### FTP

1. Reads the secrets and variables
2. Looks up the account that has `WWW_UID`: creates it if it does not exist, recreates it if its name is not `FTP_USER_NAME`
3. Applies the password
4. Writes the account to the vsftpd user list
5. Starts vsftpd

Steps 2 to 4 run at every start.

Passive transfers use the ports `19100` to `19110`, published with the command port `2000`.

### Adminer

1. Starts php-fpm

NGINX sends every request under `/adminer/` to `/var/www/html/adminer.php` in the `adminer` container.

### Static site

1. Starts `httpd` as `nobody` on port `8080`

NGINX forwards `/site/<path>` to the `site` container as `/<path>`.

### ft_shmup

1. Reads the secret and the variable
2. Looks up the account that has UID `1000`: creates it if it does not exist, recreates it if its name is not `SSH_USER_NAME`
3. Applies the password
4. Starts sshd

Steps 2 and 3 run at every start.

## Containers

Follow the logs of a single service:

```bash
docker compose -f srcs/docker-compose.yml logs -f <service>
```

Open a shell in a container:

```bash
docker exec -it <container> sh
```

Restart a service without rebuilding it:

```bash
docker compose -f srcs/docker-compose.yml restart <service>
```

Connect to the database as root (the password is prompted):

```bash
docker exec -it mariadb mariadb -u root -p
```

Connect to Redis (the password is read from the secret, not passed on the command line):

```bash
docker exec -it redis sh -c 'REDISCLI_AUTH=$(cat /run/secrets/redis_pass) redis-cli'
```

## Data

| Volume | Container path | Host path |
|---|---|---|
| `inception_mariadb_data` | `/var/lib/mysql` | `~/data/mariadb` |
| `inception_wordpress_data` | `/var/www/html` | `~/data/wordpress` |

NGINX mounts `inception_wordpress_data` read-only. FTP mounts it in `/data`.

List and inspect the volumes:

```bash
docker volume ls
```

```bash
docker volume inspect inception_mariadb_data
```

| | `make down` | `make fclean` |
|---|---|---|
| Containers and networks | removed | removed |
| Images | kept | removed |
| Volumes and `~/data` | kept | removed |

The TLS certificate is stored in the NGINX container, not in a volume. It is generated again each time the container is created.
