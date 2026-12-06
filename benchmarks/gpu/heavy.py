import time
data = [j % 97 for j in range(65536)]
def f(values):
    total = 0
    for x in values:
        for k in range(200):
            x = (x * 31 + k) % 100003
        total += x % 7
    return total
start = time.perf_counter_ns()
result = f(data)
elapsed = time.perf_counter_ns() - start
print('python|%s|%d' % (result, elapsed))

try:
    import numpy as np
    from numba import njit, prange
except ImportError:
    raise SystemExit
@njit
def g(values):
    total = 0
    for i in range(len(values)):
        x = values[i]
        for k in range(200):
            x = (x * 31 + k) % 100003
        total += x % 7
    return total
@njit(parallel=True)
def p(values):
    total = 0
    for i in prange(len(values)):
        x = values[i]
        for k in range(200):
            x = (x * 31 + k) % 100003
        total += x % 7
    return total
values = np.array(data, dtype=np.int64)
result = g(values)
start = time.perf_counter_ns()
for j in range(5):
    result = g(values)
elapsed = time.perf_counter_ns() - start
print('numba|%s|%d' % (result, elapsed // 5))
result = p(values)
start = time.perf_counter_ns()
for j in range(5):
    result = p(values)
elapsed = time.perf_counter_ns() - start
print('parallel|%s|%d' % (result, elapsed // 5))
