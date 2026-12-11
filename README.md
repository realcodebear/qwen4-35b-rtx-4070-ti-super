# Qwen 4 35B on one 16 GB gaming card

Notes, settings, scripts, speed tests and scenes from the Code Bear video about running Qwen 4 35B on an RTX 4070 Ti Super.

People told us a rented GPU is not really local. So this time the model ran on a normal gaming PC at home. This repo holds everything we wrote down while doing it.

**Want to run it yourself? Start with [RUN.md](RUN.md):** the files, the settings for llama.cpp and Strata, the commands, and a benchmark of both on this card.

![Autumn Valley Railway, round 9](pictures/railway_round09.jpg)

## The short version

| | |
|---|---|
| Card | RTX 4070 Ti Super, 16 GB |
| CPU, system | Intel i9-14900K, Windows 11 |
| System RAM | 32 GB |
| Model | Qwen4-35B-A3B, 3-bit file `UD-IQ3_XXS` (3.06 bits per weight, 28.7 GB on disk) |
| Server | Strata (engine 0.1.77), one slot, pictures on, draft layer on |
| Window | 262,144 tokens |
| Write speed | 196 to 219 tokens a second with an empty window, 165 with 235k tokens inside |
| Read speed | about 4,700 to 5,800 tokens a second |
| Agents that worked | pi, Claude Code |

The file is bigger than the card's memory (28.7 GB against 16 GB), so part of the model sits in system RAM. With Strata the card held about 14.7 GB and the PC still had about 11 GB of RAM free. It wrote at about 200 tokens a second.

All numbers come from our own logs. Every speed test is one run per size, so read them as a shape and not as a benchmark.

## What we did not test

- **Answer quality.** We checked exact recall on long prompts and a picture test. We did not compare the wording or reasoning of the two engines.
- **Why Strata is faster.** We measured it, we did not take it apart. With its draft layer off Strata wrote at 125 tokens a second at 256K, with it on at 174. Tuned llama.cpp wrote at 92.
- **Other cards.** Everything here is one PC.

## How we ran it, step by step

`pc` in every file stands for the PC's address on the home network. Put your own address there, or add a `pc` line to your hosts file.

### Step 1: plain llama.cpp

Day one. The PC served the 3-bit file with plain llama.cpp (build 13101, CUDA 12.4), tuned by hand: 65,536 token window, one slot, no pictures yet. The settings are in [RUN.md](RUN.md).

First test: 327 tokens in 2.7 seconds = **121 tokens a second**.

Raw replies from the server: [setup/server-replies.md](setup/server-replies.md).

### Step 2: an agent

**OpenCode failed.** With our normal config, its first request was 104,833 tokens. The window was 65,536, so the server refused it. The cause was on our side: a plugin (`oh-my-openagent`) and a tool server in the config made the first prompt huge.

**pi worked.** It needs one provider entry: address, model id, window size and max output. See [setup/pi-models.json](setup/pi-models.json). It goes in `~/.pi/agent/models.json`. With that, pi wrote a small Python file and ran it on the first go.

### Step 3: the full window

The server came back with the full 262,144 token window. pi still showed 66k until we changed `contextWindow` by hand.

Later pi said the model "doesn't support image input". Same file, same fix: `"input": ["text", "image"]`.

### Step 4: Strata

Day two. The same card served the same 3-bit file through Strata, with pictures switched on.

| tokens already in the window | read tok/s | write tok/s | wait for first token |
|---|---|---|---|
| 44 | n/a | 196.4 / 218.7 | 0.38 / 0.06 s |
| 12,246 | 4,667.5 | 171.6 to 186 | 2.69 s |
| 58,689 | 5,762.1 | 194.5 to 200 | 10.32 s |
| 146,639 | 5,245.0 | 172.2 | 28.17 s |
| 234,729 | 4,921.6 | 165.3 | 48.23 s |

- 196 to 219 against 121 on day one is 62 to 81% faster. A like-for-like test on the PC itself, same prompts and same 256K window, gave 174 against 92: see [RUN.md](RUN.md).
- Writing stays fast when the window is full. Waiting does not: the first word takes 48 seconds at 235k tokens, because the model has to read everything first.
- A photo of a blue paper boat was described correctly in 6.8 seconds.

Test script and table: [speed/pc](speed/pc).

