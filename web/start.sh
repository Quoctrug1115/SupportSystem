#!/bin/sh
# Starts the web server of the container. Before that, it makes the certificate for https if there is none yet or if
# it ends within 30 days. Every computer makes its own and keeps it in a Docker volume, so the private key is in
# neither the project nor the image.
set -eu
private=/certs/private
public=/certs/public # Caddy sends these files to everyone

if ! openssl x509 -checkend $((30 * 24 * 3600)) -noout -in $public/certificate.crt > /dev/null 2>&1; then
	mkdir -p $private $public
	chmod 700 $private
	openssl req -x509 -newkey ec -pkeyopt ec_paramgen_curve:P-256 -noenc -days 365 -subj "/CN=MessageSafe" \
		-addext "subjectAltName=DNS:localhost,IP:127.0.0.1,IP:::1,IP:10.0.2.2" \
		-addext "basicConstraints=critical,CA:FALSE" -addext "extendedKeyUsage=serverAuth" \
		-keyout $private/certificate.key -out $private/new.crt 2> /dev/null
	code=$(openssl x509 -in $private/new.crt -noout -fingerprint -sha256 | cut -d = -f 2 | tr -d :)
	echo "{\"sha256\": \"$code\"}" > $public/certificate.json # shown on the Privacy page, compared with the Android app
	mv $private/new.crt $public/certificate.crt
fi

exec caddy run --config /etc/caddy/Caddyfile
