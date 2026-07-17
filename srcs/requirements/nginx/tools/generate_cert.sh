#!/bin/bash
set -euo pipefail

CERT_DIR=/etc/nginx/ssl

if [ ! -f "${CERT_DIR}/inception.crt" ]; then
    mkdir -p "${CERT_DIR}"
    openssl req -x509 -nodes -days 365 \
        -newkey rsa:2048 \
        -keyout "${CERT_DIR}/inception.key" \
        -out "${CERT_DIR}/inception.crt" \
        -subj "/C=FR/O=42/CN=${DOMAIN_NAME}"
fi

# Only substitute $DOMAIN_NAME - leave nginx's own $uri/$args/etc. alone,
# otherwise envsubst would blank them out too since they look the same.
envsubst '${DOMAIN_NAME}' < /etc/nginx/nginx.conf.template > /etc/nginx/nginx.conf

exec "$@"
