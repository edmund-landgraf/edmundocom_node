FROM node:22-bookworm-slim

WORKDIR /app

RUN apt-get update \
  && apt-get install -y --no-install-recommends openssl ca-certificates \
  && rm -rf /var/lib/apt/lists/*

COPY package.json ./
RUN npm install --no-audit --no-fund --no-package-lock

COPY --chown=node:node . .
RUN npm run db:generate && npm run build \
  && mkdir -p /app/public/media/shared \
  && chown -R node:node /app/public/media

ENV NODE_ENV=production
ENV PORT=4000
EXPOSE 4000

USER node
CMD ["sh", "-c", "npm run db:migrate && npm start"]
