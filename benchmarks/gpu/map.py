import time

data = [j % 97 for j in range(1048576)]


def f(values):
    out = []
    for x in values:
        for k in range(32):
            x = (x * 31 + k) % 100003
        out.append(x)
    return out


start = time.perf_counter_ns()
items = f(data)
elapsed = time.perf_counter_ns() - start
print('python|%s|%d' % (sum(x % 7 for x in items), elapsed))

try:
    import numpy as np
    from numba import njit, prange
except ImportError:
    raise SystemExit


@njit
def g(values):
    out = np.empty_like(values)
    for i in range(len(values)):
        x = values[i]
        for k in range(32):
            x = (x * 31 + k) % 100003
        out[i] = x
    return out


@njit(parallel=True)
def p(values):
    out = np.empty_like(values)
    for i in prange(len(values)):
        x = values[i]
        for k in range(32):
            x = (x * 31 + k) % 100003
        out[i] = x
    return out


values = np.array(data, dtype=np.int32)
for tag, function in (('numba', g), ('parallel', p)):
    result = function(values)
    start = time.perf_counter_ns()
    for j in range(5):
        result = function(values)
    elapsed = time.perf_counter_ns() - start
    print('%s|%s|%d' % (tag, int((result % 7).sum()), elapsed // 5))
