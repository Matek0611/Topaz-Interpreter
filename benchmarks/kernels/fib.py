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
