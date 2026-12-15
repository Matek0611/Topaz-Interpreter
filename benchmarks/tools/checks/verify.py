import os
import pathlib
import subprocess
import sys

here = pathlib.Path(__file__).resolve().parent
exe = str(pathlib.Path(sys.argv[1]).resolve())
packages = str(here.parents[2] / "release" / "packages")
failed = []


def step(name, command, env=None):
    try:
        done = subprocess.run(command, capture_output=True, text=True, errors="replace", timeout=1800,
                              env=dict(os.environ, **(env or {})), stdin=subprocess.DEVNULL)
        output, code = done.stdout + done.stderr, done.returncode
    except subprocess.TimeoutExpired:
        output, code = "TIMEOUT", -1
    return output, code


for script, extra in [("fuzz.py", ["300"]), ("fuzz.py", ["100", "native"]), ("fuzzloops.py", ["500"]),
                      ("fuzzarrays.py", ["600"]), ("fuzzblocks.py", ["300"]),
                      ("fuzzkernels.py", ["40"]), ("fuzz64.py", ["40"]),
                      ("fuzzsimd.py", ["100"])]:
    name = " ".join([script] + extra)
    output, code = step(name, [sys.executable, str(here / script), exe] + extra)
    lines = output.strip().splitlines()
    first = next((line for line in lines if "programs match" in line), lines[-1] if lines else "no output")
    count = first.split()[0].split("/")
    ok = code == 0 and len(count) == 2 and count[0] == count[1]
    print(("ok   " if ok else "FAIL ") + name + ": " + first, flush=True)
    if not ok:
        failed.append(name)
        print("\n".join(lines[-8:]))

tests = here.parents[2] / "release" / "tests"
for name in ["exceptions", "async-tasks", "native", "call-semantics", "array_methods", "tests", "record-lifetime"]:
    command = [exe, "-p", packages, str(tests / (name + ".tpz"))]
    on = step(name, command)
    off = step(name, command, {"TOPAZ_NO_AUTOJIT": "1"})
    ok = on[1] == off[1]
    print(("ok   " if ok else "FAIL ") + f"{name}.tpz: exit {on[1]} (compilation off: {off[1]})", flush=True)
    if not ok:
        failed.append(name)

print()
output, code = step("benchmarks", [exe, str(here.parents[1] / "run.tpz")])
print(output)
print("ALL CHECKS PASSED" if not failed else "FAILED: " + ", ".join(failed))
sys.exit(1 if failed else 0)
