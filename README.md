# autorizada-stack

Stack única da autorizada em **um container**: Postgres 16 + Redis + Evolution API 2.3.7 + n8n 3.7.5, atrás de um nginx, gerenciados por supervisord.

Feita para hosts que aceitam **uma imagem Docker, uma porta e uma pasta de dados** (ex.: Altare Docker Apps, plano free com 1 slot). Para produção, o desenho continua sendo VPS própria com docker-compose.

## Por que Alpine
A base é `node:26-alpine3.22` porque as imagens oficiais da Evolution e do n8n são Alpine/musl. Misturar os apps numa base Debian/glibc quebra o Prisma da Evolution (`linux-musl-openssl` vs `debian-openssl`) e o n8n exige Node >= 26. Os apps são **copiados das imagens oficiais** (sem `npm install`, que compila módulos nativos e quebra em imagem slim).

## Rotas (porta única 8080)
- `/` → n8n (5678)
- `/evolution/` → Evolution API (8081)
- `/evolution/manager/` → interface da Evolution (**barra no final**)
- Persistência em `/data`: `postgres/`, `redis/`, `n8n/`, `instances/` (sessões do WhatsApp)

O nginx reescreve os assets do Manager (`/assets/` → `/evolution/assets/`) via `sub_filter`, porque n8n e Manager usam o mesmo caminho `/assets/` e colidiriam na raiz.

## Variáveis obrigatórias
Definir no app/host, nunca commitar valores:
- `POSTGRES_PASSWORD`
- `REDIS_PASSWORD`
- `AUTHENTICATION_API_KEY` (chave da Evolution, usada no Manager)
- `N8N_ENCRYPTION_KEY`

Senhas devem ser alfanuméricas longas: elas entram em URIs de conexão (`postgresql://...`, `redis://...`), e caracteres especiais sem escape quebram a conexão.

Opcionais já embutidas na imagem: `N8N_SECURE_COOKIE=false` (necessário porque o acesso é HTTP; com HTTPS na frente, remover), `N8N_USER_FOLDER=/data/n8n`, timezone `America/Sao_Paulo`.

## Boot
O `entrypoint.sh`:
1. valida as variáveis obrigatórias;
2. inicializa o Postgres na primeira vez (usuário `evolution`, auth scram);
3. sobe o Postgres temporário, garante o banco `evolution` e roda as **migrations da Evolution** (`npm run db:deploy`) — sem isso a Evolution sobe mas reclama que a tabela `Instance` não existe;
4. para o temporário e entrega tudo ao supervisord.

## Cuidados
- **Versão do Postgres é fixa (16).** Se a pasta `/data` tiver um cluster de outra versão (ex.: 15), o Postgres recusa abrir (`database files are incompatible`). Nesse caso, apague o app e recrie com dados limpos — ou migre com `pg_upgrade`/dump.
- Versões fixadas de propósito: Evolution `v2.3.7`, n8n `3.7.5`, Node 26, Postgres 16. Atualizar = trocar a tag, rebuildar e testar; `latest` já quebrou essa stack antes.
- Webhook da Evolution para o n8n é **interno**: `http://127.0.0.1:5678/webhook/whatsapp` (evento `MESSAGES_UPSERT`). Não usar o endereço público.
- Não expor Postgres/Redis: eles escutam só em `127.0.0.1` dentro do container.

## Imagem
O GitHub Actions (`.github/workflows/build.yml`) builda a cada push na `main` e publica em `ghcr.io/diogenesyazan/autorizada-stack:latest` (nome do repositório no GHCR precisa ser minúsculo).
