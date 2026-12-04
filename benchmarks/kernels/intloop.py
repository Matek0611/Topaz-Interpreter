import time
data = [k % 97 for k in range(100000)]
def f(n):
    i = 0
    r = 0
    while i < n:
        r += i % 7
        i += 1
    return r
r = f(100000)
start = time.perf_counter_ns()
for j in range(20):
    r = f(100000)
e = time.perf_counter_ns() - start
print('python|%s|%d' % (r, e))
