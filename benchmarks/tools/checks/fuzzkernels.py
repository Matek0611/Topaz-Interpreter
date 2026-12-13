"""Random @Kernel control flow with block variables: the GPU result must equal the interpreted and
@Native results of the same body, and that of a reference build when one is given.
Usage: python fuzzkernels.py <topaz> [count] [reference topaz]"""
import os
import pathlib
import random
import subprocess
import sys
import tempfile

SIZE = 256


def expression(rng, names):
    a = rng.choice(names + [str(rng.randint(1, 9))])
    b = rng.choice(names + [str(rng.randint(1, 9))])
    op = rng.choice(['+', '-', '*', '+'])
    return '(%s %s %s) mod %d' % (a, op, b, rng.choice([97, 1009, 10007]))


def condition(rng, names):
    return '%s %s %s' % (rng.choice(names), rng.choice(['<', '>', '=', '<>', '<=', '>=']),
                         rng.choice(names + [str(rng.randint(-5, 50))]))


def statements(rng, depth, indent, loop_depth, counters):
    lines = []
    names = ['X', 'Y', 'Z', 'I'] + counters[:loop_depth]
    for _ in range(rng.randint(1, 4)):
        kind = rng.randint(0, 9)
        if depth > 0 and rng.random() < 0.15:
            name = 'W%d' % rng.randint(0, 10 ** 9)
            lines.append('%svar %s: Integer := %s;' % (indent, name, expression(rng, names)))
            names = names + [name]
        if kind < 4 or depth >= 3:
            lines.append('%s%s := %s;' % (indent, rng.choice('XYZ'), expression(rng, names)))
        elif kind < 6:
            lines.append('%sif %s then begin' % (indent, condition(rng, names)))
            lines += statements(rng, depth + 1, indent + '  ', loop_depth, counters)
            if rng.random() < 0.5:
                lines.append(indent + 'end else begin')
                lines += statements(rng, depth + 1, indent + '  ', loop_depth, counters)
            lines.append(indent + 'end;')
        elif kind < 8 and loop_depth < len(counters):
            counter = counters[loop_depth]
            lines.append('%sfor %s := 0..%d do begin' % (indent, counter, rng.randint(1, 6)))
            lines += statements(rng, depth + 1, indent + '  ', loop_depth + 1, counters)
            lines.append(indent + 'end;')
        elif kind == 8 and loop_depth > 0:
            lines.append('%s%s if %s;' % (indent, rng.choice(['break', 'continue']),
                                         condition(rng, names)))
        else:
            lines.append('%sX := (X + Values[(Y + %d) mod %d]) mod 10007;'
                         % (indent, rng.randint(10007, 20000), SIZE))
    return lines


def program(seed, plain=False):
    rng = random.Random(seed)
    body = statements(rng, 0, '  ', 0, ['A', 'B', 'C'])
    declarations = ['  var X: Integer := Values[I];', '  var Y: Integer := I;', '  var Z: Integer := 3;',
                    '  var A: Integer;', '  var B: Integer;', '  var C: Integer;']
    finish = '(X * 31 + Y * 7 + Z) mod 1000003'
    lines = ['use Core.GPU(*);', '']
    if not plain:
        lines += ['@Kernel([64, 1, 1])',
                  'function F(Values: array of Integer): array of Integer;',
                  '  var I: Integer := GlobalThreadIndex();'] + declarations + body + [
                  '  Result[I] := %s;' % finish, 'end;', '']
    for name, attribute in (('P', ''), ('N', '@Native')):
        if attribute:
            lines.append(attribute)
        lines += ['function %s(Values: array of Integer, I: Integer): Integer;' % name] \
            + declarations + body + ['  Result := %s;' % finish, 'end;', '']
    lines += ['var Data: array of Integer;', 'for var J := 0..%d do' % (SIZE - 1),
              '  Data.Add((J * 37) mod 101);']
    sources = [('plain', 'P(Data, J)'), ('native', 'N(Data, J)')]
    if not plain:
        lines.append('var Items := F(Data);')
        sources.insert(0, ('gpu', 'Items[J]'))
    for tag, source in sources:
        lines += ['var T_%s: Integer := 0;' % tag, 'for var J := 0..%d do' % (SIZE - 1),
                  '  T_%s := (T_%s * 31 + %s) mod 1000003;' % (tag, tag, source),
                  "PrintLine('%s ', T_%s);" % (tag, tag)]
    return '\n'.join(lines) + '\n'


def run(exe, path):
    try:
        done = subprocess.run([exe, str(path)], capture_output=True, text=True, errors='replace',
                              timeout=120, stdin=subprocess.DEVNULL,
                              env=dict(os.environ, TOPAZ_NO_AUTOJIT='1'))
    except subprocess.TimeoutExpired:
        return -1, 'TIMEOUT'
    return done.returncode, done.stdout + done.stderr


def main():
    exe = str(pathlib.Path(sys.argv[1]).resolve())
    count = int(sys.argv[2]) if len(sys.argv) > 2 else 100
    reference = str(pathlib.Path(sys.argv[3]).resolve()) if len(sys.argv) > 3 else None
    matched = skipped = 0
    with tempfile.TemporaryDirectory() as folder:
        path = pathlib.Path(folder) / 'kernel.tpz'
        for seed in range(count):
            path.write_text(program(seed), encoding='utf-8')
            code, output = run(exe, path)
            values = {line.split()[0]: line.split()[1] for line in output.splitlines()
                      if line.split()[:1] in (['gpu'], ['plain'], ['native'])}
            ok = code == 0 and len(values) == 3 and len(set(values.values())) == 1
            if ok and reference:
                expected = run(reference, path)
                if expected[0] != 0:
                    skipped += 1
                else:
                    ok = expected[1] == output
            if ok:
                matched += 1
            else:
                print('seed %d differs: exit %d %s\n%s' % (seed, code, values, output[-400:]))
    print('%d/%d programs match (%d without a reference result)' % (matched, count, skipped))
    sys.exit(0 if matched == count else 1)


if __name__ == '__main__':
    main()
