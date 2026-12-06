import time
data = [k % 97 for k in range(100000)]
def f(values):
    r = 0
    for i in range(len(values)):
        r += values[i]
    return r
r = f(data)
start = time.perf_counter_ns()
for j in range(20):
    r = f(data)
e = time.perf_counter_ns() - start
print('python|%s|%d' % (r, e))

try:
    import numpy as np
    from numba import njit
except ImportError:
    raise SystemExit
@njit
def g(values):
    r = 0
    for i in range(len(values)):
        r += values[i]
    return r
values = np.array(data, dtype=np.int32)
result = g(values)
start = time.perf_counter_ns()
for j in range(20):
    result = g(values)
elapsed = time.perf_counter_ns() - start
print('numba|%s|%d' % (result, elapsed))
