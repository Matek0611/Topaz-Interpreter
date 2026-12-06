import time
data = [k % 97 for k in range(100000)]
def f(n):
    r = 0.0
    for i in range(n):
        r += (i * 0.5) / (i + 1.0)
    return r
r = f(100000)
start = time.perf_counter_ns()
for j in range(20):
    r = f(100000)
e = time.perf_counter_ns() - start
print('python|%s|%d' % (r, e))

try:
    import numpy as np
    from numba import njit
except ImportError:
    raise SystemExit
@njit
def g(n):
    r = 0.0
    for i in range(n):
        r += (i * 0.5) / (i + 1.0)
    return r
result = g(100000)
start = time.perf_counter_ns()
for j in range(20):
    result = g(100000)
elapsed = time.perf_counter_ns() - start
print('numba|%s|%d' % (result, elapsed))
