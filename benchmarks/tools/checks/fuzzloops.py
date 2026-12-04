import pathlib
import random
import sys

sys.argv, ARGS = sys.argv[:1] + ["unused", "0"], sys.argv
exec(pathlib.Path(__file__).with_name("fuzz.py").read_text().split("exe = str")[0])

NAMES = [("A", "Integer"), ("B", "Integer"), ("C", "Integer"), ("X", "Double"), ("Y", "Double"), ("P", "Boolean")]
HELPERS = """function Add(A: Integer, B: Integer): Integer;
  Result := A + B;
end;
function Half(X: Double): Double;
  Result := X / 2.0;
end;
function Safe(A: Integer, B: Integer): Integer;
  Result := A div B;
end;
function Odd(A: Integer): Boolean;
  Result := A mod 2 <> 0;
end;
"""


def value(r, kind):
    if kind == "Integer" and r.random() < 0.35:
        call = r.choice(["Add", "Add", "Safe"])
        return f"{call}({expr(r, 'Integer', 1, NAMES)}, {expr(r, 'Integer', 1, NAMES)})"
    if kind == "Double" and r.random() < 0.35:
        return f"Half({expr(r, 'Double', 2, NAMES)})"
    if kind == "Boolean" and r.random() < 0.35:
        return f"Odd({expr(r, 'Integer', 2, NAMES)})"
    return expr(r, kind, 2, NAMES)


def statement(r, indent):
    pad = "  " * indent
    name, kind = r.choice(NAMES)
    shape = r.choice(["set", "set", "compound", "if", "break", "inner"])
    if shape == "compound" and kind != "Boolean":
        return f"{pad}{name} {r.choice(['+=', '-=', '*='])} {value(r, kind)};\n"
    if shape == "if" and indent < 3:
        return f"{pad}if {value(r, 'Boolean')} then begin\n{statement(r, indent + 1)}{pad}end\n{pad}else begin\n{statement(r, indent + 1)}{pad}end;\n"
    if shape == "break" and r.random() < 0.3:
        return f"{pad}if {value(r, 'Boolean')} then {r.choice(['break', 'continue'])};\n"
    if shape == "inner" and indent < 2:
        return f"{pad}for K := {r.randint(-2, 2)}..{r.randint(-2, 3)} do begin\n{pad}  C += K;\n{statement(r, indent + 1)}{pad}end;\n"
    return f"{pad}{name} := {value(r, kind)};\n"


def loop(r):
    body = "".join(statement(r, 1) for _ in range(r.randint(1, 4)))
    if r.random() < 0.5:
        return f"for I := {r.randint(-3, 4)}..{r.randint(-3, 9)} do begin\n{body}end;\n"
    return f"W := 0;\nwhile W < {r.randint(0, 8)} do begin\n  W += 1;\n{body}end;\n"


def program(seed, attr):
    r = random.Random(seed)
    show = "".join(f"PrintLine({n});\n" for n in ["A", "B", "C", "X", "Y", "P", "I", "K", "W"])
    source = HELPERS + "var A := 3;\nvar B := -7;\nvar C := 100000;\nvar X := 1.5;\nvar Y := 0.25;\nvar P := (1 < 2);\nvar I: Integer;\nvar K: Integer;\nvar W := 0;\n"
    for index in range(10):
        text = loop(r)
        if index % 3 == 2:
            text = (f"function Run{index}(Z: String): Integer;\n  var A: Integer := 5;\n  var B: Integer := 9;\n  var C: Integer := 2;\n"
                    "  var X: Double := 0.5;\n  var Y: Double := 2.0;\n  var P: Boolean := 1 > 2;\n  var I: Integer;\n  var K: Integer;\n  var W: Integer;\n"
                    + text + show + "  Result := 0;\nend;\ntry\n" + f"  Run{index}('z');\nexcept\n  PrintLine('error');\nend;\n")
        else:
            text = "try\n" + text + "except\n  PrintLine('error');\nend;\n"
        source += text + show
    return source


exe = str(pathlib.Path(ARGS[1]).resolve())
count = int(ARGS[2]) if len(ARGS) > 2 else 200
bad = []
for seed in range(count):
    plain = run(exe, program(seed, ""), {"TOPAZ_NO_AUTOJIT": "1"})
    other = run(exe, program(seed, ""), {})
    if plain != other:
        a, b = plain.splitlines(), other.splitlines()
        line = next((i for i in range(min(len(a), len(b))) if a[i] != b[i]), min(len(a), len(b)))
        bad.append((seed, line, a[line:line + 1], b[line:line + 1]))
print(f"{count - len(bad)}/{count} programs match")
for item in bad[:8]:
    print(item)
