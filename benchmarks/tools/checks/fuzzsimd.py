import os
import pathlib
import random
import subprocess
import sys
import tempfile

ROOT = pathlib.Path(__file__).resolve().parents[3]
VI = ['v%d.4i' % n for n in range(0, 6)]
VD = ['v%d.2d' % n for n in range(6, 11)]
VL = ['v%d.2l' % n for n in range(11, 14)]
WS = ['w%d' % n for n in range(4, 10)]
XS = ['x%d' % n for n in range(10, 13)]
DS = ['d%d' % n for n in range(20, 26)]
SIZE = 100000


class Body:
    def __init__(self, rng):
        self.rng = rng
        self.lines = []
        self.label = 0

    def put(self, text):
        self.lines.append('    ' + text)

    def index(self):
        rng = self.rng
        roll = rng.random()
        if roll < 0.15:
            return '#%d' % rng.choice([0, 1, 5, SIZE - 4, SIZE - 2, SIZE - 1, SIZE, -1])
        if roll < 0.75:
            return 'w2'
        self.put('add     w3, w2, #%d' % rng.randint(-2, 6))
        return 'w3'

    def vector(self):
        rng = self.rng
        kind = rng.random()
        if kind < 0.45:
            a, b, c = (rng.choice(VI) for _ in range(3))
            op = rng.choice(['add', 'sub', 'mul', 'smin', 'smax', 'and', 'orr', 'eor'])
            self.put('%-7s %s, %s, %s' % (op, a, b, c))
        elif kind < 0.8:
            a, b, c, d = (rng.choice(VD) for _ in range(4))
            op = rng.choice(['add', 'sub', 'mul', 'fadd', 'fsub', 'fmul', 'fdiv', 'smin', 'smax',
                             'fmin', 'fmax', 'fmadd'])
            if op == 'fmadd':
                self.put('fmadd   %s, %s, %s, %s' % (a, b, c, d))
                self.put('fmin    %s, %s, v14.2d' % (a, a))
            elif op == 'fdiv':
                self.put('fdiv    %s, %s, v15.2d' % (a, b))
            else:
                self.put('%-7s %s, %s, %s' % (op, a, b, c))
                if op in ('mul', 'fmul', 'add', 'fadd', 'sub', 'fsub'):
                    self.put('fmin    %s, %s, v14.2d' % (a, a))
        else:
            a, b, c = (rng.choice(VL) for _ in range(3))
            op = rng.choice(['add', 'sub', 'mul', 'smin', 'smax', 'and', 'orr', 'eor'])
            self.put('%-7s %s, %s, %s' % (op, a, b, c))

    def statement(self):
        rng = self.rng
        roll = rng.random()
        if roll < 0.14:
            self.put('ldr     %s, [%s, %s]' % (rng.choice(VI), rng.choice('AB'), self.index()))
        elif roll < 0.24:
            self.put('ldr     %s, [%s, %s]' % (rng.choice(VD), rng.choice('DE'), self.index()))
        elif roll < 0.33:
            self.put('str     %s, [%s, %s]' % (rng.choice(VI), rng.choice('AB'), self.index()))
        elif roll < 0.40:
            self.put('str     %s, [%s, %s]' % (rng.choice(VD), rng.choice('DE'), self.index()))
        elif roll < 0.44:
            self.put('ldr     %s, [%s, %s]' % (rng.choice(WS), rng.choice('AB'), self.index()))
        elif roll < 0.47:
            self.put('ldr     %s, [%s, %s]' % (rng.choice(DS), rng.choice('DE'), self.index()))
        elif roll < 0.51:
            self.put('str     %s, [%s, %s]' % (rng.choice(WS), rng.choice('AB'), self.index()))
        elif roll < 0.54:
            self.put('str     %s, [%s, %s]' % (rng.choice(DS), rng.choice('DE'), self.index()))
        elif roll < 0.57:
            self.put('dup     %s, %s' % (rng.choice(VI), rng.choice(WS)))
        elif roll < 0.59:
            self.put('dup     %s, %s' % (rng.choice(VD), rng.choice(DS)))
        elif roll < 0.61:
            self.put('dup     %s, %s' % (rng.choice(VL), rng.choice(XS)))
        elif roll < 0.64:
            self.put('addv    %s, %s' % (rng.choice(WS), rng.choice(VI)))
        elif roll < 0.66:
            self.put('addv    %s, %s' % (rng.choice(DS), rng.choice(VD)))
        elif roll < 0.68:
            self.put('addv    %s, %s' % (rng.choice(XS), rng.choice(VL)))
        elif roll < 0.70:
            self.put('len     w%d, [%s]' % (rng.randint(4, 9), rng.choice('ABDE')))
        elif roll < 0.72:
            self.put('sdiv    w%d, w%d, w%d' % tuple(rng.randint(4, 9) for _ in range(3)))
        else:
            self.vector()


