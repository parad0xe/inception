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
| MariaDB | database | WordPress, bonus services on backend |

`make bonus` adds the bonus services:

| Service | Role | Reachable from |
|---|---|---|
| Redis | object cache for WordPress | WordPress, MariaDB |
| FTP | access to the website files (port `2000`) | outside |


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

> All the data in `~/data` is lost. This cannot be undone.


## Access

| Page | URL |
|---|---|
| Website | `https://<DOMAIN_NAME>` |
| Admin panel | `https://<DOMAIN_NAME>/wp-admin` |
| FTP (bonus) | `ftp://<DOMAIN_NAME>:2000` |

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
| FTP (bonus) | `FTP_USER_NAME` in `srcs/.env` | `secrets/ftp_user_pass.txt` |

MariaDB root can only connect from inside the `mariadb` container.


### Update

WordPress and MariaDB usernames are set at the first start. Changing them in `srcs/.env` afterwards does not rename the accounts. The FTP account follows `srcs/.env` at every start.


#### WordPress passwords

The secret files are only read at installation. Change a password from the admin panel, or with WP-CLI, which prompts for it:

```bash
docker exec -it -u wordpress wordpress wp user update <username> --prompt=user_pass
```


#### Other passwords

Edit the secret file, then restart the stack:

```bash
make down
```

```bash
make
```

Use `make bonus` instead of `make` when bonus services are used.


## Status

List the containers and their state:

```bash
make ps
```

Services with a healthcheck show `healthy` once ready. The others only show `Up`.

Show a detailed state of the stack:

```bash
make info
```

Follow the logs of all services:

```bash
make logs
```
