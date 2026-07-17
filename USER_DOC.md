# User Documentation

This document is for anyone who wants to use or administer the running
Inception stack, without needing to touch Docker internals.

## What services does the stack provide?

| Service | What it does |
|---|---|
| NGINX | The only door into the stack. Serves the site over HTTPS (port 443) and forwards PHP requests to WordPress. |
| WordPress | The website/blog itself, including its admin panel. |
| MariaDB | Stores all WordPress content (posts, pages, users, settings). Not reachable from outside the stack. |

You never talk to WordPress or MariaDB directly — everything goes through
NGINX at `https://jili.42.fr`.

## Starting and stopping the project

Run these from the repository root (where the `Makefile` lives):

| Action | Command |
|---|---|
| Start everything (build if needed) | `make` or `make up` |
| Stop containers (keep data) | `make stop` |
| Resume stopped containers | `make start` |
| Stop and remove containers | `make down` |
| Restart from scratch | `make restart` |
| Wipe containers, images, **and data** | `make fclean` |

Data (the database and the WordPress site files) survives `make down` and
`make stop` — it only disappears if you run `make fclean`, which
intentionally deletes `/home/jili/data`.

## Accessing the website and the administration panel

- Website: **https://jili.42.fr**
- Admin panel: **https://jili.42.fr/wp-admin**

Because the TLS certificate is self-signed (there is no public certificate
authority for a `.42.fr` domain), your browser will show a security
warning the first time — this is expected; accept/continue to proceed.

If `jili.42.fr` doesn't resolve, add it to your local hosts file pointing
at the VM's IP address (e.g. on Linux/macOS, add a line to `/etc/hosts`:
`<vm-ip>  jili.42.fr`).

## Locating and managing credentials

All passwords live as plain-text files in the `secrets/` folder at the
repository root (never committed to git):

| File | What it's for |
|---|---|
| `secrets/db_root_password.txt` | MariaDB `root` password |
| `secrets/db_password.txt` | Password for the WordPress database user |
| `secrets/wp_admin_password.txt` | Password for the WordPress administrator account |
| `secrets/wp_user_password.txt` | Password for the second (non-admin) WordPress account |

Usernames themselves (not secret) are in `srcs/.env`: `WP_ADMIN_USER` and
`WP_USER`.

To change a password: stop the stack (`make down`), edit the relevant
`secrets/*.txt` file, delete the corresponding data volume so the
container reinitializes with the new value (see `DEV_DOC.md` for volume
commands), then `make up` again. Simply editing the secret file without
resetting the volume will **not** change an already-created account's
password, since the database/WordPress install only runs its setup once.

## Checking that services are running correctly

From the repository root:

```sh
make ps
```

All three containers (`mariadb`, `wordpress`, `nginx`) should show `Up`.
If one keeps restarting, check its logs:

```sh
docker logs mariadb
docker logs wordpress
docker logs nginx
```

A quick end-to-end check that the whole chain (NGINX → WordPress →
MariaDB) works:

```sh
curl -Ik https://jili.42.fr/
```

A response starting with `HTTP/1.1 200` (or `HTTP/2 200`) means the site is
being served correctly.
