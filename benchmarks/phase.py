import subprocess, sys, time
exe, code = sys.argv[1], sys.argv[2]
t0 = time.perf_counter()
p = subprocess.Popen([exe, "-c", code], stdout=subprocess.PIPE, stderr=subprocess.DEVNULL, text=True)
line = p.stdout.readline()
t1 = time.perf_counter()
p.wait()
t2 = time.perf_counter()
print(f"first output after {t1-t0:.2f}s, exit after {t2-t0:.2f}s, out={line.strip()!r}")
