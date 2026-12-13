# Topaz benchmark summary

System: windows x64. Best of 3 runs.

"A vs B" compares the speed of A with that of B: "200% faster" is three times the speed,
"100% slower" takes twice the time. A dash means there is no measurement.

## Programs (whole process in ms, including startup)

Starting an empty program takes 157.29 ms in Python and 61.33 ms in Topaz; both are part of every time below.

| Case | Python | Topaz | Topaz vs Python | Topaz no auto-compile | No auto-compile vs Python | Output |
|---|---:|---:|---:|---:|---:|---|
| array | 218.70 | 61.38 | 256% faster | 422.68 | 93% slower | ok |
| calls | 188.43 | 61.86 | 205% faster | 481.14 | 155% slower | ok |
| fib | 158.38 | 62.13 | 155% faster | 404.04 | 155% slower | ok |
| float | 231.85 | 60.77 | 282% faster | 280.03 | 21% slower | ok |
| forrange | 434.83 | 77.36 | 462% faster | 1709.21 | 293% slower | ok |
| generator | 236.35 | 76.89 | 207% faster | 1729.77 | 632% slower | ok |
| integer-loop | 151.95 | 61.31 | 148% faster | 77.49 | 96% faster | ok |
| loop | 340.68 | 61.13 | 457% faster | 502.23 | 47% slower | ok |
| string | 218.18 | 62.73 | 248% faster | 76.16 | 186% faster | ok |

## Function modes (repeated calls timed inside the program, in ms)

| Case | Python | Numba | Topaz plain | Topaz @Native | Topaz @Kernel | Output |
|---|---:|---:|---:|---:|---:|---|
| add | 8.79 | 16.87 | 1.57 | 1.51 | 1.54 | ok |
| arraysum | 39.85 | 0.07 | 5.93 | 6.01 | 6.50 | ok |
| fib | 2.63 | 0.11 | 0.90 | 0.90 | 0.90 | ok |
| floatloop | 77.80 | 1.65 | 4.25 | 4.20 | 4.20 | ok |
| intloop | 60.95 | 1.19 | 3.66 | 4.22 | 3.94 | ok |

| Case | Plain vs Python | @Native vs Python | @Kernel vs Python | @Native vs Numba |
|---|---:|---:|---:|---:|
| add | 460% faster | 482% faster | 471% faster | 1017% faster |
| arraysum | 572% faster | 563% faster | 513% faster | 9041% slower |
| fib | 191% faster | 192% faster | 194% faster | 741% slower |
| floatloop | 1731% faster | 1753% faster | 1751% faster | 154% slower |
| intloop | 1565% faster | 1343% faster | 1449% faster | 254% slower |

## GPU parallel kernels (time per call in ms, compilation excluded)

| Case | Python | Numba | Numba parallel | Topaz @Native | Topaz GPU | Output |
|---|---:|---:|---:|---:|---:|---|
| heavy | 412.52 | 43.68 | 4.68 | 67.37 | 0.45 | ok |
| light | 24.87 | 0.76 | 0.14 | 4.25 | 2.38 | ok |
| mandelbrot | 2681.00 | 25.34 | 4.59 | 151.89 | 2.61 | ok |
| map | 1272.71 | 101.58 | 17.41 | 168.30 | 2.64 | ok |

| Case | @Native vs Numba | GPU vs @Native | GPU vs Numba parallel |
|---|---:|---:|---:|
| heavy | 54% slower | 14986% faster | 948% faster |
| light | 458% slower | 79% faster | 1591% slower |
| mandelbrot | 499% slower | 5710% faster | 75% faster |
| map | 66% slower | 6271% faster | 559% faster |

## Result

- Topaz is faster than Python in 9 of 9 programs.
- Topaz @Native is faster than single-threaded Numba in 1 of 9 function cases.
- Numba compile time is excluded; each case is warmed up first.
- Cases with wrong or missing output: 0.
