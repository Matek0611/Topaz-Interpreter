import sys,subprocess,time,pathlib
for exe in sys.argv[1:]:
    out=[]
    for f in ["calls","fib"]:
        src=pathlib.Path(__file__).parent.joinpath("suite",f+".tpz").read_text()
        best=9
        for _ in range(2):
            s=time.perf_counter(); subprocess.run([exe,"-c",src],capture_output=True,stdin=subprocess.DEVNULL); best=min(best,time.perf_counter()-s)
        out.append(f"{f} {best:.2f}")
    print(pathlib.Path(exe).name, *out)
