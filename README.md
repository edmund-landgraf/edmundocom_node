# edmundo.com

Personal site migrated from ASP.NET Core Razor Pages to TypeScript, React, Express, Prisma, PostgreSQL, Tailwind utilities, and shadcn-style components.

## Pages

Home, About, Portfolio, Activities, Trips, Blog listing/posts, Photos & Videos, Links, Contact, Admin login/home/blog editor/photo manager/Facebook import, logout, OAuth callback, and Error are represented as separate React routes or server callback routes.

## Setup

See [docs/security-and-setup.md](docs/security-and-setup.md). Review [docs/parity-review.md](docs/parity-review.md) for page-by-page migration status and remaining validation.

## Production update

On the production host, from the cloned repository, run:

```sh
bash scripts/deploy-prod.sh
```

The script fast-forwards `main`, installs dependencies, generates Prisma Client,
builds the app, applies database migrations, reloads the `edmundo-site` PM2
process, saves the PM2 process list, and checks `/api/health`. Keep the
production `.env` on the server; it is loaded by Node and is not committed.
See [docs/deployment.md](docs/deployment.md) for prerequisites and recovery notes.
