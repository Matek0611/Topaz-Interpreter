def numbers(n):
    i = 0
    while i < n:
        yield i % 7
        i += 1

def total(n):
    result = 0
    for v in numbers(n):
        result += v
    return result

print(total(2000000))
