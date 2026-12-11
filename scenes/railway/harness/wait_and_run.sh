#!/bin/bash
# Wait until the Qwen server answers, then run one round. Usage: wait_and_run.sh <NN> [max_wait_minutes]
P="$(cd "$(dirname "$0")" && pwd)"; N="$1"; MAX=$(( ${2:-180} * 60 )); T=0
# A tiny real question: the server lists no model after the PC wakes, and loads it on the first request.
until curl -s -m 120 "${QWEN_URL:-http://pc:8080}/v1/messages" -H "Content-Type: application/json" -H "anthropic-version: 2023-06-01" -H "x-api-key: sk-local" \
  -d '{"model":"qwen4-35b-a3b","max_tokens":40,"messages":[{"role":"user","content":"Reply with the one word: ready"}]}' | grep -q '"type": *"message"'; do
  sleep 20; T=$((T+24)); [ $T -ge $MAX ] && { echo "server still offline after ${2:-180} min"; exit 2; }
done
echo "server online at $(date +%T)"; exec "$P/run_round.sh" "$N"
