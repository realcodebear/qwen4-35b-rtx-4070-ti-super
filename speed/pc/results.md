# Speed test on the PC (RTX 4070 Ti Super 16 GB, Strata 0.1.77, IQ3_XXS, 262k window)

2026-12-10. One run per size; the short write test ran twice. Treat it as a shape, not a benchmark.

Commands: `python3 tps.py write` and `python3 tps.py read <words>` (the filler text is random, so the prompt cache cannot help).

| tokens already in the window | read tok/s | write tok/s | wait for first token |
|---|---|---|---|
| 44 | n/a | 196.4 / 218.7 | 0.38 s |
| 12,246 | 4667.5 | 171.6 / 186 | 2.69 s |
| 58,689 | 5762.1 | 194.5 / 200 | 10.32 s |
| 146,639 | 5245 | 172.2 | 28.17 s |
| 234,729 | 4921.6 | 165.3 | 48.23 s |

- Write speed with 235k tokens in the window: 165.3, against 196 to 219 when empty (16 to 24% lower).
- Image input: a photo of a blue paper boat was described correctly in 6.8 s (1,046 prompt tokens).
- Day one, plain llama.cpp, same card and same 3-bit file, 65k window: 120.7 tok/s (see ../../setup/server-replies.md).
