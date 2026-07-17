*This project has been created as part of the 42 curriculum by jili.*

# Inception

## Description

Inception is a system administration project that builds a small, self-hosted
web infrastructure entirely out of Docker containers you write yourself. It
consists of three custom-built images, each running a single service:

- **NGINX** — the only entry point into the infrastructure, terminating
  TLS (v1.2/v1.3 only) on port 443.
- **WordPress + php-fpm** — the CMS application logic, with no web server
  of its own.
- **MariaDB** — the database backing WordPress, with no web server either.

The three containers are orchestrated with Docker Compose, connected through
a dedicated bridge network, and persist their data in two named Docker
volumes (database files and WordPress files) bind-mounted under
`/home/jili/data` on the host. The whole stack is reachable at
`https://jili.42.fr`.

## Instructions

### Prerequisites

- A Linux virtual machine with Docker Engine and the Docker Compose plugin
  installed.
- `jili.42.fr` resolving to the VM's local IP (e.g. via an entry in
  `/etc/hosts` on the machine you browse from).

### Build and run

```sh
git clone <this-repo-url>
cd inception
make
```

`make` creates the host data directories, builds the three images, and
starts the stack in the background. See [DEV_DOC.md](DEV_DOC.md) for the
full command reference and [USER_DOC.md](USER_DOC.md) for day-to-day usage
(starting/stopping, accessing the site, checking service health).

### Access

- Website: `https://jili.42.fr`
- WordPress admin panel: `https://jili.42.fr/wp-admin`

## Resources

- [Docker documentation](https://docs.docker.com/)
- [Docker Compose file reference](https://docs.docker.com/reference/compose-file/)
- [Dockerfile best practices](https://docs.docker.com/build/building/best-practices/)
- [MariaDB Docker deployment notes](https://mariadb.com/kb/en/installing-mariadb-deb-files/)
- [WP-CLI documentation](https://wp-cli.org/)
- [NGINX + php-fpm configuration guide](https://nginx.org/en/docs/)
- [About PID 1 and process signal handling in containers](https://github.com/krallin/tini#why-tini)

### AI usage

An AI assistant (Claude, via Claude Code) was used throughout this project as
a pair-programming tool, not as a black box that produced a finished
project blindly:

- **Scaffolding**: generating the initial skeleton for each Dockerfile,
  the `docker-compose.yml`, the Makefile, and the entrypoint shell scripts,
  based on the requirements read directly from the subject.
- **Debugging**: diagnosing a real bug found while testing the stack — the
  Debian `mariadb-server` package initializes `/var/lib/mysql` during
  `apt-get install`, which meant the named volume was being pre-seeded with
  that image-baked data on first mount, so the custom `init_db.sh`
  first-boot check (`[ ! -d /var/lib/mysql/mysql ]`) never triggered and the
  WordPress database user was never created. The fix (wiping
  `/var/lib/mysql` at the end of the Dockerfile's `RUN` layer) was found by
  inspecting the running containers' logs, `mysql.user` table, and image
  contents directly, and applied and re-verified afterward.
- **End-to-end verification**: the AI actually built the three images and
  ran the stack locally (`docker compose up`), curling the site over
  TLS 1.3 (success) and TLS 1.1 (correctly rejected), and listing the two
  WordPress database users to confirm the setup matched the subject's
  requirements, before handing the result back for review.
- **Documentation drafting**: an initial draft of this README and of
  `USER_DOC.md` / `DEV_DOC.md`.

Every generated file was reviewed against the subject line by line rather
than accepted as-is, and the design choices below reflect that review.

## Project description

### Docker usage and project sources

Each service under `srcs/requirements/` (`mariadb`, `nginx`, `wordpress`)
has its own Dockerfile, built from `debian:12` (the penultimate stable
Debian release), its own configuration under `conf/`, and its own
entrypoint script under `tools/` that performs first-boot setup before
`exec`-ing the real foreground process (`mariadbd`, `php-fpm8.2 -F`, or
`nginx -g "daemon off;"`), so that process becomes PID 1 and receives
signals directly instead of being hidden behind a wrapper.

Design choices:
- WordPress core is downloaded at **build time** into the image, so the
  named volume is seeded with it on first mount and the container doesn't
  need internet access at runtime — only a reachable database.
- `nginx.conf` is templated (`nginx.conf.template` + `envsubst`) so the
  domain name comes from `.env` instead of being hardcoded.
- A self-signed certificate is generated once per container lifetime (only
  if missing) rather than baked into the image, so it isn't tied to a
  specific build.

### Virtual Machines vs Docker

A VM virtualizes an entire machine, including its own kernel, which makes
it heavier to boot and to duplicate for every service. Docker containers
share the host kernel and only isolate the process/filesystem/network
namespace, so starting three of them (NGINX, WordPress, MariaDB) is cheap
in both boot time and disk/memory footprint. The trade-off is a smaller
isolation boundary: a kernel-level exploit affects every container on the
host, whereas a VM escape is much harder. This project uses one VM as the
outer boundary (required by the subject) and Docker inside it for
per-service isolation and reproducibility.

### Secrets vs Environment Variables

Both end up readable by the process that needs them, but they differ in
where they're exposed. Environment variables set via `environment:` or
`env_file:` in `docker-compose.yml` are visible to anyone who can run
`docker inspect` on the container, and can leak into logs or crash dumps.
Docker secrets are files mounted read-only at `/run/secrets/<name>`, kept
out of `docker inspect` output, and never touch the image layers, so a
password never ends up baked into a build cache. Here, non-sensitive
configuration (domain name, database name, usernames) is passed as
environment variables via `.env`; every password
(`db_password.txt`, `db_root_password.txt`, `wp_admin_password.txt`,
`wp_user_password.txt`) is a Docker secret read at container start and
never appears in `.env`, in a Dockerfile, or in git history (`secrets/` is
gitignored).

### Docker Network vs Host Network

`network: host` makes a container share the host's network namespace
directly — no isolation, and every port it opens is exposed on the host
without going through Docker's NAT/proxy layer. It's forbidden by the
subject, and for good reason: it would let WordPress or MariaDB bind
directly to host ports, bypassing NGINX as the single entry point. This
project instead defines a dedicated bridge network (`inception`) in
`docker-compose.yml`: containers reach each other by service name
(`wordpress:9000`, `mariadb:3306`) over an internal virtual network, and
only NGINX's port 443 is published to the host.

### Docker Volumes vs Bind Mounts

A bind mount points a container path directly at an arbitrary host path
that already exists and is managed outside Docker. A named volume is
created and tracked by Docker itself (`docker volume ls`), with its
lifecycle independent of any specific container, and it doesn't require the
target directory to pre-exist in the way a naive bind mount does. The
subject requires named volumes specifically, backed by
`/home/jili/data/{db,wordpress}` via the `local` driver's `bind` option —
this gets the operational benefits of a named volume (managed by Docker,
inspectable, portable across container recreations) while still landing
the actual bytes at a predictable, known host path for backup or
inspection purposes.
