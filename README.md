_This project has been created as part of the 42 curriculum by nlallema._

# Inception

Inception is a project that uses Docker containers built from custom images to set up several services. These services communicate with each other through a dedicated network and expose entry points to interact with them from outside the containers.

## Table of contents

- [Description](#description)
  - [Design choices](#design-choices)
  - [Virtual Machines vs Docker](#virtual-machines-vs-docker)
  - [Secrets vs Environment Variables](#secrets-vs-environment-variables)
  - [Docker Network vs Host Network](#docker-network-vs-host-network)
  - [Docker Volumes vs Bind Mounts](#docker-volumes-vs-bind-mounts)
- [Instructions](#instructions)
- [Resources](#resources)
  - [Links](#links)
  - [AI usage](#ai-usage)

## Description

### Design choices

#### Networks

Bridge networks:
- `www` connects NGINX and the services it serves (WordPress, web bonus services)
- `backend` connects WordPress and the internal services (MariaDB, bonus services). It is `internal: true`: MariaDB has no access to the outside
- `ftp` only contains the FTP service
- `ftshump` only contains the ft_shmup service

The goal is to limit what each service can reach. WordPress and Adminer are the only services on `backend` with another network. The services publishing a port cannot reach the backend services.

#### Shared build context

A Docker build cannot copy files outside its build context. `srcs/shared` is declared as an additional build context named `shared`. Each image keeps its own context and copies `helpers.sh` (secret and variable reading, input validation, account setup) with `COPY --from=shared`, without duplicating the file.

#### Configuration

Each container only receives the values it uses.
- Passwords are Docker secrets, mounted as files in `/run/secrets/` inside the containers that need them. They do not appear in `docker inspect` or in the images
- Other values come from `.env` and are listed per service in `environment:`, instead of loading the whole file with `env_file:`

#### WWW ownership

The website files belong to a dedicated UID (`WWW_UID`). Only the services that write to the site use it.
- The volume stores numbers, not names. `WWW_UID` is defined once in `.env` and passed as a build argument, used as both UID and GID
- Each image maps this UID to its own account name. Permissions only depend on the number
- WP-CLI runs with this UID through `su-exec`. Files are created with the right owner, and plugin code never runs as root
- At every start, the entrypoint gives back to this UID the files that do not belong to it

#### Startup order

`depends_on` alone only waits for a container to start, not for its service to be ready. Each service with a healthcheck is used with `condition: service_healthy`:
- WordPress waits until the MariaDB server responds (`mariadb-admin ping`), since it needs the database to install the site
- NGINX waits until php-fpm listens on port `9000`. The WordPress entrypoint starts php-fpm only after the installation
- With the bonus, WordPress also waits for Redis to answer an authenticated `PING`
- With the bonus, NGINX also waits for Adminer to listen on port `9000`

#### Bonus services

Bonus services use the Compose profile `bonus`. The goal is to keep the mandatory part unchanged and runnable on its own.
- `make` starts the mandatory part only. `make bonus` enables the profile
- `make bonus` recreates all the containers. The entrypoints run again and configure the bonus services
- A mandatory service that uses a bonus service still starts without it

For Redis:
- WordPress depends on Redis with `required: false`
- `WP_REDIS_DISABLED` is true when the `redis` hostname does not resolve. WordPress then ignores the object cache instead of failing
- Redis is an in-memory cache
- `maxmemory` with `allkeys-lru` evicts the least recently used keys when the limit is reached

For FTP:
- The FTP account uses `WWW_UID`: files sent by FTP and by WordPress have the same owner
- vsftpd runs with `init: true`: `docker-init` forwards the stop signal to it

For Adminer:
- NGINX serves it under `/adminer/` on port `443`, behind an HTTP basic authentication: the stack keeps a single HTTPS entry point
- NGINX resolves `adminer` at request time through the Docker DNS, and creates the authentication file only when Adminer runs. Without the bonus, NGINX starts and `/adminer/` refuses every request

For the static site:
- A Game of Life written in HTML, CSS and JavaScript, served by the BusyBox HTTP server (`httpd`) as `nobody`
- NGINX forwards `/site/` to it on port `443` and resolves `site` at request time through the Docker DNS. Without the bonus, `/site/` answers `502`
- `httpd` runs with `init: true`: `docker-init` forwards the stop signal to it

For ft_shmup:
- A terminal shoot 'em up (ncurses), played over SSH on port `4242`
- sshd only accepts password authentication: the account is configured like the other ones, from `.env` and a secret

### Virtual Machines vs Docker

VMs (Virtual Machines) use hypervisors to simulate the components of a computer, which allows running an OS with its own kernel on the same system.

Containers do not simulate anything: they directly share the host's kernel, but restrict what they can use through kernel mechanisms:
- `namespaces`: isolate the view of resources for the process
- `cgroups`: limit the use of system resources

A container is lighter and starts faster than a VM.

### Secrets vs Environment Variables

Environment variables pass non-sensitive configuration to the build and runtime stages. They are not suitable for sensitive data, because their values can be read with `docker inspect` and get frozen in the image if they are used during the build.

Secrets are files mounted in `/run/secrets/<name>` when the container runs. They carry information that must not be exposed, for example in logs or through commands such as `docker inspect`.

### Docker Network vs Host Network

The host network (driver `host`) shares the host's network stack (interfaces, routing table, ports, ...). This can cause conflicts if ports are already in use, and it does not isolate the containers behind a network of their own.

With a Docker network (driver `bridge`), a virtual switch is created, and each container has its own network stack and its own communication channel (`veth`) to this virtual bridge. By default, Docker lets containers communicate with the outside (through `NAT`), but elements outside the network cannot reach the containers directly unless ports are published.

Docker has its own DNS system (via `dockerd`) that resolves a service name to its IP address.

### Docker Volumes vs Bind Mounts

Docker volumes are named objects created and managed by Docker.

Bind mounts are mount points from the container to the host system. They depend on the user's filesystem and are more likely to cause problems with missing paths or permissions.

| | Volume | Bind mount | This project (named volume + `o: bind`) |
|---|---|---|---|
| Persistent | yes | yes | yes |
| Location | managed by Docker (`/var/lib/docker/volumes` by default) | path chosen on the host | `~/data/<service>` |
| Removable by Docker | yes (`docker volume rm`, `down -v`) | no, files stay on the host | only the volume object, files stay in `~/data` |

The subject requires named volumes with their data in `~/data`. The volumes use the `local` driver with `o: bind`: they appear in `docker volume ls`, but their data lives on the host. `make` creates the directory and `make fclean` removes it.

## Instructions

- For daily use, see [USER_DOC.md](USER_DOC.md)
- For development details, see [DEV_DOC.md](DEV_DOC.md)

### Requirements

- Docker with the Compose plugin (`docker compose`)
- `make`
- `sudo` rights, to edit `/etc/hosts`

### Configuration

Copy the example file and fill in the values:

```bash
cp srcs/.env.example srcs/.env
```

Create one file per password in `secrets/`. Each file must contain a non-empty value:

```bash
# Requires openssl
mkdir -p secrets
for s in mariadb_root_pass mariadb_user_pass wp_admin_pass wp_user_pass redis_pass ftp_user_pass adminer_user_pass ssh_user_pass; do
	openssl rand -hex 16 > secrets/$s.txt
done
```

`srcs/.env` and `secrets/` are ignored by git.

Add the domain to `/etc/hosts`, once `srcs/.env` is filled in:

```bash
INCEPTION_DOMAIN_NAME=$(grep '^DOMAIN_NAME=' srcs/.env | awk -F'=' '{ print $2 }')
echo "127.0.0.1 $INCEPTION_DOMAIN_NAME" | sudo tee -a /etc/hosts
```

### Run

```bash
make
```

`make` creates `~/data/mariadb` and `~/data/wordpress`, builds the images and starts the containers. The site is then available at `https://<DOMAIN_NAME>`, and the admin panel at `https://<DOMAIN_NAME>/wp-admin`. The browser shows a warning because the certificate is self-signed.

Start the stack with the bonus services:

```bash
make bonus
```

Play ft_shmup:

```bash
TERM=xterm-256color ssh -p 4242 <SSH_USER_NAME>@<DOMAIN_NAME>
```

### Makefile targets

| Target | Action |
|---|---|
| `all`, `up` | Create the data directories, build and start the containers |
| `bonus` | Create the data directories, build and recreate all the containers, bonus services included |
| `down`, `clean` | Stop and remove the containers and networks |
| `ps` | List the containers |
| `logs` | Follow the logs |
| `info` | Show a detailed state of the stack |
| `fclean` | Remove the containers, networks, volumes and images, then delete `~/data` with a temporary container |
| `re` | `fclean` then `all` |

The files in `~/data` belong to the containers' users. `make fclean` deletes them from a temporary container.

## Resources

### Links

#### Nginx

- https://nginx.org/en/docs/beginners_guide.html
- https://wiki.alpinelinux.org/wiki/Nginx
- https://github.com/nginx/docker-nginx
- https://docs.nginx.com/nginx/admin-guide/web-server/reverse-proxy/

#### MariaDB

- https://mariadb.com/docs/server/clients-and-utilities/deployment-tools/mariadb-install-db

#### PHP-FPM

- https://www.php.net/manual/en/install.fpm.configuration.php

#### WordPress

- https://make.wordpress.org/cli/handbook/guides/installing/

#### Docker

- https://docs.docker.com/compose/gettingstarted/
- https://docs.docker.com/learn/content/what-is-a-container/
- https://docs.docker.com/reference/cli/docker/container/run/#pid
- https://docs.docker.com/engine/network/drivers/bridge/
- https://docs.docker.com/engine/network/#dns-services

#### Redis

- https://oneuptime.com/blog/post/2026-03-31-redis-custom-docker-image/view
- https://github.com/rhubarbgroup/redis-cache
- https://redis.io/docs/latest/develop/tools/cli/#host-port-password-and-database

#### Adminer

- https://www.adminer.org/
- https://hub.docker.com/r/hardware/adminer/dockerfile

### AI usage

AI was used to:
- find documentation
- review the README structure against the subject
- check the technical accuracy of the comparisons
- draft the "Design choices" and "Instructions" sections
- draft USER_DOC.md and DEV_DOC.md
- check the code for potential errors
- help refactor the code

Each output was reviewed and corrected before being kept.
