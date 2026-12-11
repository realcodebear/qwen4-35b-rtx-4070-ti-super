#!/bin/zsh
# Qwen4-35B-A3B on THIS Mac (M4 Pro, 24 GB). Fastest settings measured 2026-12-11:
#   64k context, q8 KV, MTP guess-ahead of 1 token, batch 2048, one slot
#   -> reads ~578 tok/s, writes ~52 tok/s (prose) / ~62 tok/s (code)
# What mattered:
#   - both model files on the INTERNAL disk (table on the USB drive cost ~3-5%)
#   - --spec-type draft-mtp with n-max 1 (n-max 2-3 is slower on prose)
#   - context: above 64k the model no longer fits next to its conversation memory and speed drops
#     (128k with q4 KV: reads ~510, writes ~46/53; 128k with f16 KV: writes ~25)
#   - never -fa off (9 tok/s)
# usage: run_here.sh                       -> 64k context
#        CTX=131072 KV=q4_0 run_here.sh    -> 128k context, about 12% slower
#        CTX=32768  KV=f16  run_here.sh    -> 32k context, fastest reading (~615 tok/s)
# Local only: http://127.0.0.1:8090  (OpenAI /v1/chat/completions and Anthropic /v1/messages)
# Stop: kill $(cat ~/qwen4/here.pid)
cd ~/qwen4
if [ -f here.pid ] && kill -0 $(cat here.pid) 2>/dev/null; then echo "already running: pid $(cat here.pid)"; exit 0; fi
B=${BUILD:-UD-IQ2_XS}
M=~/models/qwen4/$B/Qwen4-35B-A3B-$B-00001-of-00002.gguf
[ -e "$M" ] || { echo "model not found: $M"; exit 1; }
[ -e "${M/00001-of/00002-of}" ] || { echo "table file missing next to the model"; exit 1; }
KV=${KV:-q8_0}; kv=(); [ "$KV" != f16 ] && kv=(-ctk $KV -ctv $KV)
mkdir -p logs
nohup ~/qwen4/llama.cpp/build/bin/llama-server \
  -m "$M" \
  -np ${NP:-1} -c ${CTX:-65536} $kv --cache-ram 0 -fa on \
  --spec-type draft-mtp --spec-draft-n-max 1 -b 2048 -ub 2048 \
  --alias qwen4-35b-a3b --host 127.0.0.1 --port 8090 "$@" \
  > ~/qwen4/logs/here_server.log 2>&1 &
echo $! > here.pid
nohup /usr/bin/caffeinate -i -w $(cat here.pid) > /dev/null 2>&1 &
echo "started pid $(cat here.pid), log ~/qwen4/logs/here_server.log"
