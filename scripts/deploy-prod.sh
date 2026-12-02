#!/usr/bin/env bash
set -Eeuo pipefail

APP_DIR="${APP_DIR:-$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)}"
BRANCH="${DEPLOY_BRANCH:-main}"
COMPOSE_FILE="$APP_DIR/compose.prod.yaml"
SERVICE="edmundo-site"

cd "$APP_DIR"

command -v git >/dev/null 2>&1 || { echo "git is required" >&2; exit 1; }
command -v docker >/dev/null 2>&1 || { echo "docker is required" >&2; exit 1; }
docker compose version >/dev/null

if [[ ! -f .env ]]; then
  echo "Missing $APP_DIR/.env. Configure production settings before deploying." >&2
  exit 1
fi

if [[ -n "$(git status --porcelain)" ]]; then
  echo "Working tree is not clean; refusing to deploy over local changes." >&2
  git status --short >&2
  exit 1
fi

git fetch --prune origin "$BRANCH"
if git show-ref --verify --quiet "refs/heads/$BRANCH"; then
  git switch "$BRANCH"
else
  git switch --track -c "$BRANCH" "origin/$BRANCH"
fi
git merge --ff-only "origin/$BRANCH"

mkdir -p "$APP_DIR/public/media/shared"
export APP_UID="${APP_UID:-$(id -u)}"
export APP_GID="${APP_GID:-$(id -g)}"

docker compose --project-directory "$APP_DIR" -f "$COMPOSE_FILE" config --quiet
docker compose --project-directory "$APP_DIR" -f "$COMPOSE_FILE" build --pull "$SERVICE"
docker compose --project-directory "$APP_DIR" -f "$COMPOSE_FILE" up -d --no-deps "$SERVICE"

container_id="$(docker compose --project-directory "$APP_DIR" -f "$COMPOSE_FILE" ps -q "$SERVICE")"
if [[ -z "$container_id" ]]; then
  echo "Compose did not create the $SERVICE container." >&2
  exit 1
fi

echo "Waiting for $SERVICE health check..."
for attempt in {1..60}; do
  health="$(docker inspect --format '{{if .State.Health}}{{.State.Health.Status}}{{else}}{{.State.Status}}{{end}}' "$container_id" 2>/dev/null || true)"
  case "$health" in
    healthy)
      echo "$SERVICE is healthy on the edmu-web and edmu-db networks."
      echo "The existing Nginx route is unchanged; switch its edmundo.groupplanner.com upstream to edmundo-site:4000 when ready."
      exit 0
      ;;
    unhealthy|exited|dead)
      echo "$SERVICE entered state: $health" >&2
      docker compose --project-directory "$APP_DIR" -f "$COMPOSE_FILE" logs --tail=100 "$SERVICE" >&2 || true
      exit 1
      ;;
  esac
  sleep 2
done

echo "Health check timed out. Recent container logs:" >&2
docker compose --project-directory "$APP_DIR" -f "$COMPOSE_FILE" logs --tail=100 "$SERVICE" >&2 || true
exit 1
