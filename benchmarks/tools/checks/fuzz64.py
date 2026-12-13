import os
import pathlib
import random
import subprocess
import sys
import tempfile

ROOT = pathlib.Path(__file__).resolve().parents[3]
EDGES = [0, 1, -1, 2, -13, 63, 64, 1023, 2147483647, -2147483647, 2147483648, 4294967295, 4294967296,
         -4294967297, 123456789012, -987654321098, 9223372036854775807, -9223372036854775807,
         4611686018427387904, 72057594037927936, 1311768467463790320]
UNSIGNED_EDGES = [0, 1, 2, 63, 2147483648, 4294967295, 4294967296, 123456789012,
                  9223372036854775807, 1311768467463790320]


class Program:
    def __init__(self, rng, unsigned):
        self.rng = rng
        self.unsigned = unsigned
        self.type = 'LongNatural' if unsigned else 'LongInteger'

    def atom(self):
        rng = self.rng
        roll = rng.random()
        if roll < 0.7:
            return rng.choice(['A', 'B', 'X', 'Y'])
        if roll < 0.85:
            return str(rng.randint(1, 97))
        return str(rng.choice([5000000000, 4294967296, 1311768467463790320, 999999999999]))

    def expression(self, depth=0):
        rng = self.rng
        if depth > 1 or rng.random() < 0.3:
            return self.atom()
        a = self.expression(depth + 1)
        b = self.expression(depth + 1)
        kind = rng.randint(0, 8)
        if self.unsigned:
            kind = rng.choice([0, 1, 4, 8, 9])
            if kind == 9:
                return '(%s %s (%s mod 1000 + 1))' % (a, rng.choice(['div', 'mod']), b)
        if kind == 0:
            return '(%s %s %s)' % (a, rng.choice(['+', '-']), b)
        if kind == 1:
            return '(%s * %s)' % (a, b)
        if kind == 2:
            return '(%s %s %s)' % (a, rng.choice(['and', 'or', 'xor']), b)
        if kind == 3:
            count = str(rng.randint(0, 63)) if rng.random() < 0.6 else '(Y and 63)'
            return '(%s %s %s)' % (a, rng.choice(['shl', 'shr']), count)
        if kind == 4:
            return '(%s %s %d)' % (a, rng.choice(['div', 'mod']), rng.randint(1, 100000))
        if kind == 5:
            return '(%s %s ((%s and 9223372036854775807) or 1))' % (a, rng.choice(['div', 'mod']), b)
        if kind == 6:
            return '(%s %s ((%s and 1023) + 1))' % (a, rng.choice(['div', 'mod']), b)
        if kind == 7 and not self.unsigned:
            return '(%s %s (0 - ((%s and 1099511627775) or 3)))' % (a, rng.choice(['div', 'mod']), b)
        return '(%s + %s)' % (a, b)

    def condition(self):
        return '%s %s %s' % (self.expression(1), self.rng.choice(['<', '>', '=', '<>', '<=', '>=']),
                             self.expression(1))

    def body(self):
        rng = self.rng
        lines = ['  var X: %s := %s;' % (self.type, rng.choice(['A', 'B', '12345678901'])),
                 '  var Y: %s := %s;' % (self.type, rng.choice(['A', 'B', '7'])),
                 '  var K: Integer;']
        for _ in range(rng.randint(2, 5)):
            kind = rng.randint(1 if self.unsigned else 0, 4)
            target = rng.choice(['X', 'Y'])
            if kind == 0:
                lines.append('  if %s then' % self.condition())
                lines.append('    %s := %s' % (target, self.expression()))
                lines.append('  else')
                lines.append('    %s += %s;' % (target, self.atom()))
            elif kind == 1:
                lines.append('  for K := 0..%d do' % rng.randint(1, 4))
                lines.append('    %s := %s;' % (target, self.expression()))
            elif kind == 2:
                lines.append('  %s %s %s;' % (target, rng.choice(['+=', '-=', '*=']), self.expression()))
            else:
                lines.append('  %s := %s;' % (target, self.expression()))
        lines.append('  Result := X xor Y;' if not self.unsigned and rng.random() < 0.8 else '  Result := X + Y;')
        return lines


