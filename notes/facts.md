# Facts file: Qwen 4 35B on the RTX 4070 Ti Super (our own tests)

Note: this file was written on the Mac side, before we had the log from the PC itself. Where it says something is not known (launch settings, memory split, draft decoding), see [../RUN.md](../RUN.md).

Every number here comes from our own logs. Source file is named per fact.

## The machine and the server
- Card: RTX 4070 Ti Super, 16 GB. System RAM: 32 GB. (user's words, 2026-12-10)
- Server: Strata 0.1.77, `http://pc:8080`. (`/health`: service strata, max_context 262144, images true)
- Model: Qwen4-35B-A3B, 3-bit, file `trunk40-UD-IQ3_XXS.gguf`. Strata lists the size as 31.4 GB. (`/v1/models`, Strata MAC.md size list)
- Context 262,144 tokens, 1 slot, vision on, no key. Defaults: temperature 1.0, top_p 0.95, top_k 20. (`/props`)
- NOT known: exact launch line on the PC, GPU layer split, MTP on or off, VRAM and RAM in use. Ask the user or leave out.

## Speed test (scratchpad `speed/tps.py`, 2026-12-10, one run each, short test twice)
| context filled | read tok/s | write tok/s | first token |
|---|---|---|---|
| 44 | n/a | 196.4 / 218.7 | 0.38 / 0.06 s |
| 12,246 | 4,667.5 | 171.6–186 | 2.69 s |
| 58,689 | 5,762.1 | 194.5–200 | 10.32 s |
| 146,639 | 5,245.0 | 172.2 | 28.17 s |
| 234,729 | 4,921.6 | 165.3 | 48.23 s |
- Write speed at 235k context is 165.3, against 196–219 when empty: a drop of about 16–24%.
- Image input: a photo of a blue paper boat was described correctly in 6.8 s (1,046 prompt tokens).

## Scene 1: Lighthouse Island at Dusk (pi session 2026-12-10T10-23-07, file `~/index.html`, 35,061 bytes)
- One three.js file. First prompt 13,023 characters.
- First full file: 7,253 tokens written in 34.3 s = 211 tok/s.
- Then three fix prompts (7,939 / 5,566 / 6,287 chars), each a whole-file rewrite: 15,494 tokens in 66.2 s, 12,489 in 50.9 s, 19,755 in 84.8 s.
- Big writes (2,000+ tokens) averaged 239.6 tok/s over 9 turns.
- Start to last prompt answered: 10:38Z to 11:18Z = 40 minutes, most of it us looking.
- Context at the end of that session: 175,094 tokens.

## Scene 2: Windmill Sky Island (pi session 2026-12-10T11-24-17, folder `~/windmill-sky-island/`)
- One prompt of 10,763 characters, then "keep going in a loop".
- 11:24Z to 15:33Z = 4 h 9 min. 415 answered turns. 264,429 output tokens.
- First file: 32,000 tokens (the output cap) in 157.1 s = 203.7 tok/s.
- 87 edits to `index.html` (79,353 bytes at the end). It wrote its own screenshot script (`shot.js`, 6 edits).
- 916 pictures in `shots/`. Its own round counter reached 105.
- Tools: 188 bash, 182 read, 92 edit, 3 write.
- Biggest context: 201,889 of 262,144.
- 18 failed requests: 16 connect timeouts to the PC, 1 read timeout, 1 reset.
- What we had to tell it: windmill fan not joined to the mill, river must flow from the lake, river "cuts off hard", waterfall needs "10x more volume", sky and clouds more real.

## Scene 3: Autumn Valley Railway (folder `valley-railway-qwen/`, Claude Code headless as the harness)
- Rule of the test: the reviewer writes words only. Qwen writes all the code. Fresh session every round.
- `scoreboard.tsv`:
| round | minutes | turns | lines | console errors | note |
|---|---|---|---|---|---|
| 00 | 39 | 409 | 2,528 | 0 | first build |
| 01 | 33 | 438 | 2,745 | 0 | all 6 listed faults fixed |
| 02 | 30 | 400 | 3,365 | 0 | 2 of 9 faults came back |
| 03 | 12 | 125 | 4,000 | 0 | stopped by us halfway |
| 04 | 11.4 | 240 | 4,497 | 343 in 2 views | page broken: grass wind value empty |
| 05 | running 2026-12-11 03:06 | | | | |
- Finding (reviewer notes): a broken shape named in words was fixed in 1 round (houses, church, birds). Looks-only items took 3–4 rounds and came back (mountain shape, snow, slab squares, reflections, grass), because the model reported them done without seeing them.
- Fix that helped: a tool that takes 12 named views (`look.mjs`) so the model opens the pictures itself.
- Same scene by pi in one long session: `~/autumn-valley/`, 135 turns, 174,422 output tokens, peak context 224,793 of 262,144.

## Same model on our other machines (context only, mostly covered in earlier videos)
- M4 Pro 24 GB, 2-bit, llama.cpp best settings: write 52–62 tok/s, read about 578. (`~/qwen4/logs/here_speed_tests_2026-12-11.txt`)
- M1 Pro 16 GB, 2-bit, llama.cpp: 28.5 write / 278.5 read. Strata on the same Mac with the 3-bit file: 5 tok/s write (file does not fit in memory).

## Added 2026-12-11 for script v5 (full breakdown, seven ways of working)
- Lighthouse versions pulled from the pi session log (write calls): 659 / 890 / 1,011 / 1,166 lines. Copies in `cap/src/lh_v1..v4`.
- Lazy prompt "can you make it look better" (10:41:01Z): answer started 17 s later, one edit call with 9 blocks (fill light, sun halo, sea shimmer, lantern glow, vignette), then its own screenshot and compare. Done by 10:41:44Z.
- Change-list writes: 15,494 tok / 66.2 s = 234.1; 12,489 / 50.9 = 245.3; 19,755 / 84.8 = 232.9 tok/s. Context at the last one: 140,927.
- Windmill, first 30 min: 101 turns, 19 edits, 112,313 output tokens. pi compaction at 14:25:18Z (3 h 1 min in), tokens before: 249,586. The 30 min after it: 142 turns, 34 edits. Failed requests cluster 12:00–13:30Z.
- Windmill fan: user screenshot + "windmill and its fan is disjoint" at 11:47Z, user "looks fixed now" at 11:48Z.
- Railway alone in pi (session 2026-12-10T15-33-34, `~/autumn-valley/`): prompt 15,377 chars, "30 screenshots" per round, first file 31,684 tok in 172.4 s = 183.8 tok/s, 15:33Z–16:21Z = 48 min, 135 turns, 33 edits, its own report says 26 rounds, peak context 224,289.
- Railway with reviewer (Claude Code result lines, output tokens / API seconds): r00 378,977 / 2,068 s = 183; r01 324,008 / 1,999 = 162; r02 309,997 / 1,783 = 174; r04 111,224 / 675 = 165 tok/s. r03 has no result line (stopped). Sum of the four finished rounds: 1,124,206 tokens. Thinking is 79% of round 0's output by characters. Peak context per round 156–167k (harness cap 200k).
- Reviewer prompt sizes: r00 16,938, r01 6,162, r02 5,954, r03 6,048, r04 6,503, r05 5,975 characters. r00+01+02+04 = 35,557.
- Round 5 (look tool + RULES.md), snapshot at 03:55 IST while still running: 53 look.mjs runs, 45 pictures opened (lakelow 17 times), 162 edits. UPDATE when the round ends.
- pi setup: user saw pi run at a 64k window ("why is pi running it at only 64k context"); pi also said the model "doesn't support image input". Fixed in `~/.pi/agent/models.json`: contextWindow 262144, input text + image.

## Added 2026-12-11 for script v6 (how we ran it, step by step)
- Day one (2026-12-09 18:41Z), server `/v1/models` + `/props` + one test: plain llama.cpp (`owned_by: llamacpp`), `n_ctx` 65,536, 1 slot, vision false, `ftype` "IQ3_XXS - 3.0625 bpw", `size` 28,724,215,296 bytes, `n_params` 56,376,690,560. Test: 327 tokens in 2,700 ms = 120.7 tok/s, `draft_n` 174, `draft_n_accepted` 152.
- Model card: "Number of Parameters: 35B with 3B activated, plus 20B n-gram embedding and 2B MTP" (local-ai-king-video/research/facts_model.md row 2b).
- OpenCode with the user's normal config: first request 104,833 tokens against the 65,536 window, refused. Cause: `oh-my-openagent` plugin + a tool server in the config.
- pi: provider entry with address, model id, contextWindow, maxTokens. Wrote and ran `hello.py` (answer 55). pi 0.80.2 then 1.9.0.
- 2026-12-09 ~20:14Z: server back with `n_ctx` 262,144; pi still showed 66k until `contextWindow` was changed by hand. 2026-12-10 08:31Z: pi said the model does not support image input; fixed in the same file.
- 2026-12-10 10:14Z: server reports `Strata 0.1.77`, `trunk40-UD-IQ3_XXS.gguf`, vision true. 196–219 vs 120.7 = 62–81% faster. Engine and settings changed together; cause not isolated.
- Macs: M1 Pro 16 GB llama.cpp IQ2_XXS 28.5 write; Strata IQ3_XXS on it 5 write / 12 read, 251 s before the first word on a 3k prompt. M4 Pro 24 GB UD-IQ2_XS: baseline 46.7–48.4, best of 30 configs 52–53 prose / 61–62 code, flash attention off 8.3–9.2 (`~/qwen4/logs/here_speed_tests_2026-12-11.txt`).
- Claude Code → PC: `qwen4-gpu/claude-pc.sh` (ANTHROPIC_BASE_URL, model name for every tier, API_TIMEOUT_MS 3,600,000, CLAUDE_CODE_MAX_CONTEXT_TOKENS 200,000, `--strict-mcp-config`).
- Not known and not said in the script: the PC's launch line, how the file is split between card and RAM, what changed inside Strata to give the speed-up.

## Added 2026-12-11 for script v7
- Round 5 final (stopped by the user at 04:14 after 68 min; `rounds/round05_partial.html`, 5,232 lines; loop notes say 0 errors in start/town/lake, 61 fps). From `logs/round05.jsonl`: 104 `look.mjs` runs, 95 pictures opened (lakelow 25, lake 10, mountains 7), 212 edits. Our own recording of the file (7 clips, `cap/rw05_*.mp4`) logged no page errors.
- Seen in our round 3 vs round 5 frames: blue sky, snow on about the upper third, lake mirrors rock + waterfall, leafy trees with branching trunks and leaf clusters, taller grass, reflections on the river.
- Phone clip `phone-uploads/20261211_041812.mp4` (32.0 s, 3840x2160 rotated to vertical, user's own voice): "check this out I'm going to send this prompt create a snake game in browser" (0.5–4.4 s), "see how fast it's going" (8.4–10.0), "and there you go we have a snake game in … few seconds. It … didn't even take a minute" (20.4–28.6). Screen: pi 1.9.0, footer 0.0% of 262k, `write ~/snake-game/index.html`, 67 lines. Fumble pauses: 23.20–23.96 and 26.08–27.26 s. Final keeps (frames at 30 fps): 10–692, 736–783, 822–869 = 0.33–23.07, 24.53–26.10, 27.40–28.97 s → 25.87 s. Two mid-sentence pauses cut (22.95–24.6 and 26.0–27.45 s). Source is HDR (HLG); tone-mapped to SDR for `web/assets/v/hook_phone.mp4`. Voice: constant gain +9.4 dB only.
- Comments: `research/comments.md` (7 picked, no names).
- Voice v7 (2026-12-11): ElevenLabs eleven_v4, Code Bear voice, clone 0.95, speed 1.0, seed 11, one request of 8,497 chars. Re-voiced paragraphs 4 (seed 23), 10 (seed 11), 24 (seed 23) for cut-off word endings and 12 (seed 37) for a clearer "Claude Code". vo_qa scan 0 problems. `vo/v7/fixed.wav` 460.1 s; `audio/vo.wav` 531.46 s with the phone intro (25.87 s), four holds (7, 7, 6, 8 s) and a 17 s tail.
- Comment captures: `web/assets/shots/yc_0..5.png`, real YouTube pages in dark theme (tools/yt_comment.mjs), author name and avatar blurred in the page before the shot.

## Added 2026-12-11 by the c6 builder (runs section), all from local logs
- Windmill pi session (`~/.pi/agent/sessions/.../2026-12-10T11-24-17-506Z_*.jsonl`): the 18 failed requests, UTC: 12:01:49 read ETIMEDOUT; 12:02:02, 12:02:17, 12:02:35, 12:38:23, 12:38:35, 12:57:57, 12:58:10, 12:58:24, 12:58:43, 13:01:41, 13:01:54, 13:02:09, 13:02:27 connect timeout; 14:09:51 "Connection error.: read ECONNRESET"; 14:10:03, 14:10:18, 14:10:37 connect timeout. (Two more lines say "Request aborted": those are our own stops, not counted.)
- Same session: compaction at 14:25:18Z, `tokensBefore` 249,586; the next request after it sent 29,771 input tokens. 99 picture reads before the compaction (tool results with an image). Context per request (input + cache) by minute, running max: 59,764 by 10 min, 139,057 by 30, 151,929 by 39, flat until 120 (network drops), 201,257 by 168.
- Railway in pi (session 2026-12-10T15-33-34): the user's loop message says "make sure in every round you take 30 screenshots". `~/autumn-valley/shots/` holds 311 pictures; round 1 = `r1_01 … r1_30` (30).
- Railway round 0 with the reviewer (`logs/round00.jsonl`): thinking blocks 810,434 characters vs text + tool input 210,614 = 79.4% thinking.
- 4 s for a 20,000-token brief: 20,000 / 4,667–5,762 read tok/s (speed table) = 3.5–4.3 s.