### The same model on our Macs

| Machine | File | Engine | Write tok/s |
|---|---|---|---|
| M1 Pro, 16 GB | 2-bit `IQ2_XXS` | llama.cpp | 28.5 |
| M1 Pro, 16 GB | 3-bit `IQ3_XXS` | Strata | 5 |
| M4 Pro, 24 GB | 2-bit `UD-IQ2_XS` | llama.cpp, first try | 47 |
| M4 Pro, 24 GB | 2-bit `UD-IQ2_XS` | llama.cpp, best of 30 settings | 52 prose / 62 code |

- The Macs ran smaller 2-bit files, so this is not a same-file comparison with the PC.
- The 3-bit file does not fit in 16 GB. The Mac kept reading it from the disk, and speed fell to 5.
- One wrong switch on the M4 Pro, flash attention off, dropped it to 9.

All 30 settings with their speeds, and the run script with the best ones: [speed/mac-m4-pro](speed/mac-m4-pro).

### Step 5: Claude Code

Strata also speaks Claude's API format. A few lines point Claude Code at the PC: [setup/claude-pc.sh](setup/claude-pc.sh).

What the lines do:

- `ANTHROPIC_BASE_URL`: the PC's address.
- The model name for every tier (Opus, Sonnet, Haiku, subagents), so nothing asks for a model the PC does not have.
- `API_TIMEOUT_MS=3600000`: a long timeout, for long answers.
- `CLAUDE_CODE_MAX_CONTEXT_TOKENS=200000`: a cap on the window.
- `--strict-mcp-config`: no tool servers, so the prompt stays small. This is the lesson from OpenCode in step 2.

## What hours of real work taught us

- **Thinking takes most of the tokens.** In round 0 of the railway, about 79% of the output was thinking (counted by characters).
- **Long sessions fill the window.** The windmill session reached 249,586 tokens after three hours. pi then squeezed the history, and the next request sent 29,771.
- **Pictures cost a lot.** The same railway scene in one pi session, with 30 screenshots a round, peaked at 224,289 tokens in 48 minutes.
- **A fresh session is cheap.** At about 5,000 tokens a second, the model reads a 20,000 token brief in about 4 seconds. So we started a new session every round.
- **The home network drops.** The windmill session had 18 failed requests, mostly connect timeouts. The round runner now waits for the PC and resumes the same session: [run_round.sh](scenes/railway/harness/run_round.sh).
- **It fixes what it can see.** A broken shape named in words was fixed in one round (houses, church, birds). Faults that only show in a picture took three or four rounds and came back (mountain shape, snow, reflections, grass). The model said "done" without looking.
- **So we gave it eyes.** [look.mjs](scenes/railway/harness/look.mjs) opens the page in a real browser, counts errors, measures frame rate and saves pictures of named camera views. The model runs it and opens the pictures itself. [RULES.md](scenes/railway/RULES.md) holds the standing rules, grown one rule at a time from real faults.

## The three scenes

Qwen wrote every line of the scene code. Each scene is one HTML file with three.js loaded from a CDN, so you need to be online. **See them live: https://realcodebear.github.io/qwen4-35b-rtx-4070-ti-super/**

Or open a file in a browser, or serve the folder:

```bash
python3 -m http.server 8000
```

### 1. Lighthouse Island at Dusk

![Lighthouse](pictures/lighthouse.jpg)

- Agent: pi. One long prompt (13,023 characters), then three lists of changes.
- The first complete file came back in 34 seconds (7,253 tokens at 211 tok/s) and ran on the first try.
- 40 minutes from the first prompt to the last answer, most of it us looking.
- Files: [scene](scenes/lighthouse/index.html), [every message we sent](scenes/lighthouse/prompts.md), [the four versions](scenes/lighthouse/versions).

### 2. Windmill Sky Island

![Windmill](pictures/windmill.jpg)

- Agent: pi. One prompt (10,763 characters), then "keep going in a loop".
- 4 hours 9 minutes, 415 answered turns, 264,429 output tokens, 87 edits to the file.
- It wrote its own screenshot script ([shot.js](scenes/windmill/shot.js)) and took 916 pictures.
- We stepped in a few times: the fan was not joined to the mill, the river did not flow from the lake, the waterfall needed more volume.
- Files: [scene](scenes/windmill/index.html), [every message we sent](scenes/windmill/prompts.md).

