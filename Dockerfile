# Imagem única da stack da autorizada: Postgres + Redis + Evolution + n8n
FROM evoapicloud/evolution-api:v2.3.7 AS evolution
FROM docker.n8n.io/n8nio/n8n:latest AS n8n

FROM node:22-bookworm-slim

ENV DEBIAN_FRONTEND=noninteractive \
    NODE_ENV=production \
    PGDATA=/data/postgres \
    N8N_USER_FOLDER=/data/n8n \
    N8N_PORT=5678 \
    N8N_PROTOCOL=http \
    N8N_HOST=0.0.0.0 \
    WEBHOOK_URL=http://localhost:8080/ \
    GENERIC_TIMEZONE=America/Sao_Paulo \
    TZ=America/Sao_Paulo

RUN apt-get update && apt-get install -y --no-install-recommends \
      postgresql-15 redis-server nginx supervisor curl ca-certificates openssl \
    && rm -rf /var/lib/apt/lists/*

COPY --from=n8n /usr/local/lib/node_modules/n8n /usr/local/lib/node_modules/n8n
RUN ln -s /usr/local/lib/node_modules/n8n/bin/n8n /usr/local/bin/n8n

COPY --from=evolution /evolution /evolution

COPY nginx.conf /etc/nginx/nginx.conf
COPY supervisord.conf /etc/supervisor/supervisord.conf
COPY entrypoint.sh /entrypoint.sh
RUN chmod +x /entrypoint.sh \
    && mkdir -p /data/postgres /data/redis /data/n8n /data/instances \
    && chown -R postgres:postgres /data/postgres \
    && chown -R redis:redis /data/redis

EXPOSE 8080
VOLUME ["/data"]
ENTRYPOINT ["/entrypoint.sh"]
