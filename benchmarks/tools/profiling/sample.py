"""Resolve TOPAZ_SAMPLE output: python sample.py <exe> <code-file-or-snippet>"""
import subprocess, sys, re, bisect, collections, os
exe = sys.argv[1]
code = open(sys.argv[2]).read() if os.path.isfile(sys.argv[2]) else sys.argv[2]
out = subprocess.run([exe, "-c", code], capture_output=True, text=True, errors="replace").stderr
samples = [int(m, 16) for m in re.findall(r"SAMPLE ([0-9A-Fa-f]+)", out)]
# map file: lines like "  .text   0x0000000000401000  0x...  file" and symbol lines "0x... symbol"
syms = []
pending = None
for line in open(exe[:-4] + ".map", errors="replace"):
    m = re.match(r"^ (\.text\S*)\s*$", line)
    if m:
        pending = m.group(1)
        continue
    m = re.match(r"^ (\.text\S*)\s+(0x[0-9a-f]+)\s+(0x[0-9a-f]+)\s", line)
    if m:
        syms.append((int(m.group(2), 16), m.group(1)))
        pending = None
        continue
    m = re.match(r"^\s+(0x[0-9a-f]+)\s+(0x[0-9a-f]+)\s+\S", line)
    if m and pending:
        syms.append((int(m.group(1), 16), pending))
    pending = None
syms.sort()
addrs = [a for a, _ in syms]
base = 0x400000
cnt = collections.Counter()
for off in samples:
    va = off + 0x100000000
    i = bisect.bisect_right(addrs, va) - 1
    cnt[syms[i][1] if i >= 0 else "?"] += 1
total = sum(cnt.values())
print("samples", total)
for name, c in cnt.most_common(25):
    print(f"{100*c/total:5.1f}%  {name}")
