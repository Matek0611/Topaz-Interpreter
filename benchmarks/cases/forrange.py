values = []
for i in range(300000):
    values.append(i % 1000)

total = 0
for round_ in range(10):
    for i in range(len(values)):
        total = (total + values[i] + round_) % 1000003


def pairs(n):
    result = 0
    for a in range(n):
        for b in range(a, n):
            result = (result + a * b) % 100003
    return result


print(total, pairs(1500), sep=' ')
