#!/bin/bash
# Script de health check para o Moodle na AWS
# Usado no pipeline CD após o deploy

set -euo pipefail

EC2_IP="${1:-localhost}"
PORT="${2:-80}"
MAX_ATTEMPTS=30
SLEEP_SECONDS=5

echo "Health check: http://$EC2_IP:$PORT/login/index.php"

for i in $(seq 1 $MAX_ATTEMPTS); do
  STATUS=$(curl -sf -o /dev/null -w "%{http_code}" \
    "http://$EC2_IP:$PORT/login/index.php" 2>/dev/null || echo "000")

  if [ "$STATUS" = "200" ] || [ "$STATUS" = "303" ] || [ "$STATUS" = "302" ]; then
    echo "✅ Health check passou na tentativa $i (HTTP $STATUS)"
    exit 0
  fi

  echo "Tentativa $i/$MAX_ATTEMPTS — HTTP $STATUS — aguardando ${SLEEP_SECONDS}s..."
  sleep $SLEEP_SECONDS
done

echo "❌ Health check falhou após $MAX_ATTEMPTS tentativas"
exit 1
