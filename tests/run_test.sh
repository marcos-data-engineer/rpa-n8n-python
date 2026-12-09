#!/usr/bin/env bash
# Teste ponta a ponta com n8n TEMPORÁRIO (porta 5679). Segredos vêm de um .env externo.
# Uso: ENV_FILE=/caminho/.env tests/run_test.sh
set -euo pipefail
cd "$(dirname "$0")/.."
ENV_FILE="${ENV_FILE:?defina ENV_FILE com TELEGRAM_BOT_TOKEN e TELEGRAM_CHAT_ID}"
TMP_ENV="$(mktemp)"; chmod 600 "$TMP_ENV"; trap 'rm -f "$TMP_ENV"' EXIT
grep -E '^TELEGRAM_(BOT_TOKEN|CHAT_ID)=' "$ENV_FILE" | sed -E "s/^([A-Z_]+)=[\"']?([^\"']*)[\"']?\$/\1=\2/" > "$TMP_ENV"

docker compose up -d --build rpa
for i in $(seq 1 20); do curl -fs localhost:8000/health >/dev/null && break; sleep 1; done
curl -fs -X POST localhost:8000/executar | python3 -c "import sys,json; d=json.load(sys.stdin); print(d['resumo']); print('arquivo:', d['arquivo'])"

docker rm -f n8n_rpa_test >/dev/null 2>&1 || true
docker run -d --name n8n_rpa_test -p 5679:5678 --env-file "$TMP_ENV" \
  -e N8N_BLOCK_ENV_ACCESS_IN_NODE=false -e N8N_SECURE_COOKIE=false \
  --add-host=host.docker.internal:host-gateway docker.n8n.io/n8nio/n8n:latest >/dev/null
for i in $(seq 1 40); do curl -fs localhost:5679/healthz >/dev/null && break; sleep 2; done
sleep 30  # aguarda as migrações do SQLite terminarem (evita SQLITE_BUSY)
docker cp workflows/rpa-cotacoes.json n8n_rpa_test:/tmp/wf.json
docker exec n8n_rpa_test n8n import:workflow --input=/tmp/wf.json
docker exec -e N8N_RUNNERS_BROKER_PORT=5690 n8n_rpa_test n8n execute --id=rpacotacoes01 2>&1 | tail -n 15
echo "n8n de teste em http://localhost:5679 (remova com: docker rm -f n8n_rpa_test)"
