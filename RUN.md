# How to run Qwen 4 35B on a 16 GB card

This is what we did on our PC, with the settings that worked and the numbers we measured. Two ways are covered: plain llama.cpp and Strata. Strata was about twice as fast on this card.

Every number was measured on this PC on 9 and 10 December 2026. Each test is one run, or an average of four short prompts where it says so.

## The PC

| | |
|---|---|
| Graphics card | RTX 4070 Ti Super, 16 GB |
| CPU | Intel i9-14900K |
| System RAM | 32 GB |
| System | Windows 11 |
| Model disk | NVMe (see the note on disks below) |

## 1. Get the files

Model: `unsloth/Qwen4-35B-A3B-GGUF` on Hugging Face, build `UD-IQ3_XXS` (about 3 bits per weight).

| File | Size |
|---|---|
| `Qwen4-35B-A3B-UD-IQ3_XXS-00001-of-00002.gguf` | 17.21 GB |
| `Qwen4-35B-A3B-UD-IQ3_XXS-00002-of-00002.gguf` (the n-gram table) | 11.52 GB |
| `mmproj-BF16.gguf` (only for picture input) | 0.9 GB |

- **Use a download that can resume.** Our plain download restarted from zero after a dropped connection. A loop that resumes and aborts a stall fixed it. The script we used on the Mac is [setup/download.sh](setup/download.sh).
- **Check the checksums** against the model page after the download.
- **Keep the model on a fast disk.** From NVMe the model loaded in 19 seconds. From a USB drive (about 37 MB/s) it took 7.5 minutes.
- Part 1 was replaced on Hugging Face on 7 December with an updated draft head. Our llama.cpp tests used the older 4 December file.

## 2. Way A: plain llama.cpp

Build: llama.cpp **13101 for CUDA 12.4** (Windows release from `ggml-org/llama.cpp`), plus its CUDA runtime download.

### Settings that worked

Shared by all presets:

| Setting | Value | Why |
|---|---|---|
| GPU layers | all layers offloaded | |
| Expert weights | part of them kept in system RAM, set by hand (table below) | the file is bigger than the card |
| Threads | 8 | 111.6 tok/s, against 109.1 with 6 and 108.7 with 12 |
| Request slots | 1 | one is enough for one user |
| Draft decoding (MTP) | on, 1 draft token | added 15 to 20 tok/s; 2 or 3 draft tokens were slower at temperature 1.0 |
| Minimum draft confidence | none | setting one dropped speed from about 131 to 98 |
| Loading | direct I/O | same speed as memory mapping, about 8 GB less RAM held |
| Sampling | temperature 1.0, top-p 0.95, top-k 20 | the server defaults |

Presets (with the picture file loaded):

| Window | Layers with experts in RAM | GPU expert cache | Context cache | Speed when tuned |
|---|---|---|---|---|
| 64K | 28 | 3,200 MiB | full precision | about 124 tok/s |
| 128K | 34 | 3,800 MiB | full precision | about 110 tok/s |
| 256K | 35 | 2,700 MiB | 8-bit | about 99 tok/s |

The launcher on the PC is a PowerShell script that holds these presets. It is not in this repo yet, so we do not list flag names for the expert split and the GPU cache here: we will not guess them. The flags we can show for certain are the ones in our Mac script, [speed/mac-m4-pro/run_here.sh](speed/mac-m4-pro/run_here.sh):

```bash
llama-server -m <part 1 of the model> \
  -np 1 -c 65536 -ctk q8_0 -ctv q8_0 -fa on \
  --spec-type draft-mtp --spec-draft-n-max 1 \
  --alias qwen4-35b-a3b --host 127.0.0.1 --port 8090
```

`-np` is the number of slots, `-c` the window, `-ctk`/`-ctv` the context cache precision, `--spec-type draft-mtp` the built-in draft decoding and `--spec-draft-n-max` the number of draft tokens.

### What tuning taught us

| Finding | Evidence |
|---|---|
| Speed is limited by VRAM, not RAM | every setup past about 15.95 GB of VRAM fell to 60 to 75 tok/s; RAM always had 8 GB or more free |
| Setting the GPU/RAM split by hand beats automatic placement | 64K: 72 tok/s automatic, 120 to 124 tuned |
| A bigger window costs VRAM | about 1.6 to 1.85 GB per 64K at full precision; at 256K the context cache is stored at 8-bit to make room |
| A task started by Windows Task Scheduler runs at below-normal priority | 78 tok/s until the task was set to normal priority |
| Picture input costs a little speed | about 104 tok/s without the picture file at 256K, about 99 with it |
| More system RAM would not make this setup faster | the limit is the 16 GB of VRAM |
| 448K is too much for this 3-bit file on llama.cpp | exact recall was correct at 123K and 248K tokens, wrong at 435K; reading 435K took 7.4 to 8.1 minutes |

