# Benchmarks

Run all of them and write `results/summary.md` (Python must be on PATH). The optional number is how many times each program runs:

```
topaz benchmarks/run.tpz 3
```

| Path | Contents |
|---|---|
| `run.tpz` | the benchmark runner |
| `cases/` | whole programs, a `.tpz` and a `.py` with the same name and output |
| `kernels/` | single functions as plain, `@Native` and `@Kernel`, timed inside the program |
| `results/` | the generated summary |
| `tools/checks/` | correctness fuzzers and regression checks (`python tools/checks/verify.py <topaz>`) |
| `tools/profiling/` | diagnostic helpers |

To add a benchmark, drop the pair of files into `cases/`. A kernel prints `interp|result|nanoseconds`, `native|...` and `kernel|...`; its `.py` prints `python|result|nanoseconds`.
