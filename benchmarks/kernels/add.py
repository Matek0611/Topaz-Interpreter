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