def generate(seed):
    rng = random.Random(seed)
    lines = ['use Core.GPU(*);', '']
    calls = []
    for index in range(3):
        shape = rng.choice(['signed', 'signed', 'unsigned', 'double', 'mixed'])
        program = Program(rng, shape == 'unsigned')
        kind = program.type
        returns = 'Double' if shape == 'double' else kind
        parameters = 'A: %s, B: %s' % (kind, kind)
        body = program.body()
        if shape == 'mixed':
            body.insert(3, '  var S: Integer := 100000;')
            body.insert(4, '  X := X + S * %d;' % rng.randint(1, 1000))
            body.insert(5, '  Y := Y shr (S and 31);')
            body.insert(6, '  if X > S then')
            body.insert(7, '    Y += S;')
        for prefix, attribute in (('K', '@Kernel([1, 1, 1])'), ('N', '@Native')):
            lines.append(attribute)
            lines.append('function %s%d(%s): %s;' % (prefix, index, parameters, returns))
            lines.extend(body)
            lines.append('end;')
            lines.append('')
        edges = UNSIGNED_EDGES if shape == 'unsigned' else EDGES
        for _ in range(6):
            calls.append((index, rng.choice(edges), rng.choice(edges), kind))
    lines.append('var Wrong := 0;')
    for number, (index, a, b, kind) in enumerate(calls):
        lines.append('var A%d: %s := %d;' % (number, kind, a))
        lines.append('var B%d: %s := %d;' % (number, kind, b))
        lines.append('var G%d := K%d(A%d, B%d);' % (number, index, number, number))
        lines.append('var H%d := N%d(A%d, B%d);' % (number, index, number, number))
        lines.append("if G%d <> H%d then begin" % (number, number))
        lines.append("  PrintLine('differs K%d(', A%d, ', ', B%d, ') ', G%d, ' ', H%d);"
                     % (index, number, number, number, number))
        lines.append('  Wrong += 1;')
        lines.append('end;')
    lines.append("PrintLine('wrong ', Wrong);")
    return '\n'.join(lines) + '\n'


def run(exe, path, emulate):
    environment = dict(os.environ)
    environment.pop('TOPAZ_GPU_EMULATE_INT64', None)
    if emulate:
        environment['TOPAZ_GPU_EMULATE_INT64'] = '1'
    done = subprocess.run([exe, str(path), '-p', str(ROOT / 'release' / 'packages')],
                          capture_output=True, timeout=600, env=environment)
    return done.returncode, (done.stdout + done.stderr).decode('utf-8', 'replace')


def main():
    exe = str(pathlib.Path(sys.argv[1]).resolve())
    count = int(sys.argv[2]) if len(sys.argv) > 2 else 20
    first = int(sys.argv[3]) if len(sys.argv) > 3 else 0
    failures = 0
    with tempfile.TemporaryDirectory() as folder:
        for seed in range(first, first + count):
            path = pathlib.Path(folder) / ('fuzz64_%d.tpz' % seed)
            path.write_text(generate(seed), encoding='utf-8')
            for emulate in (False, True):
                code, output = run(exe, path, emulate)
                if code != 0 or not output.strip().endswith('wrong 0'):
                    failures += 1
                    name = 'emulated' if emulate else 'shader model 6'
                    print('seed %d (%s), exit %d:\n%s' % (seed, name, code, output[:1500]))
                    (pathlib.Path(tempfile.gettempdir()) / ('fuzz64_failed_%d.tpz' % seed)).write_text(
                        generate(seed), encoding='utf-8')
            if failures >= 6:
                break
    print('%d/%d programs match on both paths, %d failures' % (count - min(failures, count), count, failures))
    sys.exit(1 if failures else 0)


main()
