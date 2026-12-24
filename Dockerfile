# Imagem única da stack da autorizada: Postgres + Redis + Evolution + n8n
# Pensada para rodar como UM app (ex.: Altare Docker Apps, 1 vaga).
# Persistência: tudo em /data (pasta de dados do app).
FROM evoapicloud/evolution-api:v2.3.7 AS evolution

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

# Postgres, Redis, nginx (proxy único) e supervisor
RUN apt-get update && apt-get install -y --no-install-recommends \
      postgresql-15 redis-server nginx supervisor curl ca-certificates openssl \
    && rm -rf /var/lib/apt/lists/*

# n8n
RUN npm install -g n8n@latest && npm cache clean --force

# Evolution API (copiada da imagem oficial)
COPY --from=evolution /evolution /evolution

COPY nginx.conf /etc/nginx/nginx.conf
COPY supervisord.conf /etc/supervisor/supervisord.conf
COPY entrypoint.sh /entrypoint.sh
RUN chmod +x /entrypoint.sh \
    && mkdir -p /data/postgres /data/redis /data/n8n /data/instances \
    && chown -R postgres:postgres /data/postgres \
    && chown -R redis:redis /data/redis

# Porta única exposta: nginx roteia / -> n8n (5678), /evolution/ -> Evolution (8081)
EXPOSE 8080
VOLUME ["/data"]
ENTRYPOINT ["/entrypoint.sh"]
