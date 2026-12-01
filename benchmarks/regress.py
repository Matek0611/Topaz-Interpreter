import subprocess, sys, re, pathlib, os
base, new = sys.argv[1], sys.argv[2]
env_off = dict(os.environ, TOPAZ_NO_FASTCALLS="1")
tests = pathlib.Path(__file__).resolve().parent.parent / "release" / "tests"
names = ["array_methods", "case-statements", "exceptions", "language-extensions", "named-constructors",
         "preprocessor", "reflection", "varargs-mapargs", "auto-map-indexers", "diagnostics", "tests",
         "async-tasks", "feature-properties", "external-attributes", "native", "ffi", "attributes",
         "call-semantics", "record-lifetime"]
def run(exe, name, env=None):
    p = subprocess.run([exe, "-p", str(tests.parent / "packages"), str(tests / (name + ".tpz"))],
                       capture_output=True, text=True, errors="replace", timeout=120,
                       stdin=subprocess.DEVNULL, cwd=tests, env=env)
    return p.returncode, re.sub(r"\$[0-9A-Fa-f]{8,16}", "$ADDR", p.stdout + p.stderr)
bad = 0
for n in names:
    a = run(base, n)
    b = run(new, n)
    c = run(new, n, env_off)
    ok = a[0] == b[0] == c[0] == 0 and a[1] == b[1] == c[1]
    bad += not ok
    if ok:
        print(f"{n:22} same")
    else:
        print(f"{n:22} FAIL (exit codes: base={a[0]}, new={b[0]}, off={c[0]}; "
              f"output: base==new {a[1] == b[1]}, new==off {b[1] == c[1]})")
sys.exit(1 if bad else 0)
