import subprocess, sys, time, statistics, pathlib
topaz = sys.argv[1]
d = pathlib.Path(__file__).parent
def t(cmd):
    r=[]
    for _ in range(3):
        s=time.perf_counter(); o=subprocess.run(cmd,capture_output=True,text=True); r.append(time.perf_counter()-s)
    return statistics.median(r), (o.stdout+o.stderr).strip()
for f in sorted(d.glob("*.tpz")):
    tt,to=t([topaz,"-c",f.read_text()])
    pt,po=t([sys.executable,str(f.with_suffix(".py"))])
    print(f"{f.stem:8} topaz {tt:7.3f}s python {pt:7.3f}s ratio {tt/pt:6.2f}x {'OK' if to==po else 'MISMATCH '+to[:60]}")
