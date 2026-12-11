import json, sys, time, urllib.request
URL = "http://pc:8080/v1/chat/completions"
def run(label, prompt, max_tokens):
    body = {"model": "qwen4-35b-a3b", "max_tokens": max_tokens, "stream": True,
            "stream_options": {"include_usage": True}, "temperature": 0.7,
            "messages": [{"role": "user", "content": prompt}]}
    req = urllib.request.Request(URL, data=json.dumps(body).encode(), headers={"Content-Type": "application/json"})
    t0 = time.time(); first = None; last = None; usage = None; timings = None; chunks = 0
    with urllib.request.urlopen(req, timeout=900) as r:
        for line in r:
            line = line.decode().strip()
            if not line.startswith("data:"): continue
            data = line[5:].strip()
            if data == "[DONE]": break
            try: d = json.loads(data)
            except Exception: continue
            if d.get("usage"): usage = d["usage"]
            if d.get("timings"): timings = d["timings"]
            for c in d.get("choices", []):
                delta = c.get("delta", {})
                if delta.get("content") or delta.get("reasoning_content"):
                    now = time.time()
                    if first is None: first = now
                    last = now; chunks += 1
    t1 = time.time()
    pt = (usage or {}).get("prompt_tokens"); ct = (usage or {}).get("completion_tokens")
    out = {"label": label, "prompt_tokens": pt, "completion_tokens": ct,
           "first_token_s": round(first - t0, 2) if first else None,
           "total_s": round(t1 - t0, 2)}
    if first and last and ct and last > first:
        out["write_tok_per_s_wall"] = round(ct / (last - first), 1)
    if first and pt:
        out["read_tok_per_s_wall"] = round(pt / (first - t0), 1)
    if timings:
        out["server_read_tok_per_s"] = round(timings.get("prompt_per_second", 0), 1)
        out["server_write_tok_per_s"] = round(timings.get("predicted_per_second", 0), 1)
        out["server_prompt_n"] = timings.get("prompt_n"); out["server_cache_n"] = timings.get("cache_n")
    print(json.dumps(out), flush=True)
if __name__ == "__main__":
    mode = sys.argv[1]
    if mode == "write":
        run("write-short", "Write a detailed 600 word explanation of how a hash map works, with a small Python example.", 900)
    else:
        n = int(sys.argv[2])
        # unique filler so the prompt cache cannot help
        import random
        random.seed(time.time())
        words = ["alpha","river","stone","lamp","green","engine","paper","cloud","seven","table","mirror","north","copper","signal","garden","window"]
        text = " ".join(random.choice(words) + str(random.randint(0, 9999)) for _ in range(n))
        run(f"read-{n}w", "Here is a list of codes:\n" + text + "\n\nReply with only the word DONE.", 200)
