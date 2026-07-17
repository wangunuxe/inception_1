# Debian 12 "bookworm" - penultimate stable Debian release (ships PHP 8.2)
FROM debian:12

RUN apt-get update && apt-get install -y --no-install-recommends \
        php8.2-fpm \
        php8.2-mysql \
        php8.2-cli \
        php8.2-curl \
        php8.2-gd \
        php8.2-mbstring \
        php8.2-xml \
        php8.2-zip \
        curl \
        unzip \
        mariadb-client \
        ca-certificates \
    && rm -rf /var/lib/apt/lists/*

RUN curl -sSL -o /usr/local/bin/wp \
        https://raw.githubusercontent.com/wp-cli/builds/gh-pages/phar/wp-cli.phar \
    && chmod +x /usr/local/bin/wp

COPY conf/www.conf /etc/php/8.2/fpm/pool.d/www.conf
COPY tools/setup_wordpress.sh /usr/local/bin/setup_wordpress.sh
RUN chmod +x /usr/local/bin/setup_wordpress.sh

RUN mkdir -p /var/www/wordpress /run/php \
    && chown -R www-data:www-data /var/www/wordpress /run/php

# Bake WordPress core into the image so the named volume gets seeded
# with it on first mount, and no internet access is needed at runtime.
RUN wp core download --allow-root --path=/var/www/wordpress \
    && chown -R www-data:www-data /var/www/wordpress

WORKDIR /var/www/wordpress

EXPOSE 9000

ENTRYPOINT ["/usr/local/bin/setup_wordpress.sh"]
