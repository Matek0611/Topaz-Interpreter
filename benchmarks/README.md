# Benchmarks

Run all of them and write `results/summary.md` (Python must be on PATH; Numba is optional, `pip install numba`). The optional number is how many times each program runs:

```
topaz benchmarks/run.tpz 3
```

| Path | Contents |
|---|---|
| `run.tpz` | the benchmark runner |
| `cases/` | whole programs, a `.tpz` and a `.py` with the same name and output |
| `kernels/` | single functions as plain, `@Native`, `@Assembly` and `@Kernel`, timed inside the program |
| `gpu/` | parallel kernels: `@Native`, `@Assembly` and GPU against Python and Numba |
| `results/` | the generated summary |
| `tools/checks/` | correctness fuzzers and regression checks (`python tools/checks/verify.py <topaz>`) |
| `tools/profiling/` | diagnostic helpers |

To add a benchmark, drop the pair of files into `cases/`. A kernel prints `interp|result|nanoseconds`, `native|...`, `asm|...` and `kernel|...`; its `.py` prints `python|result|nanoseconds` and, with Numba installed, `numba|...`.

A `gpu/` pair prints `native|...`, `asm|...` and `gpu|...` from Topaz, and `python|...`, `numba|...` and `parallel|...` (Numba with `prange`) from Python. Numba compile time is not counted.

Comparisons are written as factors: "3.0× faster" takes a third of the time, "3.0× slower" takes three times the time, and "on par" means within 5%.
