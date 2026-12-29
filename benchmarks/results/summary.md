# Topaz benchmarks

windows x64 · Python 3.13.14 · best of 3 runs · 2026-12-29

Times are in milliseconds, lower is better. **3.0× faster** means a third of the time,
**3.0× slower** means three times the time, and **on par** means within 5%.

## Summary

The typical result is the median of the cases in each group.

| Comparison | Typical | Worst case | Best case | Topaz faster in |
|---|---:|---:|---:|---:|
| Whole programs: Topaz vs Python | 3.0× faster | 2.3× faster | 5.6× faster | 9 of 9 |
| Functions: Topaz @Native vs Python | 7.9× faster | 2.0× faster | 24.0× faster | 5 of 5 |
| Functions: Topaz @Native vs Numba | 2.0× slower | 86.1× slower | 11.9× faster | 1 of 5 |
| Parallel kernels: Topaz GPU vs Python | 792× faster | 9.2× faster | 1393× faster | 4 of 4 |
| Parallel kernels: Topaz GPU vs Numba parallel | 2.8× faster | 16.0× slower | 11.2× faster | 3 of 4 |

## Whole programs

Total run time of a process, including its startup (Python 172 ms, Topaz 63.8 ms).

| Program | Python | Topaz | Topaz vs Python | Topaz, no auto-compile | No auto-compile vs Python | Output |
|---|---:|---:|---:|---:|---:|---:|
| array | 235 | 62.6 | 3.8× faster | 456 | 1.9× slower | ✓ |
| calls | 189 | 62.8 | 3.0× faster | 469 | 2.5× slower | ✓ |
| fib | 157 | 63.0 | 2.5× faster | 397 | 2.5× slower | ✓ |
| float | 235 | 62.0 | 3.8× faster | 281 | 1.2× slower | ✓ |
| forrange | 442 | 78.2 | 5.6× faster | 1719 | 3.9× slower | ✓ |
| generator | 253 | 93.6 | 2.7× faster | 1732 | 6.9× slower | ✓ |
| integer-loop | 142 | 61.7 | 2.3× faster | 77.9 | 1.8× faster | ✓ |
| loop | 347 | 63.8 | 5.4× faster | 651 | 1.9× slower | ✓ |
| string | 252 | 94.5 | 2.7× faster | 94.1 | 2.7× faster | ✓ |

## Single functions

Repeated calls of one function, timed inside the program.

| Function | Python | Numba | Topaz plain | @Native | @Kernel | @Assembly | Output |
|---|---:|---:|---:|---:|---:|---:|---:|
| add | 10.2 | 19.7 | 1.64 | 1.66 | 1.67 | 2.33 | ✓ |
| arraysum | 49.6 | 0.07 | 6.40 | 6.31 | 5.82 | 0.45 | ✓ |
| fib | 4.35 | 0.11 | 2.25 | 2.21 | 2.25 | 2.73 | ✓ |
| floatloop | 79.7 | 1.66 | 3.42 | 3.32 | 3.44 | 0.92 | ✓ |
| intloop | 66.2 | 1.74 | 3.92 | 3.51 | 3.09 | 3.14 | ✓ |

| Function | Plain vs Python | @Native vs Python | @Native vs Numba | Fastest Topaz vs Numba |
|---|---:|---:|---:|---:|
| add | 6.2× faster | 6.1× faster | 11.9× faster | 12.0× faster |
| arraysum | 7.8× faster | 7.9× faster | 86.1× slower | 6.1× slower |
| fib | 1.9× faster | 2.0× faster | 20.3× slower | 20.3× slower |
| floatloop | 23.3× faster | 24.0× faster | 2.0× slower | 1.8× faster |
| intloop | 16.9× faster | 18.8× faster | 2.0× slower | 1.8× slower |

## Parallel kernels

Time of one call over an array, without compilation.

| Kernel | Python | Numba | Numba parallel | Topaz @Native | Topaz @Assembly | Topaz GPU | Output |
|---|---:|---:|---:|---:|---:|---:|---:|
| heavy | 553 | 57.8 | 5.06 | 64.0 | 39.8 | 0.45 | ✓ |
| light | 33.0 | 0.83 | 0.22 | 5.05 | 1.58 | 3.57 | ✓ |
| mandelbrot | 3653 | 36.7 | 4.14 | 178 | 105 | 2.62 | ✓ |
| map | 1527 | 133 | 17.4 | 206 | 118 | 4.28 | ✓ |

| Kernel | GPU vs Python | GPU vs Numba parallel | @Native vs Numba | @Assembly vs Numba |
|---|---:|---:|---:|---:|
| heavy | 1226× faster | 11.2× faster | 1.1× slower | 1.5× faster |
| light | 9.2× faster | 16.0× slower | 6.1× slower | 1.9× slower |
| mandelbrot | 1393× faster | 1.6× faster | 4.8× slower | 2.9× slower |
| map | 357× faster | 4.1× faster | 1.6× slower | 1.1× faster |

## Notes

Numba compile time is excluded, each case is warmed up first. A dash means there is no measurement.
Cases with wrong or missing output: 0.
