# Topaz benchmark summary

System: windows x64. Best of 3 runs.

"A vs B" compares the speed of A with that of B: "200% faster" is three times the speed,
"100% slower" takes twice the time. A dash means there is no measurement.

## Programs (whole process in ms, including startup)

Starting an empty program takes 156.00 ms in Python and 60.64 ms in Topaz; both are part of every time below.

| Case | Python | Topaz | Topaz vs Python | Topaz no auto-compile | No auto-compile vs Python | Output |
|---|---:|---:|---:|---:|---:|---|
| array | 231.95 | 62.02 | 274% faster | 451.06 | 94% slower | ok |
| calls | 186.12 | 63.03 | 195% faster | 441.68 | 137% slower | ok |
| fib | 156.02 | 61.62 | 153% faster | 372.49 | 139% slower | ok |
| float | 231.01 | 60.26 | 283% faster | 280.74 | 22% slower | ok |
| generator | 232.72 | 76.38 | 205% faster | 1676.54 | 620% slower | ok |
| integer-loop | 155.51 | 61.73 | 152% faster | 77.37 | 101% faster | ok |
| loop | 354.54 | 61.50 | 477% faster | 517.59 | 46% slower | ok |
| string | 216.09 | 78.11 | 177% faster | 76.83 | 181% faster | ok |

## Function modes (repeated calls timed inside the program, in ms)

| Case | Python | Numba | Topaz plain | Topaz @Native | Topaz @Kernel | Output |
|---|---:|---:|---:|---:|---:|---|
| add | 8.60 | 16.58 | 1.60 | 1.57 | 1.54 | ok |
| arraysum | 39.57 | 0.07 | 6.06 | 6.01 | 5.99 | ok |
| fib | 2.43 | 0.11 | 0.91 | 0.90 | 0.90 | ok |
| floatloop | 79.48 | 1.64 | 4.21 | 4.19 | 4.17 | ok |
| intloop | 60.49 | 1.18 | 3.79 | 4.18 | 3.83 | ok |

| Case | Plain vs Python | @Native vs Python | @Kernel vs Python | @Native vs Numba |
|---|---:|---:|---:|---:|
| add | 438% faster | 447% faster | 457% faster | 954% faster |
| arraysum | 553% faster | 558% faster | 561% faster | 8821% slower |
| fib | 166% faster | 170% faster | 170% faster | 742% slower |
| floatloop | 1786% faster | 1798% faster | 1805% faster | 155% slower |
| intloop | 1497% faster | 1348% faster | 1482% faster | 253% slower |

## GPU parallel kernels (time per call in ms, compilation excluded)

| Case | Python | Numba | Numba parallel | Topaz @Native | Topaz GPU | Output |
|---|---:|---:|---:|---:|---:|---|
| heavy | 417.70 | 43.67 | 4.44 | 67.13 | 2.60 | ok |
| light | 24.30 | 0.77 | 0.21 | 5.04 | 4.64 | ok |

| Case | @Native vs Numba | GPU vs @Native | GPU vs Numba parallel |
|---|---:|---:|---:|
| heavy | 54% slower | 2482% faster | 71% faster |
| light | 552% slower | 9% faster | 2160% slower |

## Result

- Topaz is faster than Python in 8 of 8 programs.
- Topaz @Native is faster than single-threaded Numba in 1 of 7 function cases.
- Numba compile time is excluded; each case is warmed up first.
- Cases with wrong or missing output: 0.
