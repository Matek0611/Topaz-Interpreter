"""Random programs with block variables, repeat, case, typed and stepped counters and bit operators.
Each runs with automatic compilation on and off, and the outputs must match.
Usage: python fuzzblocks.py <topaz> [count]"""
import os
import pathlib
import random
import subprocess
import sys
import tempfile


class Generator:
    def __init__(self, seed):
        self.rng = random.Random(seed)
        self.blocks = 0

    def value(self, names):
        rng = self.rng
        if rng.random() < 0.3:
            return str(rng.randint(-9, 40))
        return rng.choice(names)

    def expression(self, names):
        rng = self.rng
        a, b = self.value(names), self.value(names)
        op = rng.choice(['+', '-', '*', 'and', 'or', 'xor', 'shl', 'shr', 'mod', 'div'])
        if op in ('mod', 'div'):
            return '(%s %s %d)' % (a, op, rng.randint(1, 97))
        if op in ('shl', 'shr'):
            return '(%s %s %d)' % (a, op, rng.randint(0, 34))
        return '(%s %s %s)' % (a, op, b)

    def condition(self, names):
        return '%s %s %s' % (self.value(names), self.rng.choice(['<', '>', '=', '<>', '<=', '>=']),
                             self.value(names))

    def block(self, depth, indent, names, loops):
        rng = self.rng
        lines = []
        local = list(names)
        for _ in range(rng.randint(0, 2)):
            name = rng.choice(['U', 'V', 'W'])
            if name in local:
                continue
            kind = rng.randint(0, 2)
            if kind == 0:
                lines.append('%svar %s := %s;' % (indent, name, self.expression(local)))
            elif kind == 1:
                lines.append('%svar %s: Integer := %s;' % (indent, name, self.value(local)))
            else:
                lines.append('%svar %s: Integer;' % (indent, name))
                lines.append('%s%s += %s;' % (indent, name, self.value(local)))
            local.append(name)
        for _ in range(rng.randint(1, 4)):
            kind = rng.randint(0, 10)
            inner = indent + '  '
            if kind < 4 or depth >= 3:
                lines.append('%sS := (S + %s) mod 100003;' % (indent, self.expression(local)))
            elif kind == 4:
                lines.append('%sif %s then begin' % (indent, self.condition(local)))
                lines += self.block(depth + 1, inner, local, loops)
                if rng.random() < 0.5:
                    lines.append(indent + 'end else begin')
                    lines += self.block(depth + 1, inner, local, loops)
                lines.append(indent + 'end;')
            elif kind == 5 and loops < 3:
                counter = 'L%d' % loops
                first, last = rng.randint(-3, 5), rng.randint(-3, 8)
                typed = ': Integer' if rng.random() < 0.3 else ''
                step = rng.choice(['', '', ' : 2', ' : -1', ' : -3', ' : 0'])
                lines.append('%sfor var %s%s := %d..%d%s do begin' % (indent, counter, typed, first, last, step))
                lines += self.block(depth + 1, inner, local + [counter], loops + 1)
                lines.append(indent + 'end;')
            elif kind == 6 and loops < 3:
                self.blocks += 1
                counter = 'R%d' % self.blocks
                lines.append('%svar %s := 0;' % (indent, counter))
                lines.append('%srepeat' % indent)
                lines.append('%s%s += 1;' % (inner, counter))
                lines += self.block(depth + 1, inner, local + [counter], loops + 1)
                lines.append('%suntil %s >= %d;' % (indent, counter, rng.randint(1, 4)))
            elif kind == 7:
                lines.append('%scase %s mod %d of' % (indent, self.value(local), rng.randint(2, 6)))
                for label in rng.sample(['0', '1', '-1', '2', '3, 4', '-2, -3'], rng.randint(1, 3)):
                    lines.append('%s%s: begin' % (inner, label))
                    lines += self.block(depth + 1, inner + '  ', local, loops)
                    lines.append(inner + 'end;')
                if rng.random() < 0.6:
                    lines.append(indent + 'else')
                    lines.append('%sS := (S + 5) mod 100003;' % inner)
                lines.append(indent + 'end;')
            elif kind == 8 and loops > 0:
                lines.append('%s%s if %s;' % (indent, rng.choice(['break', 'continue']),
                                             self.condition(local)))
            else:
                lines.append('%sS := (S xor %s) mod 100003;' % (indent, self.value(local)))
        return lines

    def program(self):
        body = self.block(0, '    ', ['S', 'I'], 0)
        function = ['function F(N: Integer): Integer;', '  var S := 0;',
                    '  for var I := 0..N do begin'] + body + ['  end;', '  Result := S;', 'end;',
                                                             'PrintLine(F(150));']
        self.blocks = 100
        body = self.block(0, '  ', ['S', 'I'], 0)
        top = ['var S := 0;', 'for var I := 0..120 do begin'] + body + ['end;', 'PrintLine(S);']
        return '\n'.join(function + top) + '\n'


def main():
    exe = str(pathlib.Path(sys.argv[1]).resolve())
    count = int(sys.argv[2]) if len(sys.argv) > 2 else 300
    matched = rejected = 0
    with tempfile.TemporaryDirectory() as folder:
        path = pathlib.Path(folder) / 'blocks.tpz'
        for seed in range(count):
            path.write_text(Generator(seed).program(), encoding='utf-8')
            results = []
            for off in ('', '1'):
                done = subprocess.run([exe, str(path)], capture_output=True, text=True, errors='replace',
                                      timeout=120, stdin=subprocess.DEVNULL,
                                      env=dict(os.environ, TOPAZ_NO_AUTOJIT=off))
                results.append((done.returncode, done.stdout + done.stderr))
            if results[0] == results[1]:
                matched += 1
                rejected += results[0][0] != 0
            else:
                print('seed %d differs\ncompiled: %s\ninterpreted: %s' % (seed, results[0], results[1]))
    print('%d/%d programs match (%d end in an error both ways)' % (matched, count, rejected))
    sys.exit(0 if matched == count else 1)


if __name__ == '__main__':
    main()