### 3. Autumn Valley Railway

![Railway town](pictures/railway_round09_town.jpg)

The rule of this test: **the reviewer writes words only, and Qwen writes all the code.** Claude looked at each round and wrote the next prompt in plain words, with no code. Claude Code (pointed at the PC) was the agent. Every round is a fresh session.

| round | minutes | turns | lines | console errors | what happened |
|---|---|---|---|---|---|
| 00 | 39 | 409 | 2,528 | 0 | first build, low-poly |
| 01 | 33 | 438 | 2,745 | 0 | all listed faults fixed; the goal becomes a realistic look |
| 02 | 30 | 400 | 3,365 | 0 | land and rock; two faults came back |
| 03 | 12 | 125 | 4,000 | 0 | stopped by us halfway |
| 04 | 11.4 | 240 | 4,497 | 343 | page broken: a grass wind value was empty |
| 05 | 68 | | 5,232 | 0 | first round with `look.mjs` and `RULES.md`; stopped by us |
| 06 | 45.8 | 697 | 5,297 | 0 | track becomes a loop, mountains become one range |
| 07 | 70.9 | 884 | 6,807 | 0 | houses with life, vintage steam train, follow cameras |
| 08 | 81.5 | 929 | 8,441 | 0 | 502 trees, roads, 13 vehicles, level crossing |
| 09 | 111.2 | 1,202 | 9,513 | 0 | broad summits, stone castle, walking people |
| 10 | 32.9 | 495 | 9,521 | 0 | rugged mountains, better car bodies |
| 11 | 93.8 | 1,010 | 9,920 | 0 | stray beams removed, triangles cut from 5.57M to 2.86M |

The reviewer's notes for each round are in [scoreboard.tsv](scenes/railway/scoreboard.tsv). The video tells the story up to round 5 and shows footage of round 9.

Round by round, same camera:

| | | | | |
|---|---|---|---|---|
| ![0](pictures/railway_progress/round00.jpg) 0 | ![1](pictures/railway_progress/round01.jpg) 1 | ![2](pictures/railway_progress/round02.jpg) 2 | ![3](pictures/railway_progress/round03.jpg) 3 | ![4](pictures/railway_progress/round04.jpg) 4 |
| ![5](pictures/railway_progress/round05.jpg) 5 | ![6](pictures/railway_progress/round06.jpg) 6 | ![7](pictures/railway_progress/round07.jpg) 7 | ![8](pictures/railway_progress/round08.jpg) 8 | ![9](pictures/railway_progress/round09.jpg) 9 |

- Files: [latest scene (round 11)](scenes/railway/index.html), [every round's file](scenes/railway/rounds), [every prompt](scenes/railway/prompts), [the harness](scenes/railway/harness), [pictures the tool took](scenes/railway/look), [scores](scenes/railway/scores).
- Extra cameras from round 7 on: add `?view=train`, `?view=coach` or `?view=car` to the address.
- `prompts/round12.txt` is there too. Round 12 did not run: the PC was off the network.
- The same scene built in one pi session, with no reviewer: [scenes/railway-one-session](scenes/railway-one-session).

### Bonus: the snake game

The game from the phone clip at the start of the video. One prompt: "create a snake game in browser". [scenes/snake](scenes/snake).

## What is in this repo

| Folder | What |
|---|---|
| [RUN.md](RUN.md) | how to run it: files, settings, commands, llama.cpp against Strata |
| [setup](setup) | pi provider entry, Claude Code launcher, download script, raw server replies |
| [speed](speed) | PC speed test script and table; Mac run script and all 30 test rows |
| [scenes](scenes) | the scenes, every prompt, the railway harness, rules and scores |
| [notes](notes) | the PC session in order, our facts file with a source per number, the video script, the comments that started it |
| [pictures](pictures) | stills used on this page |

Not in the repo: the model file, the raw agent logs (about 1 GB), the 916 windmill screenshots, and the video project itself (footage, voice, music).

## Credits

- Scenes: written by Qwen 4 35B on our PC.
- Railway review prompts, `look.mjs`, `RULES.md` and the round runner: written by Claude as the reviewer. No scene code.
- three.js is loaded from unpkg and jsDelivr.