If speed drops to 60 to 70 tok/s after a reboot, other apps have taken the last VRAM. Headroom at 256K was only 0.8 to 0.9 GB. The 128K preset is the fix.

## 3. Way B: Strata

Strata is an open-source (MIT) local inference engine and app: GitHub `Niko1221/Strata`. It supports this exact model file.

Versions we ran: Strata Terminal 0.1.78 (app 0.2.29), engine 0.1.77 for CUDA 13.

What happened, in order:

1. **Install.** We read the installer script first, then ran it. It needed no admin rights. Release checksum and signature were verified.
2. **Model files.** Strata first rejected our model folder. Its own table lists the exact files by size and checksum, so we hard-linked our three files into its folder under the names it expects. No second download, no extra disk for the model.
3. **Engine download.** 695 MB from GitHub. It kept stalling; we finished the same partial file with a resume loop and the checksum matched.
4. **First start.** Strata verified the model files and wrote about 17.5 GB of prepared files in about a minute.
5. **Draft layer.** Off by default for us. Switching it on downloaded about 1.6 GB of draft-layer weights. This is the biggest single speed gain (table below).
6. **Disk.** About 20.7 GB of new data in total.

Commands (we ran them through a small wrapper script that keeps all of Strata's state in one folder):

```powershell
strata launch --preset "qwen4-256k" --mtp on --yes --no-tui
strata launch --status
strata launch --stop --preset "qwen4-256k"
```

The preset we serve on the home network:

| Setting | Value |
|---|---|
| Window | 256K (262,144 tokens) |
| Picture input | on |
| Draft layer | on |
| Port | 8080 |
| Network access | on, home network only |
| API key | none |
| Extra model name | `qwen4-35b-a3b`, so apps set up for llama.cpp need no change |
| Sampling defaults | the same as llama.cpp: temperature 1.0, top-p 0.95, top-k 20 |

Everything else was left on Strata's own automatic settings. Server start to ready: 53 to 75 seconds (llama.cpp: about 15).

Notes:

- Strata keeps most of the context memory in system RAM and compresses it to 8 bits.
- Its log said it was 2.25 GB of RAM short of its fastest memory mode. Forcing that mode gave 176.6 and 193.0 tok/s against 173.7 and 190.3, which is inside run-to-run variation. We left it off.
- Both engines cannot share the card. Stop one before starting the other.

## 4. llama.cpp against Strata on this card

Same model files, picture input loaded, same test script sending the same requests to each server. llama.cpp used the tuned presets above. Strata used its automatic settings with the draft layer on.

Writing speed in tokens per second, average of four prompts of 400 tokens each:

| Engine | Window | Temp 1.0 | Temp 0 | 1,500-token answer | VRAM used (MiB) | RAM left free |
|---|---|---|---|---|---|---|
| Strata | 64K | 180.1 | 199.6 | 188.9 | 14,755 | not recorded |
| llama.cpp | 64K | 116.7 | 115.2 | 112.5 | 15,241 | 13.1 GB |
| Strata | 128K | 171.9 | 202.2 | 184.2 | 14,681 | not recorded |
| llama.cpp | 128K | 111.0 | 114.8 | 110.6 | 15,361 | 10.7 GB |
| Strata | 256K | 173.7 | 190.3 | 179.4 | 14,743 | 10.8 GB |
| llama.cpp | 256K | 92.3 | 93.4 | 92.2 | 15,529 | 9.5 GB |
| Strata | 512K | 164.6 | 188.1 | not run | 14,539 | 8.4 GB |
| Strata, draft layer off | 256K | 125.0 | 136.9 | 130.2 | 14,722 | 12.5 GB |

VRAM is the whole card (16,376 MiB), including about 1,100 MiB used by the Windows desktop.

Long prompts with exact recall. The prompt is thousands of numbered records, each with a random code; the model must return the code of one record:

| Prompt | Engine | Time to first word | Reading speed | Recall | Follow-up starts in |
|---|---|---|---|---|---|
| 59,630 tokens | Strata 256K | 11.2 s | 5,307 tok/s | correct | 2.7 s |
| 59,630 tokens | llama.cpp 256K | 56.7 s | 1,052 tok/s | correct | not measured |
| 238,415 tokens | Strata 256K | 43.3 s | 5,507 tok/s | correct | 2.9 s |
| 238,415 tokens | llama.cpp 256K | 233.6 s | 1,020 tok/s | correct | 0.8 s |
| 435,111 tokens | Strata 512K | 113.0 s | 3,849 tok/s | correct | 3.8 s |
| about 435K tokens | llama.cpp 448K (the day before, another script) | 7.4 to 8.1 min | about 900 tok/s | wrong | not measured |

Pictures and start-up:

| Check | llama.cpp | Strata |
|---|---|---|
| 720p test picture (3 shapes, 3 lines of text) | all 6 checks correct, about 930 tokens, about 2 s | all 6 checks correct, 325 tokens, 0.6 s |
| 4K test picture (same content) | all 6 checks correct, 2,123 tokens, 3.2 s | all 6 checks correct, 325 tokens, 0.3 s |
| Where the picture reader runs | on the GPU, 0.86 GB of VRAM | on the CPU, about 1 GB of RAM |
| Thinking switched off per request | works | works |

What this comparison does not show:

- Strata gives every picture 325 tokens, where llama.cpp gives a 4K picture 2,123. Both passed our test, but we did not test fine detail in large pictures.
- Answer quality was only checked through exact recall and the picture test.
- The draft layers differ. Strata used Qwen's updated draft layer of 7 December and drafts up to 3 tokens. llama.cpp used the older draft head inside the 4 December file, with 1 draft token.
- Strata's own log says the GPU part of its context memory can round slightly differently from the CPU part.

Other numbers in this repo come from a second test, run from a Mac over the network with one prompt per size ([speed/pc](speed/pc)). That one gave 196 to 219 tok/s on Strata with an empty window, and 121 on llama.cpp on day one at 64K. The two tests use different prompts and settings, so the numbers differ a little. They agree on the shape.

## 5. Serve it on the home network

- **Firewall.** One inbound rule: TCP 8080, the server's own process only, local subnet only. Windows may create wider rules by itself when you click "Allow" on its pop-up. We removed those.
- **No API key** on the server. That is why it stays on the home network only.
- **Start at sign-in.** A scheduled task runs the launcher 20 seconds after sign-in. Set the task to normal priority (see the tuning table).
- **A Strata update** moves its server process to a new folder, so the firewall rule has to be refreshed after an update.
- The PC's address comes from the router, so it can change.

Check it from another machine (`pc` is the PC's address):

```bash
curl http://pc:8080/health
```

Tokens per second, from a Mac or Linux terminal:

```bash
curl -s http://pc:8080/v1/chat/completions -H "Content-Type: application/json" -d '{"messages":[{"role":"user","content":"Explain how a hash map works in about 200 words."}],"max_tokens":400}' | grep -o '"predicted_per_second":[0-9.]*'
```

Tokens per second, from PowerShell on the PC:

```powershell
$r = Invoke-RestMethod 'http://pc:8080/v1/chat/completions' -Method Post -ContentType 'application/json' -Body '{"messages":[{"role":"user","content":"Explain how a hash map works in about 200 words."}],"max_tokens":400}'; "{0:N1} tokens/s generation ({1} tokens) | {2:N1} tokens/s prompt reading" -f $r.timings.predicted_per_second, $r.timings.predicted_n, $r.timings.prompt_per_second
```

A big-window test, about 58,000 tokens (PowerShell). Change `$n` for the size: 500 is about 15,000 tokens, 4000 about 117,000, 8000 about 234,000.

```powershell
$n=2000; $text=(1..$n | ForEach-Object { "Record ${_}: bin $(Get-Random -Maximum 999) holds $(Get-Random -Minimum 100 -Maximum 9999) crates, checked by agent $(Get-Random -Minimum 1000 -Maximum 9999)." }) -join "`n"; $body=@{messages=@(@{role='user';content="$text`n`nHow many records are listed above? Answer in one sentence."});max_tokens=300;cache_prompt=$false} | ConvertTo-Json -Depth 5; $r=Invoke-RestMethod 'http://pc:8080/v1/chat/completions' -Method Post -ContentType 'application/json' -Body $body -TimeoutSec 1800; "prompt: {0:N0} tokens read in {1:N1} s = {2:N0} tokens/s | generation: {3:N1} tokens/s" -f $r.timings.prompt_n, ($r.timings.prompt_ms/1000), $r.timings.prompt_per_second, $r.timings.predicted_per_second
```

Tiny prompts make reading look slow: every request has about 0.25 to 0.5 seconds of fixed overhead. Measure reading with a few thousand tokens or more.

## 6. Connect an agent

The server speaks the OpenAI format at `http://pc:8080/v1` and the Anthropic format at `http://pc:8080`. Model name: `qwen4-35b-a3b`.

- **pi:** put [setup/pi-models.json](setup/pi-models.json) in `~/.pi/agent/models.json`. Set `contextWindow` and `input` by hand, or pi shows a 66k window and refuses pictures.
- **Claude Code:** run [setup/claude-pc.sh](setup/claude-pc.sh). Claude Code talks the Anthropic format. Strata offers it, and so did our llama.cpp build on the Mac.
- **Keep the first prompt small.** OpenCode with our usual plugins sent 104,833 tokens in its first request, more than a 64K window holds.

## 7. On a Mac

The 3-bit file does not fit in 16 GB of unified memory, and on a 24 GB Mac we ran a 2-bit file. The run script with the best of 30 settings, and all 30 rows, are in [speed/mac-m4-pro](speed/mac-m4-pro).