def function(rng, name):
    double = rng.random() < 0.4
    body = Body(rng)
    for reg in WS + XS:
        body.put('mov     %s, #%d' % (reg, rng.choice([0, 1, -1, 7, 100000, 2147483647, -5])))
    for reg in DS:
        body.put('mov     %s, #%s' % (reg, rng.choice(['0.0', '1.5', '2.25', '100.0', '0.125'])))
    for reg in VI:
        body.put('movi    %s, #%d' % (reg, rng.choice([0, 1, -1, 3, 65537, 2147483647])))
    for reg in VL:
        body.put('movi    %s, #%d' % (reg, rng.choice([0, 1, -1, 3, 65537, 2147483647])))
    for reg in VD:
        body.put('movi    %s, #%s' % (reg, rng.choice(['0.0', '1.0', '2.5', '0.5'])))
    body.put('movi    v14.2d, #1000000.0')
    body.put('movi    v15.2d, #3.0')
    start = rng.choice([0, 0, 1, 3, SIZE - 20, SIZE - 9, -3 if rng.random() < 0.3 else 2])
    body.put('mov     w2, #%d' % start)
    body.put('mov     w1, #0')
    body.lines.append('  top:')
    body.put('cmp     w1, #%d' % rng.randint(1, 8))
    body.put('b.ge    out')
    for _ in range(rng.randint(3, rng.choice([8, 30]))):
        body.statement()
    body.put('add     w2, w2, #%d' % rng.choice([1, 2, 4, 5]))
    body.put('inc     w1')
    body.put('b       top')
    body.lines.append('  out:')
    if double:
        body.put('mov     d0, #0.0')
        for reg in VD:
            body.put('addv    d1, %s' % reg)
            body.put('fadd    d0, d0, d1')
        for reg in DS:
            body.put('fadd    d0, d0, %s' % reg)
    else:
        for reg in VI:
            body.put('addv    w3, %s' % reg)
            body.put('eor     w0, w0, w3')
            body.put('mul     w0, w0, #31')
        for reg in VL:
            body.put('addv    x3, %s' % reg)
            body.put('cvt     w13, x3')
            body.put('eor     w0, w0, w13')
            body.put('mul     w0, w0, #31')
        for reg in WS:
            body.put('eor     w0, w0, %s' % reg)
            body.put('mul     w0, w0, #31')
    kind = 'Double' if double else 'Integer'
    prefix = '    mov     w0, #0\n' if not double else ''
    return ('@Assembly\nfunction %s(A: array of Integer, B: array of Integer, D: array of Double, '
            'E: array of Double): %s;\n%s%s\nend;\n') % (name, kind, prefix, '\n'.join(body.lines))


def generate(seed):
    rng = random.Random(seed)
    parts = ['''var A: array of Integer;
var B: array of Integer;
var D: array of Double;
var E: array of Double;
var K: Integer;
for K := 0..%d do begin
  A.Add((K * 7919) mod 100003 - 50000);
  B.Add((K * 104729) mod 2000003 - 1000000);
  D.Add((K mod 1009) * 0.25 - 100.0);
  E.Add((K mod 733) * 0.5 + 1.0);
end;
function Check(Title: String): String;
  var I: Integer;
  var S: LongInteger := 0;
  var T: Double := 0.0;
  for I := 0..99 do begin
    S := S * 3 + A[I] + B[I] * 5 + A[%d - I] * 7 + B[%d - I] * 11;
    S := S mod 1000000007;
    T := T * 0.5 + D[I] + E[I] * 3.0 + D[%d - I] * 5.0 + E[%d - I] * 7.0;
  end;
  Result := Title + ' ' + String(S) + ' ' + String(T);
end;
''' % (SIZE - 1, SIZE - 1, SIZE - 1, SIZE - 1, SIZE - 1)]
    for number in range(12):
        name = 'F%d' % number
        parts.append(function(rng, name))
        parts.append('''try
  PrintLine(String(%s(A, B, D, E)));
except of Exception:
  PrintLine('error');
end;
PrintLine(Check('%s'));
''' % (name, name))
    return '\n'.join(parts)


def run(exe, path, interpret):
    env = dict(os.environ)
    env.pop('TOPAZ_NO_AUTOJIT', None)
    if interpret:
        env['TOPAZ_NO_AUTOJIT'] = '1'
    try:
        done = subprocess.run([exe, str(path), '-p', str(ROOT / 'release' / 'packages')], env=env,
                              capture_output=True, text=True, encoding='utf-8', errors='replace', timeout=120)
    except subprocess.TimeoutExpired:
        return -1, 'timeout'
    return done.returncode, done.stdout + done.stderr


def main():
    exe = str(pathlib.Path(sys.argv[1]).resolve())
    count = int(sys.argv[2]) if len(sys.argv) > 2 else 20
    first = int(sys.argv[3]) if len(sys.argv) > 3 else 0
    failures = 0
    done = 0
    with tempfile.TemporaryDirectory() as folder:
        for seed in range(first, first + count):
            done += 1
            path = pathlib.Path(folder) / ('fuzzsimd_%d.tpz' % seed)
            path.write_text(generate(seed), encoding='utf-8')
            native = run(exe, path, False)
            interpreted = run(exe, path, True)
            if native != interpreted or interpreted[0] != 0:
                failures += 1
                print('seed %d: exit %d / %d' % (seed, native[0], interpreted[0]))
                left = native[1].splitlines()
                right = interpreted[1].splitlines()
                for index in range(max(len(left), len(right))):
                    x = left[index] if index < len(left) else ''
                    y = right[index] if index < len(right) else ''
                    if x != y or interpreted[0] != 0:
                        print('  native     : %s\n  interpreted: %s' % (x[:300], y[:300]))
                        break
                (pathlib.Path(tempfile.gettempdir()) / ('fuzzsimd_failed_%d.tpz' % seed)).write_text(
                    generate(seed), encoding='utf-8')
            if failures >= 6:
                break
    print('%d/%d programs match the interpreter, %d failures' % (done - failures, done, failures))
    sys.exit(1 if failures else 0)


main()
