FROM caddy:2-alpine
COPY Caddyfile /etc/caddy/Caddyfile
# Landing page + app icons served at the apex (see the `root * /srv/site` block)
COPY site /srv/site
