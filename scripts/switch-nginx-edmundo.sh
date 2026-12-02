#!/usr/bin/env bash
set -Eeuo pipefail

NGINX_CONTAINER="${NGINX_CONTAINER:-edmu-nginx}"
APP_CONTAINER="${APP_CONTAINER:-edmundo-site}"
CONFIG="${NGINX_CONFIG:-/home/administrator/docker/proxy/conf.d/node-app.conf}"
HEALTH_URL="${HEALTH_URL:-https://edmundo.groupplanner.com/api/health}"

for command in docker python3 curl; do
  command -v "$command" >/dev/null 2>&1 || {
    printf 'Required command not found: %s\n' "$command" >&2
    exit 1
  }
done

if [[ ! -f "$CONFIG" ]]; then
  printf 'Nginx config not found: %s\n' "$CONFIG" >&2
  exit 1
fi

app_health="$(docker inspect --format '{{if .State.Health}}{{.State.Health.Status}}{{else}}{{.State.Status}}{{end}}' "$APP_CONTAINER")"
if [[ "$app_health" != "healthy" ]]; then
  printf '%s must be healthy before switching Nginx (current state: %s).\n' "$APP_CONTAINER" "$app_health" >&2
  exit 1
fi

backup="$CONFIG.bak.$(date -u +%Y%m%dT%H%M%SZ)"
cp -a -- "$CONFIG" "$backup"
printf 'Backed up Nginx config to %s\n' "$backup"

python3 - "$CONFIG" <<'PY'
import os
import pathlib
import re
import sys
import tempfile

config = pathlib.Path(sys.argv[1])
text = config.read_text()
shared = "server_name groupplanner.com www.groupplanner.com edmundo.groupplanner.com;"
if text.count(shared) != 2:
    raise SystemExit(
        "Expected exactly two shared groupplanner/edmundo server_name lines; "
        "leaving the Nginx config unchanged."
    )
if re.search(r"server_name\s+edmundo\.groupplanner\.com\s*;", text):
    raise SystemExit(
        "A dedicated edmundo.groupplanner.com server block already exists; "
        "leaving the Nginx config unchanged."
    )

cert = re.search(r"^\s*ssl_certificate\s+([^;]+);", text, re.MULTILINE)
key = re.search(r"^\s*ssl_certificate_key\s+([^;]+);", text, re.MULTILINE)
if not cert or not key:
    raise SystemExit("Could not find the existing TLS certificate paths.")

shared_names = "server_name groupplanner.com www.groupplanner.com;"
text = text.replace(shared, shared_names, 2)

text += f"""

# edmundo.com application
server {{
    listen 80;
    server_name edmundo.groupplanner.com;

    location ^~ /.well-known/acme-challenge/ {{
        root /var/www/certbot;
    }}

    location / {{
        return 301 https://$host$request_uri;
    }}
}}

server {{
    listen 443 ssl;
    server_name edmundo.groupplanner.com;

    ssl_certificate {cert.group(1)};
    ssl_certificate_key {key.group(1)};

    location / {{
        proxy_pass http://edmundo-site:4000;
        proxy_set_header Host $host;
        proxy_set_header X-Real-IP $remote_addr;
        proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
        proxy_set_header X-Forwarded-Proto https;
    }}
}}
"""

mode = config.stat().st_mode
fd, temporary = tempfile.mkstemp(prefix=config.name + ".", dir=config.parent)
try:
    with os.fdopen(fd, "w") as output:
        output.write(text)
        output.flush()
        os.fsync(output.fileno())
    os.chmod(temporary, mode)
    os.replace(temporary, config)
except Exception:
    try:
        os.unlink(temporary)
    except FileNotFoundError:
        pass
    raise
PY

rollback() {
  printf 'Restoring previous Nginx config from %s\n' "$backup" >&2
  cp -a -- "$backup" "$CONFIG"
  docker exec "$NGINX_CONTAINER" nginx -t
  docker exec "$NGINX_CONTAINER" nginx -s reload
}

if ! docker exec "$NGINX_CONTAINER" nginx -t; then
  rollback
  exit 1
fi

docker exec "$NGINX_CONTAINER" nginx -s reload

echo "Checking the public app health endpoint..."
for attempt in {1..30}; do
  if response="$(curl --silent --show-error --fail --max-time 5 "$HEALTH_URL" 2>/dev/null)" &&
     printf '%s' "$response" | python3 -c '
import json, sys
try:
    health = json.load(sys.stdin)
    raise SystemExit(0 if health.get("ok") is True and health.get("database") == "connected" else 1)
except Exception:
    raise SystemExit(1)
'; then
    printf 'Nginx now routes edmundo.groupplanner.com to %s:4000. Health: %s\n' "$APP_CONTAINER" "$response"
    exit 0
  fi
  sleep 2
done

printf 'Public health check failed after the Nginx reload. Rolling back the route.\n' >&2
rollback
exit 1
