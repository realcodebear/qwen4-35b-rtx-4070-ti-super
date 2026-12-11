# What the server said about itself

Copied from the server's own replies. `pc` stands for the PC's address on the home network.

## Day one: plain llama.cpp (2026-12-09)

`GET /v1/models`

```json
{
  "id": "qwen4-35b-a3b",
  "owned_by": "llamacpp",
  "meta": {
    "vocab_type": 2,
    "n_vocab": 248320,
    "n_ctx": 65536,
    "n_ctx_train": 1048576,
    "n_embd": 2048,
    "n_params": 56376690560,
    "size": 28724215296,
    "ftype": "IQ3_XXS - 3.0625 bpw"
  }
}
```

`GET /props` (picked lines)

```
"n_ctx": 65536,
"total_slots": 1,
"model_alias": "qwen4-35b-a3b",
"model_ftype": "IQ3_XXS - 3.0625 bpw",
"modalities": {"vision": false, "video": false, "audio": false},
```

First test request (usage and timings from the reply)

```
USAGE: {'completion_tokens': 327, 'prompt_tokens': 44,
        'total_tokens': 371}
TIMINGS: {'prompt_n': 31, 'prompt_ms': 503.771,
          'predicted_n': 327, 'predicted_ms': 2700.127,
          'predicted_per_second': 120.7350617211709,
          'draft_n': 174, 'draft_n_accepted': 152}
```

327 tokens in 2,700 ms = 120.7 tokens a second.

## Day two: Strata (2026-12-10)

`GET /health`

```json
{
  "status": "ok",
  "max_context": 262144,
  "model": "qwen4-35b-a3b-ud-iq3_xxs",
  "family": "qwen4",
  "images": true,
  "api_key": false,
  "loaded": true,
  "service": "strata"
}
```

What we noted from `/v1/models` and `/props`:

```json
{
  "engine": "Strata 0.1.77",
  "file": "trunk40-UD-IQ3_XXS.gguf",
  "file_gb": 31.4,
  "card": "RTX 4070 Ti Super",
  "vram_gb": 16,
  "ram_gb": 32,
  "ctx": 262144,
  "slots": 1
}
```

Defaults reported by `/props`: temperature 1.0, top_p 0.95, top_k 20.

## OpenCode on day one (its own log)

```
timestamp=2026-12-09T18:43:03.793Z level=INFO  message=created slug=sunny-wizard version=1.19.5
timestamp=2026-12-09T18:43:10.713Z level=ERROR message="stream error" providerID=pc modelID=qwen4-35b-a3b
Error: request (104833 tokens) exceeds the available context size (65536 tokens), try increasing it
```
