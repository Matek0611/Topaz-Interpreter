a = []
i = 0
while i < 500000:
    a.append(i * 2)
    i += 1
s = 0
i = 0
while i < 500000:
    s += a[i] % 1000
    i += 1
print(s)
