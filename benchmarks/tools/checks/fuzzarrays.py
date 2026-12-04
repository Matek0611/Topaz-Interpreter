import os
import pathlib
import random
import subprocess
import sys
import tempfile


def index(r, name):
    return r.choice(["0", "I", "I - 1", f"{name}.Size() - 1", "I mod 3", str(r.randint(-2, 12)), "N mod 7"])


def integer(r, depth=0):
    arr = r.choice(["A", "B"])
    choices = ["I", "N", "S", str(r.randint(-5, 100)), f"{arr}[{index(r, arr)}]", f"{arr}.Size()"]
    if depth < 2 and r.random() < 0.45:
        return f"({integer(r, depth + 1)} {r.choice(['+', '-', '*', 'div', 'mod'])} {integer(r, depth + 1)})"
    return r.choice(choices)


def double(r):
    return r.choice(["T", "1.5", f"D[{index(r, 'D')}]", "(T * 0.5)", f"(D[{index(r, 'D')}] + T)"])


def statement(r, indent):
    pad = "  " * indent
    shape = r.choice(["add", "add", "addd", "sum", "sumd", "num", "if", "break"])
    if shape == "add":
        return f"{pad}{r.choice(['A', 'B', 'C'])}.Add({integer(r)});\n"
    if shape == "addd":
        return f"{pad}D.Add({double(r)});\n"
    if shape == "sum":
        return f"{pad}S {r.choice([':=', '+=', '-='])} {integer(r)};\n"
    if shape == "sumd":
        return f"{pad}T {r.choice([':=', '+='])} {double(r)};\n"
    if shape == "num":
        return f"{pad}N := {integer(r)};\n"
    if shape == "break":
        return f"{pad}if N > {r.randint(0, 50)} then {r.choice(['break', 'continue'])};\n"
    if indent < 3:
        return f"{pad}if {integer(r)} < {integer(r)} then begin\n{statement(r, indent + 1)}{pad}end;\n"
    return f"{pad}N += 1;\n"


def between(r):
    arr = r.choice(["A", "B", "C"])
    return r.choice([
        "", "", f"PrintLine({arr});\n", f"try {arr}[0] := 7; except PrintLine('e'); end;\n",
        f"{arr}.Resize({r.randint(0, 6)});\n", f"{arr}.Resize(0);\n", f"try {arr}.Remove(1); except PrintLine('e'); end;\n",
        f"var Z{r.randint(0, 99999999)} := {arr};\n", "C := A;\n", "PrintLine(D);\n",
        f"for var V in {arr} do S += V;\n",
    ])


def program(seed):
    r = random.Random(seed)
    source = ("var A: array of Integer;\nvar B: array of Integer;\nvar C: array of Integer;\n"
              "var D: array of Double;\nvar S := 0;\nvar N := 3;\nvar T := 0.25;\nvar I: Integer;\n")
    show = "PrintLine(A); PrintLine(B); PrintLine(C); PrintLine(D);\nPrintLine(S); PrintLine(N); PrintLine(T);\n"
    for _ in range(8):
        body = "".join(statement(r, 1) for _ in range(r.randint(1, 4)))
        source += between(r)
        source += f"try\nfor I := 0..{r.randint(0, 14)} do begin\n{body}end;\nexcept\n  PrintLine('error');\nend;\n" + show
    return source


def run(exe, source, env):
    with tempfile.TemporaryDirectory(ignore_cleanup_errors=True) as d:
        path = pathlib.Path(d) / "fuzz.tpz"
        path.write_text(source, encoding="utf-8")
        try:
            out = subprocess.run([exe, str(path)], capture_output=True, text=True, encoding="utf-8",
                                 errors="replace", timeout=30, env=dict(os.environ, **env))
        except subprocess.TimeoutExpired:
            return "TIMEOUT"
    return f"{out.returncode}\n{out.stdout}"


exe = str(pathlib.Path(sys.argv[1]).resolve())
count = int(sys.argv[2]) if len(sys.argv) > 2 else 200
bad = []
for seed in range(count):
    plain = run(exe, program(seed), {"TOPAZ_NO_AUTOJIT": "1"})
    other = run(exe, program(seed), {})
    if plain != other:
        a, b = plain.splitlines(), other.splitlines()
        line = next((i for i in range(min(len(a), len(b))) if a[i] != b[i]), min(len(a), len(b)))
        bad.append((seed, line, a[line:line + 1], b[line:line + 1]))
print(f"{count - len(bad)}/{count} programs match")
for item in bad[:8]:
    print(item)
