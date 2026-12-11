#!/bin/bash
# Run one headless Qwen 4 session (LAN server at pc:8080) on the scene folder.
# Usage: run_round.sh <NN>   -> prompt prompts/roundNN.txt, log logs/roundNN.jsonl, copy rounds/roundNN.html
# The scene code is written ONLY by Qwen. This script is just the runner.
set -u
P="$(cd "$(dirname "$0")" && pwd)"; N="$1"
export ANTHROPIC_BASE_URL="${QWEN_URL:-http://pc:8080}"   # Qwen 4 35B-A3B IQ3_XXS on the Windows PC (Strata), 262k context
export ANTHROPIC_MODEL="qwen4-35b-a3b" ANTHROPIC_DEFAULT_OPUS_MODEL="qwen4-35b-a3b" ANTHROPIC_DEFAULT_SONNET_MODEL="qwen4-35b-a3b"
export ANTHROPIC_DEFAULT_HAIKU_MODEL="qwen4-35b-a3b" CLAUDE_CODE_SUBAGENT_MODEL="qwen4-35b-a3b"
export CLAUDE_CODE_DISABLE_NONESSENTIAL_TRAFFIC=1 API_TIMEOUT_MS=3600000 CLAUDE_CODE_MAX_CONTEXT_TOKENS=200000 CLAUDE_CODE_MAX_OUTPUT_TOKENS=32000
unset ANTHROPIC_AUTH_TOKEN ANTHROPIC_API_KEY
cd "$P/${SCENE_DIR:-scene}" || exit 1
date "+start %F %T" > "$P/logs/round$N.time"
ask() { caffeinate -i claude --bare --settings "$P/qwen-settings.json" --strict-mcp-config "$@" \
  --model qwen4-35b-a3b --permission-mode acceptEdits --allowedTools Read Write Edit Glob Grep "Bash(ls:*)" "Bash(wc:*)" "Bash(node:*)" \
  --output-format stream-json --verbose < /dev/null >> "$P/logs/round$N.jsonl" 2>> "$P/logs/round$N.err"; }
: > "$P/logs/round$N.jsonl"
ask -p "$(cat "$P/prompts/round$N.txt")"
# If the PC dropped off the network mid-run, wait for it and continue the same session (up to 6 times).
for try in 1 2 3 4 5 6; do
  tail -1 "$P/logs/round$N.jsonl" | grep -q -E 'EHOSTUNREACH|ECONNRESET|ECONNREFUSED|ETIMEDOUT|ENOTFOUND|No internet route|Connection error|Request timed out|API Error: 5' || break
  SID=$(grep -o '"session_id":"[^"]*"' "$P/logs/round$N.jsonl" | tail -1 | cut -d'"' -f4)
  date "+dropped %F %T (try $try)" >> "$P/logs/round$N.time"
  until curl -s -m 120 "$ANTHROPIC_BASE_URL/v1/messages" -H "Content-Type: application/json" -H "anthropic-version: 2023-06-01" -H "x-api-key: sk-local" \
    -d '{"model":"qwen4-35b-a3b","max_tokens":40,"messages":[{"role":"user","content":"Reply with the one word: ready"}]}' | grep -q '"type": *"message"'; do sleep 20; done
  date "+resumed %F %T" >> "$P/logs/round$N.time"
  ask --resume "$SID" -p "The connection to you dropped for a while. Nothing else changed. Continue the job from where you stopped and finish it."
done
date "+end %F %T" >> "$P/logs/round$N.time"
[ -f index.html ] && cp index.html "$P/rounds/round$N.html"
# Harness score: open every standard view in a real browser, count console errors, measure frame rate.
node "$P/look.mjs" --json "$P/logs/round$N.score.json" > "$P/logs/round$N.look.txt" 2>&1
mkdir -p "$P/rounds/round${N}_look" && cp _look/*.jpg "$P/rounds/round${N}_look/" 2>/dev/null
python3 - "$P" "$N" <<'PY2'
import json,sys,os,re,datetime
P,N=sys.argv[1],sys.argv[2]
try: sc=json.load(open(f"{P}/logs/round{N}.score.json"))
except Exception: sc={"totalErrors":"?","minFps":"?","views":[]}
t=open(f"{P}/logs/round{N}.time").read()
def ts(k):
    m=re.search(k+r" (\S+ \S+)",t); return datetime.datetime.strptime(m.group(1),"%Y-%m-%d %H:%M:%S") if m else None
a,b=ts("start"),ts("end"); mins=round((b-a).total_seconds()/60,1) if a and b else "?"
turns=0
for l in open(f"{P}/logs/round{N}.jsonl",errors="ignore"):
    if '"type":"assistant"' in l: turns+=1
lines=sum(1 for _ in open(f"{P}/scene/index.html",errors="ignore")) if os.path.exists(f"{P}/scene/index.html") else "?"
sb=f"{P}/scoreboard.tsv"
if not os.path.exists(sb): open(sb,"w").write("round\tminutes\tturns\tlines\tconsole_errors\tslowest_fps\tfaults_i_listed\tfaults_repeated\tnote\n")
open(sb,"a").write(f"{N}\t{mins}\t{turns}\t{lines}\t{sc['totalErrors']}\t{sc['minFps']}\t\t\t\n")
print(f"score: errors={sc['totalErrors']} slowest_fps={sc['minFps']} minutes={mins} turns={turns} lines={lines}")
PY2
python3 - "$P/logs/round$N.jsonl" <<'PY'
import json,sys
turns=tools=out=0; res=""; st="none"
for l in open(sys.argv[1],errors="ignore"):
    try: d=json.loads(l)
    except Exception: continue
    if d.get("type")=="assistant":
        turns+=1; out+=d.get("message",{}).get("usage",{}).get("output_tokens",0) or 0
        tools+=sum(1 for c in d.get("message",{}).get("content",[]) if c.get("type")=="tool_use")
    if d.get("type")=="result": st=("error" if d.get("is_error") else d.get("subtype")); res=d.get("result","") or ""
print(f"status={st} turns={turns} tool_calls={tools} out_tokens={out}"); print("--- Qwen says:"); print(res[:3000])
PY
wc -l index.html 2>/dev/null
