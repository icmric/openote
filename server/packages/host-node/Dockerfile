# The Openote Server for Docker (docs/server/18 §3). Build from server/:
#   docker build -f packages/host-node/Dockerfile -t openote-server .
# The image holds Node and one file. It runs as the user `node`, keeps everything in /data, and
# works with a read-only file system.

FROM node:22.23.5-alpine3.24@sha256:1314fb30ec37592d5845e5a160d522c0e680972aa534549940b8d73bde88481a AS build
WORKDIR /src
COPY package.json package-lock.json ./
COPY packages ./packages
COPY tools ./tools
RUN npm ci --ignore-scripts --no-audit --no-fund
RUN node packages/host-node/scripts/bundle.mjs

FROM node:22.23.5-alpine3.24@sha256:1314fb30ec37592d5845e5a160d522c0e680972aa534549940b8d73bde88481a
ENV NODE_ENV=production \
    OPENOTE_DATA=/data \
    OPENOTE_PORT=8080 \
    OPENOTE_WEB=/app/web
WORKDIR /app
COPY --from=build /src/packages/host-node/dist/openote-server.mjs /app/openote-server.mjs
# The web viewer, when the release pipeline has put it in web-viewer/ (see the README there); empty otherwise.
COPY packages/host-node/web-viewer/ /app/web/
RUN mkdir -p /data && chown node:node /data && chmod 700 /data
USER node
VOLUME /data
EXPOSE 8080
HEALTHCHECK --interval=30s --timeout=5s --start-period=20s --retries=3 \
  CMD wget -q -O /dev/null "http://127.0.0.1:${OPENOTE_PORT}/.well-known/openote" || exit 1
STOPSIGNAL SIGTERM
CMD ["node", "--disable-warning=ExperimentalWarning", "/app/openote-server.mjs"]
