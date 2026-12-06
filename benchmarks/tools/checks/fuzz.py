import os
import pathlib
import random
import subprocess
import sys
import tempfile

INTS = ["0", "1", "-1", "2", "7", "100000", "2147483647", "(-2147483647 - 1)", "-46341"]
DOUBLES = ["0.0", "1.5", "-2.25", "100000.0", "0.1"]


def expr(r, kind, depth, names):
    pool = [n for n, k in names if k == kind]
    if depth <= 0 or r.random() < 0.25:
        if pool and r.random() < 0.7:
            return r.choice(pool)
        if kind == "Integer":
            return r.choice(["1", "2", "3", "7", "100000", "65536"])
        if kind == "Double":
            return r.choice(["0.0", "1.5", "2.0", "0.25"])
        return "(1 < 2)"
    d = depth - 1
    if kind == "Integer":
        if r.random() < 0.12:
            return "(-" + expr(r, kind, d, names) + ")"
        op = r.choice(["+", "-", "*", "div", "mod", "+", "*"])
        return f"({expr(r, kind, d, names)} {op} {expr(r, kind, d, names)})"
    if kind == "Double":
        op = r.choice(["+", "-", "*", "/"])
        left = r.choice(["Double", "Integer"])
        right = "Double" if left == "Integer" and op != "/" else r.choice(["Double", "Integer"])
        return f"({expr(r, left, d, names)} {op} {expr(r, right, d, names)})"
    if r.random() < 0.3:
        op = r.choice(["and", "or"])
        return f"({expr(r, kind, d, names)} {op} {expr(r, kind, d, names)})"
    if r.random() < 0.1:
        return f"(not {expr(r, kind, d, names)})"
    op = r.choice(["<", "<=", ">", ">=", "=", "<>"])
    operand = r.choice(["Integer", "Double"])
    return f"({expr(r, operand, d, names)} {op} {expr(r, operand, d, names)})"


def function(r, index):
    names = [("A", "Integer"), ("B", "Integer"), ("X", "Double")]
    ret = r.choice(["Integer", "Double", "Boolean"])
    body = [f"  var C: Integer := {expr(r, 'Integer', 2, names)};",
            f"  var Y: Double := {expr(r, 'Double', 2, names)};",
            "  var I: Integer := 0;"]
    names += [("C", "Integer"), ("Y", "Double"), ("Result", ret)]
    for _ in range(r.randint(1, 4)):
        shape = r.choice(["set", "compound", "if", "while", "for", "exit"])
        if shape == "set":
            body.append(f"  C := {expr(r, 'Integer', 3, names)};")
        elif shape == "compound":
            body.append(f"  C {r.choice(['+=', '-=', '*='])} {expr(r, 'Integer', 2, names)};")
        elif shape == "if":
            body.append(f"  if {expr(r, 'Boolean', 2, names)} then\n    Y := {expr(r, 'Double', 2, names)}\n  else\n    Y += {expr(r, 'Integer', 2, names)};")
        elif shape == "while":
            body.append(f"  I := 0;\n  while I < {r.randint(0, 6)} do begin\n    C += {expr(r, 'Integer', 2, names)};\n    I += 1;\n    if {expr(r, 'Boolean', 1, names)} then break;\n  end;")
        elif shape == "exit":
            value = r.choice(["", " " + expr(r, ret, 2, [n for n in names if n[0] != "Result"])]) if ret != "Double" else ""
            body.append(f"  if {expr(r, 'Boolean', 2, names)} then exit{value};")
        else:
            low, high = r.randint(-3, 3), r.randint(-3, 5)
            body.append(f"  for I := {low}..{high} do\n    C += I * {expr(r, 'Integer', 1, names)};")
    body.append(f"  Result := {expr(r, ret, 3, names)};")
    return f"function F{index}(A: Integer, B: Integer, X: Double): {ret};\n" + "\n".join(body) + "\nend;\n"


def program(seed, attr):
    r = random.Random(seed)
    parts = []
    for i in range(12):
        parts.append(attr + function(r, i))
        for _ in range(4):
            call = f"F{i}({r.choice(INTS)}, {r.choice(INTS)}, {r.choice(DOUBLES)})"
            parts.append(f"try\n  PrintLine({call});\nexcept\n  PrintLine('error');\nend;\n")
    return "".join(parts)


def run(exe, source, env):
    with tempfile.TemporaryDirectory() as d:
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
native = len(sys.argv) > 3
bad = []
for seed in range(count):
    plain = run(exe, program(seed, ""), {"TOPAZ_NO_AUTOJIT": "1"})
    other = run(exe, program(seed, "@Native\n" if native else ""), {})
    if plain != other:
        a, b = plain.splitlines(), other.splitlines()
        line = next((i for i in range(min(len(a), len(b))) if a[i] != b[i]), min(len(a), len(b)))
        bad.append((seed, line, a[line:line + 1], b[line:line + 1]))
print(f"{count - len(bad)}/{count} programs match")
for item in bad[:8]:
    print(item)
