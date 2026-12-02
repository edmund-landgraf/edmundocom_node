# edmundo.com

Personal site migrated from ASP.NET Core Razor Pages to TypeScript, React, Express, Prisma, PostgreSQL, Tailwind utilities, and shadcn-style components.

## Pages

Home, About, Portfolio, Activities, Trips, Blog listing/posts, Photos & Videos, Links, Contact, Admin login/home/blog editor/photo manager/Facebook import, logout, OAuth callback, and Error are represented as separate React routes or server callback routes.

## Setup

See [docs/security-and-setup.md](docs/security-and-setup.md). Review [docs/parity-review.md](docs/parity-review.md) for page-by-page migration status and remaining validation.

## Production

The VPS uses Docker Compose and shares external networks `edmu-web` and `edmu-db` with the reverse proxy and PostgreSQL. Run `bash scripts/bootstrap-prod-env.sh` once to create the dedicated database and protected `.env`, then use `bash scripts/deploy-prod.sh` for deploys and `bash scripts/switch-nginx-edmundo.sh` to route the subdomain to the app. See [docs/deployment.md](docs/deployment.md) for details.
