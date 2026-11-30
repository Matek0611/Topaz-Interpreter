i = 0
x = 0.0
while i < 1000000:
    x += (i * 0.5) / (i + 1.0)
    i += 1
print(1 if x > 499990.0 else 0)
