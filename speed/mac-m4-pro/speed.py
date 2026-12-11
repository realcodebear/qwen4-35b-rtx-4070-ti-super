#!/usr/bin/env python3
"""Measure Qwen 4 speed on the local server: read (prompt) and write (generation) tokens per second.
usage: speed.py [label] [n_predict]"""
import json, sys, time, urllib.request
URL = "http://127.0.0.1:8090/v1/chat/completions"
label = sys.argv[1] if len(sys.argv) > 1 else "run"
n = int(sys.argv[2]) if len(sys.argv) > 2 else 600
# long, varied prompt so prompt reading is measurable (~3k tokens); salt defeats the prompt cache
salt = "fixed"
doc = "\n".join(f"{i}. Station {i} on the valley line sits {i*37%211} m above the river; its keeper logs {i*91%53} trains a week and paints the fence {['red','green','white','blue','brown'][i%5]}." for i in range(1, 91))
tasks = {
 "prose": "Write a detailed, original 500-word story about a signal keeper on a mountain railway.",
 "code":  "Write a complete single-file JavaScript module that implements a priority queue, an LRU cache and a debounce helper, each with JSDoc comments and a small usage example.",
}
out = {}
for name, task in tasks.items():
    body = {"model": "qwen4-35b-a3b", "max_tokens": n, "temperature": 0, "seed": 7, "stream": False,
            "chat_template_kwargs": {"enable_thinking": False},
            "messages": [{"role": "user", "content": f"[{salt}-{name}] Notes:\n{doc}\n\n{task}"}]}
    t0 = time.time()
    r = json.load(urllib.request.urlopen(urllib.request.Request(URL, json.dumps(body).encode(), {"Content-Type": "application/json"}), timeout=900))
    tm = r.get("timings", {})
    out[name] = (tm.get("prompt_n"), tm.get("prompt_per_second"), tm.get("predicted_n"), tm.get("predicted_per_second"), time.time() - t0, tm.get("draft_n"), tm.get("draft_n_accepted"))
for k, (pn, pps, gn, gps, wall, dn, da) in out.items():
    d = f" draft {da}/{dn}" if dn else ""
    print(f"{label:28s} {k:5s} read {pn:5d} tok @ {pps:7.1f}/s | write {gn:4d} tok @ {gps:6.1f}/s | {wall:5.1f} s{d}")
