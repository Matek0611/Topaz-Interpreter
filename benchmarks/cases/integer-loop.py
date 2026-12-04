iterations = 100_000
checksum = 0

for i in range(iterations):
    checksum += -(i % 97)

print(checksum)
