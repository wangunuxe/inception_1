#!/bin/bash
set -euo pipefail

# The subject explicitly forbids an admin login containing admin/Admin
# or administrator/Administrator - fail fast instead of silently
# creating a non-compliant WordPress install.
shopt -s nocasematch
if [[ "${WP_ADMIN_USER}" == *admin* ]]; then
    echo "ERROR: WP_ADMIN_USER '${WP_ADMIN_USER}' must not contain admin/administrator" >&2
    exit 1
fi
shopt -u nocasematch

DB_PASSWORD="$(cat "$MYSQL_PASSWORD_FILE")"
WP_ADMIN_PASSWORD="$(cat "$WP_ADMIN_PASSWORD_FILE")"
WP_USER_PASSWORD="$(cat "$WP_USER_PASSWORD_FILE")"

cd /var/www/wordpress

until mysqladmin ping -h "${MYSQL_HOST}" -u "${MYSQL_USER}" -p"${DB_PASSWORD}" --silent 2>/dev/null; do
    sleep 1
done

if [ ! -f wp-config.php ]; then
    wp config create \
        --dbname="${MYSQL_DATABASE}" \
        --dbuser="${MYSQL_USER}" \
        --dbpass="${DB_PASSWORD}" \
        --dbhost="${MYSQL_HOST}" \
        --allow-root

    wp core install \
        --url="https://${DOMAIN_NAME}" \
        --title="${WP_TITLE}" \
        --admin_user="${WP_ADMIN_USER}" \
        --admin_password="${WP_ADMIN_PASSWORD}" \
        --admin_email="${WP_ADMIN_EMAIL}" \
        --skip-email \
        --allow-root

    # Second, non-administrator WordPress user required by the subject.
    wp user create "${WP_USER}" "${WP_USER_EMAIL}" \
        --role=author \
        --user_pass="${WP_USER_PASSWORD}" \
        --allow-root

    chown -R www-data:www-data /var/www/wordpress
fi

exec /usr/sbin/php-fpm8.2 -F
