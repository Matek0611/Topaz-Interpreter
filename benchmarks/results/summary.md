# Topaz benchmark summary

System: windows x64. Best of 3 runs.
Ratio is Topaz time divided by Python time, so below 1.00x means Topaz is faster.

## Programs (whole process, including startup)

| Case | Python ms | Topaz ms | Ratio | Topaz no auto-compile ms | Ratio | Output |
|---|---:|---:|---:|---:|---:|---|
| array | 221.88 | 76.86 | 0.35x | 424.51 | 1.91x | ok |
| calls | 187.45 | 76.87 | 0.41x | 441.06 | 2.35x | ok |
| fib | 153.95 | 62.91 | 0.41x | 343.95 | 2.23x | ok |
| float | 219.90 | 63.85 | 0.29x | 265.43 | 1.21x | ok |
| generator | 204.28 | 1184.03 | 5.80x | 1844.83 | 9.03x | ok |
| integer-loop | 139.83 | 61.39 | 0.44x | 76.94 | 0.55x | ok |
| loop | 330.03 | 78.48 | 0.24x | 452.69 | 1.37x | ok |
| string | 203.26 | 78.60 | 0.39x | 78.51 | 0.39x | ok |

## Function modes (timed inside the program, repeated calls)

| Case | Python ms | Plain ms | Ratio | @Native ms | Ratio | @Kernel ms | Ratio | Output |
|---|---:|---:|---:|---:|---:|---:|---:|---|
| add | 9.53 | 1.50 | 0.16x | 1.47 | 0.15x | 1.47 | 0.15x | ok |
| arraysum | 38.27 | 15.86 | 0.41x | 15.68 | 0.41x | 15.89 | 0.42x | ok |
| fib | 2.71 | 0.92 | 0.34x | 0.90 | 0.33x | - | - | ok |
| floatloop | 74.58 | 12.40 | 0.17x | 12.99 | 0.17x | 12.27 | 0.16x | ok |
| intloop | 59.72 | 14.11 | 0.24x | 14.58 | 0.24x | 13.83 | 0.23x | ok |

## Result

- Topaz is faster than Python in 7 of 8 programs.
- A dash means the mode does not support the case (@Kernel cannot recurse).
- Cases with wrong or missing output: 0.
