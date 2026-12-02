# Docker deployment

The production VPS has shared external Docker networks:

- `edmu-web`: reverse proxy network, where Nginx runs.
- `edmu-db`: database network, where PostgreSQL is reachable as `edmu-postgres`.

The app Compose file joins both networks and publishes port 4000 only inside Docker. It does not replace the test app or edit the proxy configuration.

## Bootstrap production settings once

Exit nano without saving the placeholder values if you copied `.env.example`. Then, from the repository root, run:

```sh
bash scripts/bootstrap-prod-env.sh
```

The bootstrap script uses PostgreSQL's local container admin connection to create a dedicated `edmundocom` database and `edmundocom_app` role with a newly generated random password. It prompts you for an admin username and a 1-8 character password, repeating the password prompts until both entries match. It hashes the password inside a temporary Node container, generates a session secret, and writes the server-side `.env` with mode 600. It does not print the generated secrets. It refuses to overwrite a non-template `.env`.

The public C# repo has only `google_oauth_client.example.json`; the real client file and `.env` are excluded from Git. Google OAuth credentials were not present in the server paths inspected so far. Keep those values blank until the real client ID and secret are recovered. To enable Google Photos later, add the real values to `.env` and register `https://edmundo.groupplanner.com/api/admin/photos/callback` as an authorized redirect URI in Google Cloud.

SMTP or Microsoft Graph settings are also needed before contact form messages can be delivered.

## Deploy the container

After pushing changes to `origin/main` and bootstrapping `.env`, run on the VPS:

```sh
cd /home/administrator/node-sites/edmundocom_node
bash scripts/deploy-prod.sh
```

The deploy script requires Docker Compose and a clean Git checkout. It fast-forwards `main`, builds the image, starts the app container, applies Prisma migrations at startup, and waits for a database-backed container health check. The site container is named `edmundo-site` and listens on port 4000 within `edmu-web` and `edmu-db`. It does not need Node.js or PM2 installed on the VPS.

The existing Nginx configuration currently sends `edmundo.groupplanner.com` to `edmu-node-app:3000`. After the new container is healthy, run `bash scripts/switch-nginx-edmundo.sh`. The script backs up the mounted config, splits only the edmundo hostname into its own virtual host, checks and reloads Nginx, verifies the public health endpoint, and restores the backup if validation fails. Other hostnames remain routed to their existing app.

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
