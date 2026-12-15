# Topaz benchmark summary

System: windows x64. Best of 3 runs.

"A vs B" compares the speed of A with that of B: "200% faster" is three times the speed,
"100% slower" takes twice the time. A dash means there is no measurement.

## Programs (whole process in ms, including startup)

Starting an empty program takes 142.32 ms in Python and 47.67 ms in Topaz; both are part of every time below.

| Case | Python | Topaz | Topaz vs Python | Topaz no auto-compile | No auto-compile vs Python | Output |
|---|---:|---:|---:|---:|---:|---|
| array | 221.80 | 62.92 | 253% faster | 409.23 | 84% slower | ok |
| calls | 186.40 | 62.69 | 197% faster | 469.18 | 152% slower | ok |
| fib | 156.51 | 61.42 | 155% faster | 409.87 | 162% slower | ok |
| float | 221.89 | 46.83 | 374% faster | 269.25 | 21% slower | ok |
| forrange | 461.87 | 77.88 | 493% faster | 1627.46 | 252% slower | ok |
| generator | 217.04 | 77.95 | 178% faster | 1688.14 | 678% slower | ok |
| integer-loop | 143.07 | 47.84 | 199% faster | 78.92 | 81% faster | ok |
| loop | 328.19 | 62.95 | 421% faster | 521.61 | 59% slower | ok |
| string | 206.16 | 63.21 | 226% faster | 61.63 | 235% faster | ok |

## Function modes (repeated calls timed inside the program, in ms)

| Case | Python | Numba | Topaz plain | Topaz @Native | Topaz asm | Topaz @Kernel | Output |
|---|---:|---:|---:|---:|---:|---:|---|
| add | 8.31 | 16.56 | 1.45 | 1.43 | 2.00 | 1.49 | ok |
| arraysum | 38.48 | 0.07 | 5.79 | 5.85 | 0.46 | 6.34 | ok |
| fib | 2.37 | 0.11 | 0.86 | 0.85 | 1.00 | 0.85 | ok |
| floatloop | 78.80 | 1.63 | 4.19 | 4.17 | 0.91 | 4.15 | ok |
| intloop | 60.15 | 1.17 | 4.31 | 4.23 | 2.52 | 3.61 | ok |

| Case | Plain vs Python | @Native vs Python | @Kernel vs Python | @Native vs Numba | asm vs Numba | asm vs @Native |
|---|---:|---:|---:|---:|---:|---:|
| add | 473% faster | 480% faster | 459% faster | 1055% faster | 729% faster | 39% slower |
| arraysum | 565% faster | 558% faster | 507% faster | 8840% slower | 606% slower | 1167% faster |
| fib | 174% faster | 178% faster | 180% faster | 701% slower | 841% slower | 17% slower |
| floatloop | 1779% faster | 1788% faster | 1800% faster | 156% slower | 79% faster | 358% faster |
| intloop | 1297% faster | 1321% faster | 1567% faster | 261% slower | 115% slower | 68% faster |

## GPU parallel kernels (time per call in ms, compilation excluded)

| Case | Python | Numba | Numba parallel | Topaz @Native | Topaz asm | Topaz GPU | Output |
|---|---:|---:|---:|---:|---:|---:|---|
| heavy | 415.78 | 43.61 | 4.21 | 66.63 | 36.69 | 0.47 | ok |
| light | 24.63 | 0.76 | 0.16 | 4.21 | 1.35 | 2.32 | ok |
| mandelbrot | 2686.57 | 24.96 | 4.78 | 147.26 | 65.70 | 2.28 | ok |
| map | 1226.57 | 100.18 | 10.30 | 166.13 | 63.11 | 2.61 | ok |

| Case | @Native vs Numba | GPU vs @Native | GPU vs Numba parallel | asm vs Numba | asm vs @Native |
|---|---:|---:|---:|---:|---:|
| heavy | 53% slower | 14042% faster | 794% faster | 19% faster | 82% faster |
| light | 456% slower | 81% faster | 1320% slower | 78% slower | 212% faster |
| mandelbrot | 490% slower | 6362% faster | 110% faster | 163% slower | 124% faster |
| map | 66% slower | 6255% faster | 294% faster | 59% faster | 163% faster |

## Result

- Topaz is faster than Python in 9 of 9 programs.
- Topaz @Native is faster than single-threaded Numba in 1 of 9 function cases.
- Numba compile time is excluded; each case is warmed up first.
- Cases with wrong or missing output: 0.
