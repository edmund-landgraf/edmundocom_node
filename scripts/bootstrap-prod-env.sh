#!/usr/bin/env bash
set -Eeuo pipefail

APP_DIR="${APP_DIR:-$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)}"
POSTGRES_CONTAINER="${POSTGRES_CONTAINER:-edmu-postgres}"
APP_DB="edmundocom"
APP_USER="edmundocom_app"

cd "$APP_DIR"

command -v docker >/dev/null 2>&1 || { echo "docker is required" >&2; exit 1; }
command -v openssl >/dev/null 2>&1 || { echo "openssl is required" >&2; exit 1; }
docker inspect "$POSTGRES_CONTAINER" >/dev/null 2>&1 || {
  echo "PostgreSQL container '$POSTGRES_CONTAINER' was not found." >&2
  exit 1
}

if [[ ! -f .env ]]; then
  cp .env.example .env
  chmod 600 .env
elif {
  ! grep -Fxq 'DATABASE_URL="postgresql://postgres:postgres@localhost:5432/edmundocom?schema=public"' .env &&
  ! grep -Fxq 'DATABASE_URL="postgresql://postgres:postgres@edmu-postgres:5432/edmundocom?schema=public"' .env
} || ! grep -Fxq 'SESSION_SECRET="replace-with-at-least-32-random-bytes"' .env ||
     ! grep -Fxq 'ADMIN_USERNAME=' .env ||
     ! grep -Fxq 'ADMIN_PASSWORD_HASH=' .env; then
  echo "The existing .env has non-template values; refusing to overwrite it." >&2
  exit 1
fi

read -r -p "Admin username to create: " ADMIN_USERNAME
if [[ ! "$ADMIN_USERNAME" =~ ^[A-Za-z0-9._-]{1,64}$ ]]; then
  echo "Use 1-64 letters, numbers, dots, underscores, or hyphens for the username." >&2
  exit 1
fi

while true; do
  read -r -s -p "Choose an admin password (1-8 characters): " ADMIN_PASSWORD
  printf '\n'
  read -r -s -p "Enter it again: " ADMIN_PASSWORD_CONFIRM
  printf '\n'

  if [[ -z "$ADMIN_PASSWORD" || "${#ADMIN_PASSWORD}" -gt 8 ]]; then
    echo "Use a password from 1 to 8 characters. Try again." >&2
    unset ADMIN_PASSWORD ADMIN_PASSWORD_CONFIRM
    continue
  fi
  if [[ "$ADMIN_PASSWORD" != "$ADMIN_PASSWORD_CONFIRM" ]]; then
    echo "The passwords do not match. Try again." >&2
    unset ADMIN_PASSWORD ADMIN_PASSWORD_CONFIRM
    continue
  fi
  break
done

echo "Generating the password hash in a temporary Node container..."
ADMIN_PASSWORD_HASH="$(printf '%s' "$ADMIN_PASSWORD" | docker run --rm -i node:22-bookworm-slim node -e '
const { randomBytes, scryptSync } = require("node:crypto");
let password = "";
process.stdin.setEncoding("utf8");
process.stdin.on("data", chunk => password += chunk);
process.stdin.on("end", () => {
  const salt = randomBytes(16).toString("hex");
  process.stdout.write(salt + ":" + scryptSync(password, salt, 64).toString("hex"));
});
')"
unset ADMIN_PASSWORD ADMIN_PASSWORD_CONFIRM
if [[ ! "$ADMIN_PASSWORD_HASH" =~ ^[a-f0-9]{32}:[a-f0-9]{128}$ ]]; then
  echo "Could not generate the admin password hash." >&2
  exit 1
fi

DB_PASSWORD="$(openssl rand -hex 32)"
PG_ADMIN="$(docker exec "$POSTGRES_CONTAINER" printenv POSTGRES_USER)"
if [[ -z "$PG_ADMIN" ]]; then
  echo "Could not read the PostgreSQL admin username from the container." >&2
  exit 1
fi

echo "Creating the dedicated database role and database..."
docker exec -i "$POSTGRES_CONTAINER" psql -U "$PG_ADMIN" -d postgres -v ON_ERROR_STOP=1 <<SQL
SELECT format('CREATE ROLE %I LOGIN PASSWORD %L', '$APP_USER', '$DB_PASSWORD')
WHERE NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = '$APP_USER')
\gexec
ALTER ROLE $APP_USER WITH LOGIN PASSWORD '$DB_PASSWORD';
SELECT format('CREATE DATABASE %I OWNER %I', '$APP_DB', '$APP_USER')
WHERE NOT EXISTS (SELECT 1 FROM pg_database WHERE datname = '$APP_DB')
\gexec
ALTER DATABASE $APP_DB OWNER TO $APP_USER;
SQL

SESSION_SECRET="$(openssl rand -hex 32)"
sed -i \
  -e "s|^DATABASE_URL=.*|DATABASE_URL=\"postgresql://$APP_USER:$DB_PASSWORD@edmu-postgres:5432/$APP_DB?schema=public\"|" \
  -e "s|^PORT=.*|PORT=4000|" \
  -e "s|^ADMIN_USERNAME=.*|ADMIN_USERNAME=$ADMIN_USERNAME|" \
  -e "s|^ADMIN_PASSWORD_HASH=.*|ADMIN_PASSWORD_HASH=$ADMIN_PASSWORD_HASH|" \
  -e "s|^SESSION_SECRET=.*|SESSION_SECRET=\"$SESSION_SECRET\"|" \
  -e 's|^GOOGLE_OAUTH_REDIRECT_URI=.*|GOOGLE_OAUTH_REDIRECT_URI="https://edmundo.groupplanner.com/api/admin/photos/callback"|' \
  .env
chmod 600 .env
unset DB_PASSWORD SESSION_SECRET ADMIN_PASSWORD_HASH

echo "Created database '$APP_DB' and protected $APP_DIR/.env (mode 600)."
echo "Database credentials, session secret, and admin password hash were generated without printing them."
echo "Google OAuth values remain blank until the real client ID and secret are recovered and added to .env."
echo "Next run: bash scripts/deploy-prod.sh"
