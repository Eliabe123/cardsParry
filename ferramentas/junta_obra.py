# Junta uma obra feita em paralelo na obra principal (3 pontas), sem depender de CRLF/LF.
# uso: python junta_obra.py <base> <minha> <outra> [escreve]   -> sem "escreve" só mostra o que faria
import os, sys, subprocess, tempfile
base, minha, outra = sys.argv[1:4]
grava = 'escreve' in sys.argv[4:]
def le(p):
    return open(p, 'rb').read().replace(b'\r\n', b'\n') if os.path.isfile(p) else None
def lista(r):
    s = set()
    for d, _, fs in os.walk(r):
        for f in fs:
            if f.endswith(('.luau', '.lua', '.md', '.sh')): s.add(os.path.relpath(os.path.join(d, f), r).replace('\\', '/'))
    return s
novos, levou, juntou, briga, igual = [], [], [], [], 0
for rel in sorted(lista(outra)):
    o, b, m = (le(os.path.join(r, rel)) for r in (outra, base, minha))
    if o == b: continue
    if o == m: igual += 1; continue
    if b is None and m is None: novos.append(rel); res = o
    elif m == b: levou.append(rel); res = o
    elif b is None: briga.append((rel, 'novo nos dois lados')); continue
    elif m is None: briga.append((rel, 'apagado na minha, mudado na outra')); continue
    else:
        t = []
        for x in (m, b, o):
            f = tempfile.NamedTemporaryFile(delete=False, suffix='.luau'); f.write(x); f.close(); t.append(f.name)
        r = subprocess.run(['git', 'merge-file', '-p', '-L', 'MINHA', '-L', 'BASE', '-L', 'OUTRA', *t], capture_output=True)
        for x in t: os.unlink(x)
        res = r.stdout
        if r.returncode != 0: briga.append((rel, '%d trechos' % res.count(b'<<<<<<< MINHA')))
        else: juntou.append(rel)
    if grava:
        p = os.path.join(minha, rel); os.makedirs(os.path.dirname(p), exist_ok=True); open(p, 'wb').write(res)
for rel in sorted(x for x in lista(base) - lista(outra) if not x.startswith('ServerStorage')): print('APAGADO na outra:', rel)
print('novos %d | so da outra %d | juntados %d | iguais %d | COM BRIGA %d' % (len(novos), len(levou), len(juntou), igual, len(briga)))
for n, l in (('novo', novos), ('levou', levou), ('juntou', juntou)): print(n + ':', ', '.join(os.path.basename(x) for x in l))
for rel, q in briga: print('BRIGA', rel, q)
