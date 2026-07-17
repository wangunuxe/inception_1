# Developer Documentation

This document is for anyone setting up, building, or modifying the
Inception project.

## Setting up the environment from scratch

### Prerequisites

- A Linux virtual machine (this project must run inside one, per the
  subject).
- Docker Engine + the Docker Compose plugin (`docker compose version`
  should work).
- `make`.
- `jili.42.fr` resolving to the VM's IP for anyone browsing to the site
  (an `/etc/hosts` entry on the client machine is enough — no real DNS
  needed).

### Configuration files

| File | Purpose | Committed to git? |
|---|---|---|
| `srcs/.env` | Non-secret config: domain name, DB name/user, WordPress usernames/emails/title, host login | Yes |
| `secrets/db_root_password.txt` | MariaDB root password | **No** (gitignored) |
| `secrets/db_password.txt` | WordPress DB user password | **No** (gitignored) |
| `secrets/wp_admin_password.txt` | WordPress admin password | **No** (gitignored) |
| `secrets/wp_user_password.txt` | WordPress second-user password | **No** (gitignored) |

On a fresh clone, `secrets/` won't exist (it's gitignored) — create it and
populate the four files above before the first `make up`, e.g.:

```sh
mkdir -p secrets
openssl rand -base64 24 | tr -d '\n' > secrets/db_root_password.txt
openssl rand -base64 24 | tr -d '\n' > secrets/db_password.txt
openssl rand -base64 24 | tr -d '\n' > secrets/wp_admin_password.txt
openssl rand -base64 24 | tr -d '\n' > secrets/wp_user_password.txt
```

`WP_ADMIN_USER` in `.env` must not contain `admin`/`administrator` (case
insensitive) — `srcs/requirements/wordpress/tools/setup_wordpress.sh`
refuses to start if it does, per the subject's requirement.

## Building and launching

Everything goes through the root `Makefile`, which wraps
`docker compose -f srcs/docker-compose.yml`:

```sh
make            # = make up: create host data dirs, build images, start stack
make down       # stop and remove containers (data volumes untouched)
make stop       # stop containers without removing them
make start      # resume previously stopped containers
make restart    # down + up
make logs       # follow logs of all three services
make ps         # container status
make clean      # down + docker system prune
make fclean     # clean + remove named volumes + delete /home/jili/data
make re         # fclean + all
```

Each service has its own Dockerfile under
`srcs/requirements/<service>/Dockerfile`, built from `debian:12`. Compose
builds all three with `docker compose build` (which `make up` calls via
`--build`); rebuilding a single service directly is also possible:

```sh
docker compose -f srcs/docker-compose.yml build wordpress
```

## Managing containers and volumes directly

```sh
docker compose -f srcs/docker-compose.yml ps                 # status
docker compose -f srcs/docker-compose.yml logs -f <service>   # one service's logs
docker compose -f srcs/docker-compose.yml exec <service> sh   # shell into a container
docker volume ls                                              # db_data, wp_data
docker volume inspect db_data                                 # see mountpoint/labels
```

To force a service to fully reinitialize (e.g. after changing a password
in `secrets/`), remove its volume so the entrypoint script's first-boot
logic runs again:

```sh
docker compose -f srcs/docker-compose.yml down
docker volume rm db_data      # or wp_data
make up
```

## Where data is stored and how it persists

The two named volumes are declared in `srcs/docker-compose.yml` using the
`local` driver with `o: bind`, pointing at fixed host paths:

- `db_data` → `/home/jili/data/db` → mounted at `/var/lib/mysql` in the
  `mariadb` container.
- `wp_data` → `/home/jili/data/wordpress` → mounted at
  `/var/www/wordpress` in both the `wordpress` container (read-write) and
  the `nginx` container (read-only, so it can serve static files directly).

Because these are bind-backed named volumes rather than data living inside
a container's writable layer, the data survives `docker compose down`,
container recreation, and image rebuilds — it's only deleted by explicitly
removing the volume (`docker volume rm`) or by `make fclean`, which does
both that and a `rm -rf` of the host directory.

`make up` (via its `data_dirs` prerequisite) creates
`/home/jili/data/{db,wordpress}` on the host before starting Compose,
since the `local` driver's bind option requires the target directory to
already exist.
