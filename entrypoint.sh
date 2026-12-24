#!/bin/sh
set -e

# Variáveis obrigatórias (definir no app): POSTGRES_PASSWORD, REDIS_PASSWORD,
# AUTHENTICATION_API_KEY, N8N_ENCRYPTION_KEY
: "${POSTGRES_PASSWORD:?defina POSTGRES_PASSWORD}"
: "${REDIS_PASSWORD:?defina REDIS_PASSWORD}"
: "${AUTHENTICATION_API_KEY:?defina AUTHENTICATION_API_KEY}"
: "${N8N_ENCRYPTION_KEY:?defina N8N_ENCRYPTION_KEY}"

mkdir -p /data/postgres /data/redis /data/n8n /data/instances /run/postgresql
chown -R postgres:postgres /data/postgres /run/postgresql
chown -R redis:redis /data/redis

# Evolution grava sessões em /evolution/instances -> persiste em /data
rm -rf /evolution/instances
ln -s /data/instances /evolution/instances

# Inicializa o Postgres na primeira vez
if [ ! -s /data/postgres/PG_VERSION ]; then
  echo "[stack] inicializando Postgres..."
  echo "$POSTGRES_PASSWORD" > /tmp/pgpw
  su postgres -c "/usr/libexec/postgresql16/initdb -D /data/postgres -U evolution --auth-local=trust --auth-host=scram-sha-256 --pwfile=/tmp/pgpw"
  rm /tmp/pgpw
  echo "host all all 127.0.0.1/32 scram-sha-256" >> /data/postgres/pg_hba.conf
  echo "listen_addresses = '127.0.0.1'" >> /data/postgres/postgresql.conf
fi

# Sobe Postgres temporário para garantir o banco 'evolution'
export DATABASE_PROVIDER=postgresql
export DATABASE_CONNECTION_URI="postgresql://evolution:${POSTGRES_PASSWORD}@127.0.0.1:5432/evolution?schema=public"
export DATABASE_CONNECTION_CLIENT_NAME=evolution_exchange
export CACHE_REDIS_ENABLED=true
export CACHE_REDIS_URI="redis://:${REDIS_PASSWORD}@127.0.0.1:6379/6"
export CACHE_REDIS_PREFIX_KEY=evolution
export CACHE_LOCAL_ENABLED=false
export SERVER_PORT=8081
export SERVER_URL=http://localhost:8080
export DOCKER_ENV=true

su postgres -c "/usr/libexec/postgresql16/pg_ctl -D /data/postgres -o '-k /run/postgresql' -w start"
su postgres -c "PGPASSWORD='$POSTGRES_PASSWORD' /usr/libexec/postgresql16/psql -U evolution -d postgres -h /run/postgresql -tAc \"SELECT 1 FROM pg_database WHERE datname='evolution'\" | grep -q 1 || PGPASSWORD='$POSTGRES_PASSWORD' /usr/libexec/postgresql16/createdb -h /run/postgresql -U evolution -O evolution evolution" || true
echo "[stack] rodando migrations da Evolution..."
(cd /evolution && npm run db:deploy)
su postgres -c "/usr/libexec/postgresql16/pg_ctl -D /data/postgres -w stop"


echo "[stack] subindo supervisor (postgres, redis, evolution, n8n, nginx)..."
exec supervisord -c /etc/supervisor/supervisord.conf
