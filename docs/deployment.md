# Docker deployment

The production VPS already has shared external Docker networks:

- `edmu-web`: reverse proxy network, where Nginx runs.
- `edmu-db`: database network, where PostgreSQL is reachable as `edmu-postgres`.

The app Compose file joins both networks and publishes port 4000 only inside Docker. It does not replace the test app or edit the proxy configuration.

## Configure the production environment

Create the server-side `.env` in the repository root. Set `DATABASE_URL` to the existing database host `edmu-postgres`, not `localhost`. Use the correct database name/user/password for the application database. URL-encode reserved characters in the password. Set a strong `SESSION_SECRET`, an admin username and scrypt password hash, and the contact/mail and OAuth values you intend to use. Never commit `.env`.

The default media bind mount is writable by the deployment user's UID/GID. The deploy script supplies those values automatically.

## Deploy the container

After pushing changes to `origin/main`, run on the VPS:

```sh
cd /home/administrator/node-sites/edmundocom_node
bash scripts/deploy-prod.sh
```

The script requires Docker Compose, a clean Git checkout, and the server-side `.env`. It fast-forwards `main`, builds the image, starts the app container, applies Prisma migrations at startup, and waits for a database-backed container health check. The site container is named `edmundo-site` and listens on port 4000 within `edmu-web` and `edmu-db`. It does not need Node.js or PM2 installed on the VPS.

The existing Nginx configuration currently sends `edmundo.groupplanner.com` to `edmu-node-app:3000`. After the new container is healthy, change only that hostname's Nginx upstream to `edmundo-site:4000`, validate the Nginx configuration, and reload the proxy. Keep the other hostnames routed to their existing app.

## Initial data

Migrations run automatically when the container starts. To load the bundled source posts, public links, and photo metadata once, run:

```sh
docker compose -f compose.prod.yaml run --rm edmundo-site npm run db:seed
```

Do not rerun the seed after editing seeded content in the admin area unless you intend to restore its bundled values.

## Troubleshooting

```sh
docker compose -f compose.prod.yaml ps
docker compose -f compose.prod.yaml logs --tail=100 edmundo-site
docker inspect edmundo-site --format '{{.State.Health.Status}}'
```

If the container is healthy but the public hostname is not, check the Nginx upstream, certificate, and DNS separately. The deployment script does not modify the proxy, DNS, or TLS configuration.
