#!/usr/bin/env bash
set -Eeuo pipefail

# Deploy the current origin/main checkout on the production host.
# Run from the cloned repository as the account that owns the PM2 process.

APP_DIR="${APP_DIR:-$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)}"
BRANCH="${DEPLOY_BRANCH:-main}"
PROCESS_NAME="${PM2_PROCESS_NAME:-edmundo-site}"
PORT="${PORT:-4000}"
HEALTH_URL="${HEALTH_URL:-http://127.0.0.1:${PORT}/api/health}"

cd "$APP_DIR"

for command in git node npm pm2 curl; do
  command -v "$command" >/dev/null 2>&1 || {
    printf 'Required command not found: %s\n' "$command" >&2
    exit 1
  }
done

if [[ ! -f .env ]]; then
  printf 'Missing %s/.env. Configure production secrets before deploying.\n' "$APP_DIR" >&2
  exit 1
fi

node -e 'const [major,minor]=process.versions.node.split(".").map(Number);if(major<20||(major===20&&minor<6)){console.error("Node.js 20.6 or newer is required for --env-file.");process.exit(1)}'

if [[ -n "$(git status --porcelain)" ]]; then
  printf 'Working tree is not clean; refusing to deploy over local changes.\n' >&2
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

if [[ -f package-lock.json ]]; then
  npm ci --no-audit --no-fund
else
  printf 'No package-lock.json is committed; installing from package.json without creating a server-only lockfile.\n'
  npm install --no-audit --no-fund --no-package-lock
fi

npm run db:generate
npm run build
npm run db:migrate

pm2 startOrReload ecosystem.config.cjs --only "$PROCESS_NAME" --env production --update-env
pm2 save

printf 'Waiting for %s\n' "$HEALTH_URL"
for attempt in {1..30}; do
  if response="$(curl --silent --show-error --fail "$HEALTH_URL" 2>/dev/null)" &&
    printf '%s' "$response" | node -e '
      let data = "";
      process.stdin.setEncoding("utf8");
      process.stdin.on("data", chunk => data += chunk);
      process.stdin.on("end", () => {
        try {
          const health = JSON.parse(data);
          if (health.ok !== true || health.database !== "connected") process.exit(1);
        } catch { process.exit(1); }
      });
    '; then
    printf 'Deployment healthy: %s\n' "$response"
    exit 0
  fi
  sleep 2
done

printf 'Deployment did not pass the health check. Recent PM2 logs:\n' >&2
pm2 logs "$PROCESS_NAME" --lines 80 --nostream >&2 || true
exit 1
