import time
data = [k % 97 for k in range(100000)]
def f(n):
    return n if n < 2 else f(n - 1) + f(n - 2)
r = f(20)
start = time.perf_counter_ns()
for j in range(5):
    r = f(20)
e = time.perf_counter_ns() - start
print('python|%s|%d' % (r, e))

try:
    import numpy as np
    from numba import njit
except ImportError:
    raise SystemExit
@njit
def g(n):
    return n if n < 2 else g(n - 1) + g(n - 2)
result = g(20)
start = time.perf_counter_ns()
for j in range(5):
    result = g(20)
elapsed = time.perf_counter_ns() - start
print('numba|%s|%d' % (result, elapsed))
