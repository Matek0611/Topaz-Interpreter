import os, random, subprocess, sys, tempfile

def gen_expr(names, depth=0):
    if depth > 1 or random.random() < 0.4:
        return random.choice(names + [str(random.randint(0, 9))])
    op = random.choice(['+', '-', '*', 'mod', 'div'])
    right = gen_expr(names, depth + 1)
    if op in ('mod', 'div') and random.random() < 0.8:
        right = str(random.randint(1, 9))
    return '(%s %s %s)' % (gen_expr(names, depth + 1), op, right)

def generator(index):
    names = ['n', 'k', 'a', 'b']
    out = ['generator G%d(n: Integer, k: Integer): Integer;' % index,
           '  var a := 0;', '  var b: Integer := 1;', '  var i: Integer;', '  var j := 0;']
    def stmt(indent, depth):
        r = random.random()
        pad = ' ' * indent
        if r < 0.3:
            out.append('%syield %s;' % (pad, gen_expr(names)))
        elif r < 0.5:
            out.append('%s%s := %s mod 10007;' % (pad, random.choice('ab'), gen_expr(names)))
        elif r < 0.65 and depth < 2:
            out.append('%sif %s > %s then begin' % (pad, gen_expr(names), gen_expr(names)))
            stmt(indent + 2, depth + 1)
            out.append(pad + 'end else begin')
            stmt(indent + 2, depth + 1)
            out.append(pad + 'end;')
        elif r < 0.8 and depth == 0:
            out.append('%sfor i := 0..%d do begin' % (pad, random.randint(0, 5)))
            stmt(indent + 2, depth + 1)
            stmt(indent + 2, depth + 1)
            out.append(pad + 'end;')
        else:
            out.append('%syield a + b;' % pad)
    out.append('  while j < n do begin')
    for _ in range(random.randint(1, 4)):
        stmt(4, 0)
    out.append('    j += 1;')
    out.append('  end;')
    if random.random() < 0.5:
        out.append('  yield a;')
    out.append('end;')
    return out

def program():
    out = generator(1) + generator(2)
    out += ['var S := 0;', 'var C := 0;', 'var X: Integer;', 'var Y: Integer;']
    def body(var):
        lines = ['S := (S * 7 + %s) mod 100003;' % var, 'C += 1;']
        r = random.random()
        if r < 0.2:
            lines.append('if C > %d then begin break; end;' % random.randint(1, 20))
        elif r < 0.3:
            lines.append('if %s mod 2 = 0 then begin continue; end;' % var)
        return lines
    out += ['for X in G1(%d, %d) do begin' % (random.randint(0, 30), random.randint(0, 9))]
    out += ['  ' + l for l in body('X')]
    if random.random() < 0.4:
        out += ['  for Y in G2(%d, X mod 5) do begin' % random.randint(0, 4)]
        out += ['    ' + l for l in body('Y')]
        out += ['  end;']
    out += ['end;', 'PrintLine(S);', 'PrintLine(C);', 'PrintLine(X);']
    out += ['var H := G2(%d, 3);' % random.randint(0, 6),
            'for X in H do begin PrintLine(X); if X > 3 then begin break; end; end;',
            'for X in H do PrintLine(X);',
            'function Run(N: Integer): Integer;',
            '  var T := 0;', '  var V: Integer;',
            '  for V in G1(N, 2) do T := (T + V) mod 100003;',
            '  for var W in G2(N mod 7, 1) do T := (T * 3 + W) mod 100003;',
            '  for var A in G1(N mod 5, 0) do',
            '    for var C2 in G1(A mod 4, 1) do T := (T + A * 5 + C2) mod 100003;',
            '  exit T;', 'end;', 'PrintLine(Run(%d));' % random.randint(0, 50)]
    return '\n'.join(out) + '\n'

