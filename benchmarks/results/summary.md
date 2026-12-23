# Topaz benchmark summary

System: windows x64. Best of 3 runs.

"A vs B" compares the speed of A with that of B: "200% faster" is three times the speed,
"100% slower" takes twice the time. A dash means there is no measurement.

## Programs (whole process in ms, including startup)

Starting an empty program takes 154.58 ms in Python and 61.82 ms in Topaz; both are part of every time below.

| Case | Python | Topaz | Topaz vs Python | Topaz no auto-compile | No auto-compile vs Python | Output |
|---|---:|---:|---:|---:|---:|---|
| array | 233.05 | 61.61 | 278% faster | 420.34 | 80% slower | ok |
| calls | 185.93 | 61.70 | 201% faster | 478.19 | 157% slower | ok |
| fib | 153.85 | 61.52 | 150% faster | 434.66 | 183% slower | ok |
| float | 230.44 | 62.19 | 271% faster | 279.43 | 21% slower | ok |
| forrange | 453.61 | 78.70 | 476% faster | 1662.80 | 267% slower | ok |
| generator | 231.68 | 77.54 | 199% faster | 1668.56 | 620% slower | ok |
| integer-loop | 154.45 | 62.06 | 149% faster | 76.75 | 101% faster | ok |
| loop | 357.33 | 61.06 | 485% faster | 511.00 | 43% slower | ok |
| string | 217.98 | 77.17 | 182% faster | 75.73 | 188% faster | ok |

## Function modes (repeated calls timed inside the program, in ms)

| Case | Python | Numba | Topaz plain | Topaz @Native | Topaz asm | Topaz @Kernel | Output |
|---|---:|---:|---:|---:|---:|---:|---|
| add | 8.58 | 16.17 | 1.48 | 1.45 | 2.03 | 1.50 | ok |
| arraysum | 38.55 | 0.07 | 5.80 | 6.17 | 0.55 | 7.18 | ok |
| fib | 4.37 | 0.11 | 0.93 | 0.92 | 1.14 | 0.90 | ok |
| floatloop | 78.62 | 1.63 | 4.23 | 4.21 | 0.92 | 4.23 | ok |
| intloop | 60.73 | 1.17 | 3.80 | 4.20 | 2.54 | 3.62 | ok |

| Case | Plain vs Python | @Native vs Python | @Kernel vs Python | @Native vs Numba | asm vs Numba | asm vs @Native |
|---|---:|---:|---:|---:|---:|---:|
| add | 480% faster | 493% faster | 472% faster | 1018% faster | 697% faster | 40% slower |
| arraysum | 565% faster | 525% faster | 437% faster | 9207% slower | 732% slower | 1018% faster |
| fib | 370% faster | 377% faster | 386% faster | 733% slower | 934% slower | 24% slower |
| floatloop | 1758% faster | 1767% faster | 1759% faster | 158% slower | 77% faster | 357% faster |
| intloop | 1498% faster | 1345% faster | 1578% faster | 260% slower | 117% slower | 66% faster |

## GPU parallel kernels (time per call in ms, compilation excluded)

| Case | Python | Numba | Numba parallel | Topaz @Native | Topaz asm | Topaz GPU | Output |
|---|---:|---:|---:|---:|---:|---:|---|
| heavy | 420.98 | 43.59 | 5.46 | 67.25 | 37.09 | 0.50 | ok |
| light | 24.42 | 0.77 | 0.23 | 4.18 | 1.39 | 3.04 | ok |
| mandelbrot | 2752.32 | 25.16 | 4.68 | 149.12 | 66.81 | 2.54 | ok |
| map | 1243.37 | 100.66 | 12.21 | 168.06 | 63.70 | 3.40 | ok |

| Case | @Native vs Numba | GPU vs @Native | GPU vs Numba parallel | asm vs Numba | asm vs @Native |
|---|---:|---:|---:|---:|---:|
| heavy | 54% slower | 13374% faster | 994% faster | 18% faster | 81% faster |
| light | 444% slower | 38% faster | 1205% slower | 81% slower | 200% faster |
| mandelbrot | 493% slower | 5770% faster | 84% faster | 166% slower | 123% faster |
| map | 67% slower | 4843% faster | 259% faster | 58% faster | 164% faster |

## Result

- Topaz is faster than Python in 9 of 9 programs.
- Topaz @Native is faster than single-threaded Numba in 1 of 9 function cases.
- Numba compile time is excluded; each case is warmed up first.
- Cases with wrong or missing output: 0.
