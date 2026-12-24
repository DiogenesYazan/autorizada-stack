# autorizada-stack

Stack unica da autorizada chatbot e automação em um container: Postgres + Redis + Evolution API + n8n.

## Rotas
- Raiz `/` -> n8n
- `/evolution/` -> Evolution API
- Persistencia em `/data`

## Variaveis obrigatorias
- `POSTGRES_PASSWORD`
- `REDIS_PASSWORD`
- `AUTHENTICATION_API_KEY` (chave da Evolution)
- `N8N_ENCRYPTION_KEY`

## Imagem
O GitHub Actions builda e publica em `ghcr.io/diogenesyazan/autorizada-stack:latest`.
