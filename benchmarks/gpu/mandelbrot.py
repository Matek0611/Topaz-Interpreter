import time

data = list(range(196608))


def div(a, b):
    return a // b if a >= 0 else -((-a) // b)


def f(pixels):
    total = 0
    for p in pixels:
        cx = (p % 512) * 24 - 8192
        cy = (p // 512) * 24 - 4608
        x = 0
        y = 0
        for k in range(200):
            if x * x + y * y <= 67108864:
                t = div(x * x - y * y, 4096) + cx
                y = div(x * y, 2048) + cy
                x = t
                total += 1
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
def pixel(p):
    cx = (p % 512) * 24 - 8192
    cy = (p // 512) * 24 - 4608
    x = 0
    y = 0
    count = 0
    for k in range(200):
        if x * x + y * y <= 67108864:
            a = x * x - y * y
            b = x * y
            t = (a // 4096 if a >= 0 else -((-a) // 4096)) + cx
            y = (b // 2048 if b >= 0 else -((-b) // 2048)) + cy
            x = t
            count += 1
    return count


@njit
def g(pixels):
    total = 0
    for i in range(len(pixels)):
        total += pixel(pixels[i])
    return total


@njit(parallel=True)
def p(pixels):
    total = 0
    for i in prange(len(pixels)):
        total += pixel(pixels[i])
    return total


values = np.array(data, dtype=np.int64)
for tag, function in (('numba', g), ('parallel', p)):
    result = function(values)
    start = time.perf_counter_ns()
    for j in range(5):
        result = function(values)
    elapsed = time.perf_counter_ns() - start
    print('%s|%s|%d' % (tag, result, elapsed // 5))
