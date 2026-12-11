# The PC session, in order

What we did on the PC on 9 and 10 December 2026, step by step. Times are the PC's local time. Settings and benchmark tables are in [../RUN.md](../RUN.md).

## 9 December, evening, into the night

| Time | What happened |
|---|---|
| 20:55 | Found the model folder with only part 1 of 2 (17.21 GB). Part 2 (11.52 GB) was missing. The checksum showed part 1 was the original 4 December upload. The model sat on a USB drive that read at about 37 MB/s, so it moved to the NVMe drive. llama.cpp was not installed. |
| 21:12 | Downloaded llama.cpp build 13101 for CUDA 12.4 (377 MB) and its CUDA runtime (391 MB). Checksums matched. Copied part 1 to NVMe: it loads in 19 seconds there, against 7.5 minutes from the USB drive. Downloaded part 2. The first try restarted from zero after a dropped connection and then stalled, so we switched to a download that resumes and retries. Wrote a benchmark harness that starts a server with given settings and records speed, VRAM and RAM. |
| evening | Tuning at a 16K test window. Automatic settings: 76.6 tok/s. GPU/RAM split set by hand: about 112. Past about 15.95 GB of VRAM, speed collapsed to about 70. 8 threads beat 6 and 12. One slot is enough. Built-in draft decoding (MTP) added 15 to 20 tok/s. |
| 23:43 | Moved to a 64K window: 72 tok/s automatic, 120 to 124 tuned. Experts of 26 layers in RAM, a 3.2 GB GPU cache, 1 draft token, direct-I/O loading. A 64,389-token prompt was read at about 1,390 tok/s and the requested record was quoted exactly. |
| 00:08 | Firewall rule added: inbound TCP 8080, the server program only, local subnet only. Server hosted on the home network: chat page, and an OpenAI-compatible API at `/v1` under the model name `qwen4-35b-a3b`, no API key. |
| 00:32 | Added a 128K preset: about 113 tok/s. A 123,316-token prompt was read at about 1,137 tok/s with correct recall. Question: would more system RAM help? No. The limit is the 16 GB of VRAM. |
| 00:47 | Tried 448K. It loads. Short-prompt speed: 33 to 45 tok/s with a full-precision context cache, 85 with 8-bit, about 99 with 4-bit. Recall was correct at 123K and 248K tokens but wrong at 435K. Reading 435K took 7.4 to 8.1 minutes. Rejected. |
| 01:21 | Added a 256K preset with an 8-bit context cache: about 110 tok/s on short prompts, 84 with the window nearly full, 15.0 GB of VRAM. A 247,774-token prompt was read in 3.9 minutes with correct recall. |
| 01:37 | 256K became the default. A scheduled task starts the server 20 seconds after sign-in. Task Scheduler ran it at below-normal priority (78 tok/s) until the task was set to normal. |
| 02:08 | Picture input: the vision file was missing. Downloaded `mmproj-BF16.gguf` (0.9 GB). It takes 0.86 GB of VRAM, so all three presets were tuned again with it loaded: 64K about 124, 128K about 110, 256K about 99 tok/s. A 720p and a 4K test picture were read correctly. |

## 10 December, afternoon

| Time | What happened |
|---|---|
| 13:39 | The PC had rebooted. The auto-start task brought the server up by itself. |
| 13:42 | Reading speed looked low on tiny prompts. Measured at six sizes: every request has about 0.25 to 0.5 s of fixed overhead. From a few thousand tokens up, llama.cpp reads at about 1,070 tok/s. |
| 13:55 | Installed Strata. Read its installer script first. It rejected the model folder until the three files were hard-linked under the names its own table expects. Its 695 MB engine download kept stalling and was finished with a resume loop. It verified the model, wrote 17.5 GB of prepared files in about a minute and served on a local port. llama.cpp was stopped for the tests: both engines cannot share the card. |
| 14:28 | Strata as it set itself up, draft layer off: 125 and 137 tok/s at 256K. Draft layer on (a 1.6 GB download): 174 and 190. Ran the full comparison on both engines. Tested Strata's all-in-RAM memory mode: no real gain. |
| 15:24 | Switched the home server to Strata: 256K, pictures, draft layer on, port 8080, no API key, extra model name `qwen4-35b-a3b` and the same sampling defaults, so apps need no change. Checked through the network address: 177.4 and 193.4 tok/s, a 59,630-token prompt read in 11.1 s with correct recall, both test pictures correct. |
| 15:35 | Firewall: one rule for Strata's server process, TCP 8080, local subnet only. New auto-start task for Strata; the llama.cpp task was disabled, not deleted. Started through the task: ready in 53 seconds. Final check: 175.6 and 188.3 tok/s, 14,659 MiB of VRAM in use, 11.5 GB of RAM free. |
| 15:40 | Removed two wide firewall rules that Windows had created by itself (any port, any address). |

## Problems hit

| Problem | What fixed it |
|---|---|
| Model download restarted from zero, then stalled | a loop of resumable downloads that abort a stall; checksum verified |
| Auto-started server ran at below-normal priority (78 tok/s) | task set to normal priority, and the launcher enforces it |
| 448K window gave a wrong answer when filled | rejected, no 448K preset |
| Strata rejected the existing model folder | its own table pins the exact files; hard-linked them under the names it expects |
| Strata's engine download kept stalling | stopped its downloader at 83% and completed the same partial file with a resume loop; checksum matched the release |

## Still open

- The llama.cpp model file has the older draft head. Updating it is a 17.2 GB download we did not do.
- llama.cpp reports video input as available. Never tested.
- 3 bits per weight is on the low side for quality. We did not compare answer quality between engines beyond exact recall and the picture test.
