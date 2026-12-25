# Folha dos desenhos de bancada/P4_golpes. uso: python P4_golpes.py <entrada.json> <saida.png> [sombra=1] [escala] [grupos lado a lado] [colunas, ex. 0,1,3] [de:ate]
import sys, json, cv2, numpy as np
ent, sai = sys.argv[1:3]
sombra = len(sys.argv) > 3 and sys.argv[3] == '1'
K = int(sys.argv[4]) if len(sys.argv) > 4 else 4
grupos = int(sys.argv[5]) if len(sys.argv) > 5 else 2
rows = json.load(open(ent, encoding='utf8'))
if len(sys.argv) > 7: a, b = sys.argv[7].split(':'); rows = rows[int(a):int(b)]
cols = [int(x) for x in sys.argv[6].split(',')] if len(sys.argv) > 6 and sys.argv[6] != '-' else range(len(rows[0]['cells']))
W, H, CX, CY = 60, 44, 28, 39  # janela em pixels do desenho; o pé fica em CX, CY
U = 24
def celula(cel, pal):
    im = np.full((H * K, W * K, 3), (226, 233, 238), np.uint8)
    cv2.line(im, (0, CY * K), (W * K, CY * K), (150, 170, 180), 1)
    g = cel['grid']; n = len(g)
    th = np.radians(cel['r']); c, s = np.cos(th), np.sin(th)
    M = np.zeros((n, n, 4), np.uint8)
    for y, l in enumerate(g):
        for x, ch in enumerate(l):
            p = pal.get(ch)
            if p: M[y, x] = (45, 32, 40, 255) if sombra else (p[2], p[1], p[0], 255)
    # cada ponto da janela volta para a grade: centro x,y; tamanho w,h; giro r
    yy, xx = np.mgrid[0:H * K, 0:W * K]
    X = ((xx + .5) / K - CX) / U + .5 - cel['x']; Y = ((yy + .5) / K - CY) / U + 1 - cel['y']
    u = (X * c + Y * s) / cel['w'] + .5; v = (-X * s + Y * c) / cel['h'] + .5
    ok = (u >= 0) & (u < 1) & (v >= 0) & (v < 1)
    q = M[(np.clip(v, 0, .9999) * n).astype(int), (np.clip(u, 0, .9999) * n).astype(int)]
    ok &= q[..., 3] > 0
    im[ok] = q[ok][:, :3]
    return im
out = []
for r in rows:
    l = np.hstack([celula(r['cells'][i], r['pal']) for i in cols if i < len(r['cells'])])
    cv2.putText(l, r['name'], (4, 14), cv2.FONT_HERSHEY_SIMPLEX, .45, (60, 60, 60), 1, cv2.LINE_AA)
    cv2.rectangle(l, (0, 0), (l.shape[1] - 1, l.shape[0] - 1), (190, 200, 205), 1)
    out.append(l)
while len(out) % grupos: out.append(np.full_like(out[0], 255))
im = np.vstack([np.hstack(out[i:i + grupos]) for i in range(0, len(out), grupos)])
cv2.imencode('.' + sai.rsplit('.', 1)[1], im)[1].tofile(sai); print(im.shape)
