def add3(a, b, c):
    return a + b - c

def collatz(n):
    steps = 0
    x = n
    while x > 1:
        if x % 2 == 0:
            x = x // 2
        else:
            x = 3 * x + 1
        steps += 1
    return steps

i = 0
total = 0
while i < 300000:
    total += add3(i, 2, 1) % 10
    i += 1
i = 1
while i < 3000:
    total += collatz(i)
    i += 1
print(total)