def array_program():
    kind = random.choice(['Integer', 'Double'])
    out = ['generator A(p: array of %s, q: array of %s, k: Integer): %s;' % (kind, kind, kind),
           '  var s: %s;' % kind, '  var v: %s;' % kind]
    def loop(indent, var, depth):
        pad = ' ' * indent
        out.append('%sfor %s%s in %s do begin' % (pad, 'var ' if var != 'v' else '', var, random.choice('pq')))
        for _ in range(random.randint(1, 3)):
            r = random.random()
            if r < 0.35:
                out.append('%s  yield %s + s;' % (pad, var))
            elif r < 0.5:
                out.append('%s  s := s + %s;' % (pad, var))
            elif r < 0.65:
                out.append('%s  if %s > %d then begin %s; end;' % (pad, var, random.randint(0, 40), random.choice(['continue', 'break'])))
            elif r < 0.8 and depth < 1:
                loop(indent + 2, 'w%d' % indent, depth + 1)
            else:
                out.append('%s  if %s < k then begin yield s; end;' % (pad, var))
        out.append(pad + 'end;')
    for n in range(random.randint(1, 3)):
        loop(2, random.choice(['v', 'x%d' % n]), 0)
    out += ['  yield s;', 'end;', 'var p: array of %s;' % kind, 'var q: array of %s;' % kind]
    for name in 'pq':
        for _ in range(random.randint(0, 7)):
            out.append('%s.Add(%d);' % (name, random.randint(0, 50)))
    out += ['function Run(k: Integer): Integer;', '  var c := 0;',
            '  for var y in A(p, q, k) do begin', '    PrintLine(y);', '    c += 1;',
            '    if c > 60 then begin break; end;']
    for _ in range(random.randint(0, 3)):
        name = random.choice('pq')
        at = random.randint(1, 8)
        action = random.choice([
            'if %s.Size() > 0 then begin %s[0] := %d; end;' % (name, name, random.randint(0, 50)),
            'if %s.Size() < 12 then begin %s.Add(%d); end;' % (name, name, random.randint(0, 50)),
            'if %s.Size() > 2 then begin %s.Delete(1, %s.Size() - 1); end;' % (name, name, name)])
        out.append('    if c = %d then begin %s end;' % (at, action))
    out += ['  end;', '  exit c;', 'end;']
    if random.random() < 0.5:
        out += ['try', '  PrintLine(Run(%d));' % random.randint(0, 40), 'except', "  PrintLine('caught');", 'end;']
    else:
        out.append('PrintLine(Run(%d));' % random.randint(0, 40))
    out.append('PrintLine(p.Size() * 100 + q.Size());')
    return '\n'.join(out) + '\n'

def consumer_program():
    source = array_program()
    head = source[:source.index('function Run(')]
    out = ['function Run(k: Integer): Integer;', '  var p: array of ' + ('Double' if 'array of Double' in head else 'Integer') + ';']
    kind = out[1].split()[-1][:-1]
    out.append('  var q: array of %s;' % kind)
    for name in 'pq':
        for _ in range(random.randint(0, 7)):
            out.append('  %s.Add(%d);' % (name, random.randint(0, 50)))
    out += ['  var c := 0;', '  var t: %s;' % kind,
            '  for var r := 1..%d do' % random.randint(1, 4),
            '    for var y in A(%s, %s, k) do begin' % (random.choice('pq'), random.choice('pq')),
            '      t := t + y;', '      c += 1;',
            '      if c > 200 then begin break; end;']
    for _ in range(random.randint(0, 3)):
        name = random.choice('pq')
        action = random.choice(['if %s.Size() < 12 then begin %s.Add(%d); end;' % (name, name, random.randint(0, 50)),
                                'c := c + %s.Size();' % name,
                                'c := c + 100 div (%d - r);' % random.randint(2, 9)])
        out.append('      if c = %d then begin %s end;' % (random.randint(1, 8), action))
    out += ['    end;', '  PrintLine(t);', '  PrintLine(p.Size() * 100 + q.Size());', '  exit c;', 'end;']
    call = 'PrintLine(Run(%d));' % random.randint(0, 40)
    if random.random() < 0.5:
        out += ['try', '  ' + call, 'except', "  PrintLine('caught');", 'end;']
    else:
        out.append(call)
    return head[:head.index('var p: array of')] + '\n'.join(out) + '\n'

def run(exe, path, off):
    env = dict(os.environ)
    if off:
        env['TOPAZ_NO_AUTOJIT'] = '1'
    try:
        p = subprocess.run([exe, path], capture_output=True, timeout=20, env=env, stdin=subprocess.DEVNULL)
    except subprocess.TimeoutExpired:
        return ('timeout',)
    return (p.returncode, p.stdout, p.stderr)

exe = os.path.abspath(sys.argv[1])
count = int(sys.argv[2]) if len(sys.argv) > 2 else 300
bad = errors = 0
with tempfile.TemporaryDirectory(ignore_cleanup_errors=True) as work:
    path = os.path.join(work, 'g.tpz')
    for seed in range(count):
        random.seed(seed)
        source = (program, array_program, consumer_program)[seed % 3]()
        open(path, 'w').write(source)
        a, b = run(exe, path, False), run(exe, path, True)
        errors += a[0] != 0
        if a != b:
            bad += 1
            if bad <= 3:
                open(os.path.join(os.path.dirname(exe), 'genfail%d.tpz' % seed), 'w').write(source)
                print('seed', seed, a, b)
print('%d/%d programs match (%d ended with an error)' % (count - bad, count, errors))
sys.exit(bad != 0)
