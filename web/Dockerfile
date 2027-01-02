# Builds the web app, then serves the finished files and passes requests for the API on.
FROM node:24-alpine AS build
WORKDIR /web
COPY package.json package-lock.json ./
RUN npm ci --no-audit --no-fund
COPY . .
RUN npm run build

FROM caddy:2-alpine
RUN apk add --no-cache openssl
COPY Caddyfile /etc/caddy/Caddyfile
COPY start.sh /start.sh
COPY --from=build /web/dist /srv
CMD ["sh", "/start.sh"]
