# Production deployment

## One-time setup

1. Clone this repository on the server and check out `main`.
2. Install Node.js 20.6 or newer, npm, PM2, Git, and curl.
3. Create the production `.env` using [security-and-setup.md](security-and-setup.md). Do not commit it.
4. Ensure PostgreSQL is reachable and `DATABASE_URL` points to the production database.
5. Configure the reverse proxy to send requests to `127.0.0.1:4000` and terminate HTTPS.
6. Make the deployment script executable once: `chmod +x scripts/deploy-prod.sh`.

## Deploy

After changes have been committed and pushed to `origin/main`, run on the server:

```sh
cd /home/administrator/node-sites/edmundocom_node
./scripts/deploy-prod.sh
```

Or run it with Bash without changing the executable bit:

```sh
bash scripts/deploy-prod.sh
```

The script refuses to deploy if the checkout has local modifications or if the production `.env` is missing. It fetches and fast-forwards `main`, installs dependencies, generates Prisma Client, builds the app, applies pending Prisma migrations, reloads the PM2 app from `ecosystem.config.cjs`, saves the process list, and polls the local health endpoint for up to one minute.

If no `package-lock.json` exists, it runs `npm install --no-package-lock`. Commit a lockfile later to make production dependency installs reproducible; once present, the script uses `npm ci`.

## Troubleshooting

- Check app logs with `pm2 logs edmundo-site --lines 100`.
- Check process state with `pm2 status`.
- Check health directly with `curl -fsS http://127.0.0.1:4000/api/health`.
- If the app is healthy locally but unavailable at the public hostname, check the reverse proxy and TLS configuration separately.
- The script does not change Nginx, DNS, certificates, or PostgreSQL configuration.
