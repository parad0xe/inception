# User documentation

This document explains how to use the Inception stack. For the initial setup, see the [Instructions](README.md#instructions) section of the README.


## Table of contents

- [Overview](#overview)
- [Usage](#usage)
- [Access](#access)
- [Credentials](#credentials)
  - [Location](#location)
  - [Update](#update)
- [Status](#status)


## Overview

The stack runs three mandatory services:

| Service | Role | Reachable from |
|---|---|---|
| NGINX | HTTPS entry point (port `443`) | outside |
| WordPress | website, served by php-fpm | NGINX only |
| MariaDB | database | WordPress, Redis (bonus) |

`make bonus` adds the bonus services:

| Service | Role | Reachable from |
|---|---|---|
| Redis | object cache for WordPress | WordPress, MariaDB |


## Usage

Start the stack:

```bash
make
```

`make` creates `~/data/mariadb` and `~/data/wordpress`, builds the images and starts the containers in the background.

On the first start, the containers initialize the data:
- MariaDB creates the database and its user
- WordPress copies its files into the volume, installs the site and creates the administrator and author accounts

The next starts reuse this data.

Start the stack with the bonus services:

```bash
make bonus
```

`make bonus` recreates all the containers. To go back to the mandatory part, run `make down`, then `make`.

Stop the stack:

```bash
make down
```

`make down` removes the containers and the networks. The images, the volumes and the data in `~/data` are kept.

Remove the containers, the networks, the volumes, the images and `~/data`:

```bash
make fclean
```

> The database and the website files are lost. This cannot be undone.


## Access

| Page | URL |
|---|---|
| Website | `https://<DOMAIN_NAME>` |
| Admin panel | `https://<DOMAIN_NAME>/wp-admin` |

The site is only served over HTTPS. The browser shows a warning because the certificate is self-signed: accept it to continue.


## Credentials


### Location

| Account | Username | Password |
|---|---|---|
| WordPress administrator | `WP_ADMIN_NAME` in `srcs/.env` | `secrets/wp_admin_pass.txt` |
| WordPress author | `WP_USER_NAME` in `srcs/.env` | `secrets/wp_user_pass.txt` |
| MariaDB user | `MARIADB_USER_NAME` in `srcs/.env` | `secrets/mariadb_user_pass.txt` |
| MariaDB root | `root` | `secrets/mariadb_root_pass.txt` |
| Redis (bonus) | `default` | `secrets/redis_pass.txt` |

MariaDB root can only connect from inside the `mariadb` container.


### Update

Usernames are set at the first start. Changing them in `srcs/.env` afterwards does not rename the accounts.


#### WordPress passwords

The secret files are only read at installation. Change a password from the admin panel, or with WP-CLI, which prompts for it:

```bash
docker exec -it wordpress wp --allow-root user update <username> --prompt=user_pass
```


#### MariaDB passwords

Edit the secret file, then restart the stack:

```bash
make down
```

```bash
make
```


#### Redis password

Edit `secrets/redis_pass.txt`, then restart the stack:

```bash
make down
```

```bash
make bonus
```


## Status

List the containers and their state:

```bash
make ps
```

MariaDB and WordPress show `healthy` once ready. NGINX has no healthcheck and only shows `Up`.

Show the users, the connectivity between services, the networks and the volumes:

```bash
make info
```

Follow the logs of all services:

```bash
make logs
```
