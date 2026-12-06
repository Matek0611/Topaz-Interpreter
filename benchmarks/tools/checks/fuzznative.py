import os
import random
import subprocess
import sys
import tempfile

BASE, NEW = sys.argv[1], sys.argv[2]
COUNT = int(sys.argv[3]) if len(sys.argv) > 3 else 600


def program(rng):
    ints = ['A', 'B'] + [f'V{i}' for i in range(rng.randint(1, 12))]
    floats = ['X'] + [f'D{i}' for i in range(rng.randint(1, 14))]
    use_array = rng.random() < 0.5
    loops = []

    def iexpr(depth=0):
        r = rng.random()
        if depth > 2 or r < 0.35:
            return rng.choice(ints + loops + [str(rng.randint(-9, 9))])
        if use_array and r < 0.42:
            if rng.random() < 0.05:
                return f'Values[{iexpr(depth + 1)}]'
            return 'Values[3]'
        if r < 0.55:
            divisor = rng.choice(['7', '3', '(0 - 1)', '(0 - 5)', rng.choice(ints),
                                  f'(({rng.choice(ints)} and 15) + 1)', '2'])
            return f'({iexpr(depth + 1)} {rng.choice(["div", "mod"])} {divisor})'
        if r < 0.6:
            return f'(-{iexpr(depth + 1)})'
        return f'({iexpr(depth + 1)} {rng.choice(["+", "-", "*", "and", "or", "xor"])} {iexpr(depth + 1)})'

    def fexpr(depth=0):
        r = rng.random()
        if depth > 2 or r < 0.4:
            return rng.choice(floats + ['0.5', '1.25', '3.0'])
        if r < 0.48:
            return rng.choice(ints)
        if r < 0.52:
            return f'({fexpr(depth + 1)} mod 7.5)'
        if r < 0.58:
            return f'({fexpr(depth + 1)} / (({rng.choice(ints)} and 7) + 1.5))'
        return f'({fexpr(depth + 1)} {rng.choice(["+", "-", "*"])} {fexpr(depth + 1)})'

    def condition():
        op = rng.choice(['<', '<=', '>', '>=', '=', '<>'])
        if rng.random() < 0.3:
            base = f'{fexpr(1)} {op} {fexpr(1)}'
        else:
            base = f'{iexpr(1)} {op} {iexpr(1)}'
        if rng.random() < 0.25:
            return f'({base}) {rng.choice(["and", "or"])} ({iexpr(1)} < {iexpr(1)})'
        return base

    def statements(depth, indent, count):
        out = []
        for _ in range(count):
            r = rng.random()
            pad = '  ' * indent
            if r < 0.3:
                out.append(f'{pad}{rng.choice(ints[2:])} {rng.choice([":=", "+=", "-="])} {iexpr()};')
            elif r < 0.55:
                out.append(f'{pad}{rng.choice(floats[1:])} {rng.choice([":=", "+="])} {fexpr()};')
            elif r < 0.7 and depth < 3:
                out.append(f'{pad}if {condition()} then begin')
                out += statements(depth + 1, indent + 1, rng.randint(1, 3))
                if rng.random() < 0.5:
                    out.append(f'{pad}end else begin')
                    out += statements(depth + 1, indent + 1, rng.randint(1, 3))
                out.append(f'{pad}end;')
            elif r < 0.8 and depth < 2:
                name = f'K{len(loops)}{depth}{rng.randint(0, 99999)}'
                out.append(f'{pad}for var {name} := 0..{rng.randint(0, 6)} do begin')
                loops.append(name)
                out += statements(depth + 1, indent + 1, rng.randint(1, 4))
                loops.pop()
                out.append(f'{pad}end;')
            elif r < 0.84 and loops:
                out.append(f'{pad}{rng.choice(["break", "continue"])} if {condition()};')
            else:
                out.append(f'{pad}Result += {iexpr()};')
        return out

    params = 'A: Integer, B: Integer, X: Double'
    if use_array:
        params += ', Values: array of Integer'
    lines = ['var Data: array of Integer;', 'var K: Integer;',
             'for K := 0..9 do', '  Data.Add(K * 3 - 7);',
             '@Native', f'function F({params}): Integer;']
    for name in ints[2:]:
        lines.append(f'  var {name}: Integer := {rng.randint(-5, 20)};')
    for name in floats[1:]:
        lines.append(f'  var {name}: Double := {rng.randint(-5, 20)}.5;')
    lines.append('  Result := 0;')
    lines += statements(0, 1, rng.randint(3, 10))
    for name in ints:
        lines.append(f'  Result := Result * 31 + {name};')
    for name in floats:
        lines.append(f'  if {name} > Result then Result += 1;')
        lines.append(f'  if {name} < 100.0 then Result += 2;')
        lines.append(f'  if {name} = {name} then Result += 4;')
    lines.append('end;')
    extra = ', Data' if use_array else ''
    for _ in range(3):
        lines.append(f'PrintLine(String(F({rng.randint(-9, 30)}, {rng.randint(-9, 30)}, '
                     f'{rng.randint(0, 9)}.25{extra})));')
    return '\n'.join(lines) + '\n'


def run(exe, path):
    try:
        done = subprocess.run([exe, path], capture_output=True, timeout=30)
    except subprocess.TimeoutExpired:
        return 'timeout', b''
    return done.returncode, done.stdout


def main():
    wrong = errors = refused = 0
    with tempfile.TemporaryDirectory() as folder:
        path = os.path.join(folder, 'case.tpz')
        for seed in range(COUNT):
            with open(path, 'w') as handle:
                handle.write(program(random.Random(seed)))
            old = run(BASE, path)
            new = run(NEW, path)
            if old[0] != 0:
                errors += 1
                if b'TS' in old[1]:
                    refused += 1
            if old != new:
                wrong += 1
                if wrong <= 5:
                    print('seed', seed, old[0], new[0], old[1][-300:], new[1][-300:])
    print(f'fuzznative: {COUNT} programs, {wrong} differ, {errors} ended with an error')


main()
