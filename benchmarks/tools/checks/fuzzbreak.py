import os, random, subprocess, sys, tempfile


class Break(Exception):
    pass


class Continue(Exception):
    pass


def block(r, depth, ids):
    out = []
    for _ in range(r.randint(1, 3)):
        choice = r.random()
        if choice < 0.35:
            out.append(('add', r.randint(1, 9)))
        elif choice < 0.6 and depth < 3:
            ids[0] += 1
            out.append(('loop', r.choice(['while', 'for', 'repeat']), 'v%d' % ids[0], r.randint(1, 4),
                        block(r, depth + 1, ids)))
        elif depth > 0:
            levels = r.choice([1, 1, r.randint(1, depth), -1])
            condition = None if r.random() < 0.15 else (r.randint(2, 5), r.randint(0, 1))
            out.append((r.choice(['break', 'continue']), levels, condition))
        else:
            out.append(('add', 1))
    return out


def topaz(body, pad, top):
    out = []
    for item in body:
        if item[0] == 'add':
            out.append(pad + 's := (s * 3 + %d) mod 100003;' % item[1])
        elif item[0] == 'loop':
            kind, name, count, inner = item[1:]
            if kind == 'for':
                out.append(pad + 'for %s := 1..%d do begin' % (name, count))
                out += topaz(inner, pad + '  ', top)
                out.append(pad + 'end;')
            elif kind == 'while':
                out.append(pad + '%s := 0;' % name)
                out.append(pad + 'while %s < %d do begin' % (name, count))
                out.append(pad + '  %s += 1;' % name)
                out += topaz(inner, pad + '  ', top)
                out.append(pad + 'end;')
            else:
                out.append(pad + '%s := 0;' % name)
                out.append(pad + 'repeat')
                out.append(pad + '  %s += 1;' % name)
                out += topaz(inner, pad + '  ', top)
                out.append(pad + 'until %s >= %d;' % (name, count))
        else:
            word, levels, condition = item
            if levels == -1:
                word += '(exit)'
            elif levels > 1 or condition is None:
                word += '(%d)' % levels
            if condition:
                word += ' if s mod %d = %d' % condition
            out.append(pad + word + ';')
    return out


def model(body, state, depth):
    for item in body:
        if item[0] == 'add':
            state[0] = (state[0] * 3 + item[1]) % 100003
        elif item[0] == 'loop':
            count, inner = item[3], item[4]
            for _ in range(count):
                try:
                    model(inner, state, depth + 1)
                except Break as signal:
                    if signal.args[0] > 1:
                        raise Break(signal.args[0] - 1)
                    break
                except Continue as signal:
                    if signal.args[0] > 1:
                        raise Continue(signal.args[0] - 1)
        else:
            word, levels, condition = item
            if condition is None or state[0] % condition[0] == condition[1]:
                raise (Break if word == 'break' else Continue)(depth if levels == -1 else levels)


def names(body):
    for item in body:
        if item[0] == 'loop':
            yield item[2]
            yield from names(item[4])


def case(seed):
    r = random.Random(seed)
    ids = [0]
    tree = [('loop', 'while', 'top', 3, block(r, 1, ids))]
    state = [0]
    model(tree, state, 0)
    variables = ''.join('  var %s: Integer;\n' % n for n in names(tree))
    code = ('function Run(): Integer;\n  var s := 0;\n' + variables +
            '\n'.join(topaz(tree, '  ', True)) + '\n  Result := s;\nend;\n')
    return code, str(state[0])


exe = os.path.abspath(sys.argv[1])
count = int(sys.argv[2]) if len(sys.argv) > 2 else 300
bad = 0
with tempfile.TemporaryDirectory(ignore_cleanup_errors=True) as work:
    path = os.path.join(work, 'b.tpz')
    for seed in range(count):
        code, wanted = case(seed)
        for mode, attr, off in (('plain', '', '1'), ('auto', '', ''), ('native', '@Native\n', '')):
            open(path, 'w').write(attr + code + 'PrintLine(String(Run()));\n')
            env = dict(os.environ)
            env.pop('TOPAZ_NO_AUTOJIT', None)
            if off:
                env['TOPAZ_NO_AUTOJIT'] = off
            try:
                got = subprocess.run([exe, path], capture_output=True, text=True, errors='replace',
                                     timeout=20, env=env, stdin=subprocess.DEVNULL).stdout.strip()
            except subprocess.TimeoutExpired:
                got = 'TIMEOUT'
            if got != wanted:
                bad += 1
                print('seed', seed, mode, 'wanted', wanted, 'got', got[:200])
                break
        if bad >= 4:
            break
print('%d programs checked, %d wrong' % (seed + 1, bad))
sys.exit(bad != 0)
