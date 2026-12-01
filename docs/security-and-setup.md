# Local and production setup

## Prerequisites

- Node.js 20 or newer
- PostgreSQL
- Google OAuth web client with the Photos Picker API enabled for media import
- SMTP credentials or Microsoft Graph app credentials for contact delivery

## Configure

Copy `.env.example` to `.env`. Set the PostgreSQL connection string and a long random `SESSION_SECRET`. Generate a scrypt password hash:

```sh
node -e "const {scryptSync,randomBytes}=require('node:crypto');const salt=randomBytes(16).toString('hex');console.log(salt+':'+scryptSync(process.argv[1],salt,64).toString('hex'))" 'your-password'
```

Set the output as `ADMIN_PASSWORD_HASH` and configure `ADMIN_USERNAME`. Never commit `.env`.

Register `GOOGLE_OAUTH_REDIRECT_URI` as an authorized OAuth redirect URL. Use the configured endpoint `/api/admin/photos/callback`.

Select `CONTACT_PROVIDER=smtp`, `graph`, or `auto`. SMTP uses `SMTP_*`; Graph uses `GRAPH_TENANT_ID`, `GRAPH_CLIENT_ID`, `GRAPH_CLIENT_SECRET`, and `GRAPH_FROM`. Set `CONTACT_TO`.

## Run locally

```sh
npm ci
npm run db:generate
npm run db:migrate
npm run db:seed
npm run dev
```

Production builds with `npm run build` and starts with `npm start`. Run Prisma generate/migrate before starting the server.

The Google access token and Picker session currently live in process memory. Reconnect after server restart. Move these values to a shared encrypted session store for multiple application instances.
