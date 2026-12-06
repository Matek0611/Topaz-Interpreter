import time
data = [k % 97 for k in range(100000)]
def f(a, b):
    return a + b
r = f(3, 4)
start = time.perf_counter_ns()
for j in range(200000):
    r = f(3, 4)
e = time.perf_counter_ns() - start
print('python|%s|%d' % (r, e))

try:
    import numpy as np
    from numba import njit
except ImportError:
    raise SystemExit
@njit
def g(a, b):
    return a + b
result = g(3, 4)
start = time.perf_counter_ns()
for j in range(200000):
    result = g(3, 4)
elapsed = time.perf_counter_ns() - start
print('numba|%s|%d' % (result, elapsed))
