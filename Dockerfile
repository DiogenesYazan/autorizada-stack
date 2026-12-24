# Stack unica: Postgres + Redis + Evolution + n8n (base Alpine/musl,
# mesma libc das imagens oficiais da Evolution e do n8n)
FROM evoapicloud/evolution-api:v2.3.7 AS evolution
FROM n8nio/n8n:3.7.5 AS n8n

FROM node:26-alpine3.22

ENV NODE_ENV=production \
    PGDATA=/data/postgres \
    N8N_USER_FOLDER=/data/n8n \
    N8N_PORT=5678 \
    N8N_PROTOCOL=http \
    N8N_HOST=0.0.0.0 \
    N8N_WEBHOOK_URL=http://localhost:8080/ \
    N8N_SECURE_COOKIE=false \
    GENERIC_TIMEZONE=America/Sao_Paulo \
    TZ=America/Sao_Paulo

RUN apk add --no-cache postgresql16 postgresql16-client redis nginx supervisor shadow bash ffmpeg tzdata ca-certificates openssl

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
