# Debian 12 "bookworm" - penultimate stable Debian release
FROM debian:12

RUN apt-get update && apt-get install -y --no-install-recommends \
        mariadb-server \
        mariadb-client \
    && rm -rf /var/lib/apt/lists/*

COPY conf/my.cnf /etc/mysql/mariadb.conf.d/50-server.cnf
COPY tools/init_db.sh /usr/local/bin/init_db.sh

# Debian's mariadb-server postinst already ran mariadb-install-db during
# apt-get install above. Wipe it so the image's /var/lib/mysql is empty -
# otherwise Docker seeds the named volume from these files on first mount
# and our own init_db.sh (which only initializes when the dir is empty)
# never gets to run, leaving the wordpress DB/user uncreated.
RUN chmod +x /usr/local/bin/init_db.sh \
    && rm -rf /var/lib/mysql/* \
    && mkdir -p /run/mysqld \
    && chown -R mysql:mysql /run/mysqld /var/lib/mysql

EXPOSE 3306

ENTRYPOINT ["/usr/local/bin/init_db.sh"]
