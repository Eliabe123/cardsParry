# Folha de fotos das animações de N2_quadros.luau, com a mesma conta do SpriteAnimator (pé preso no chão). uso: python N2_quadros.py <a.json> <saida.png> [pixels por ponto] [espelha 0|1] [sombra 0|1]
import sys, json, math, cv2, numpy as np
rows = json.load(open(sys.argv[1], encoding='utf8')); S = int(sys.argv[3]) if len(sys.argv) > 3 else 4
flip = len(sys.argv) > 4 and sys.argv[4] == '1'; sil = len(sys.argv) > 5 and sys.argv[5] == '1'
def cell(f, pal, base):
    g = f['grid']; n = len(g); k = n / base
    im = np.zeros((n, n, 4), np.uint8)
    for y, l in enumerate(g):
        for x, ch in enumerate(l):
            c = pal.get(ch)
            if c: im[y, x] = (0, 0, 0, 255) if sil else (c[2], c[1], c[0], 255)
    B = base * S; W, H = int(B * 1.9), int(B * 1.55); fx, fy = W / 2, H - S * 2
    a = math.radians(f['r']); w, h = f['w'] * k, f['h'] * k
    low = 0
    if a:
        for y, l in enumerate(g):
            for x, ch in enumerate(l):
                if ch != '.':
                    for xx in (x, x + 1): low = max(low, math.sin(a) * (xx / n - .5) * w + math.cos(a) * ((y + 1 - n) / n) * h)
    # ponto da grade (u,v) -> tela
    sx, sy = w * B / n, h * B / n; ca, sa = math.cos(a), math.sin(a)
    ox, oy = fx + f['x'] / 24 * B, fy + f['y'] / 24 * B - low * B
    M = np.float32([[ca * sx, -sa * sy, ox - ca * sx * n / 2 + sa * sy * n], [sa * sx, ca * sy, oy - sa * sx * n / 2 - ca * sy * n]])
    r = cv2.warpAffine(im, M, (W, H), flags=cv2.INTER_NEAREST)
    bg = np.full((H, W, 3), (236, 236, 236) if sil else (74, 60, 58), np.uint8); bg[int(fy):] = (150, 150, 150) if sil else (96, 82, 84)
    m = r[..., 3:] > 0
    o = np.where(m, r[..., :3], bg)
    return o[:, ::-1] if flip else o
L = []
for r in rows:
    im = np.hstack([cell(f, r['pal'], r['base']) for f in r['frames']]).copy()
    if not sil: cv2.putText(im, r['name'], (4, 12), cv2.FONT_HERSHEY_SIMPLEX, 0.4, (255, 255, 255), 1, cv2.LINE_AA)
    L.append(im)
cols = int(sys.argv[6]) if len(sys.argv) > 6 else 0
if cols:
    h = max(l.shape[0] for l in L); w = max(l.shape[1] for l in L)
    L = [cv2.copyMakeBorder(l, h - l.shape[0], 0, 0, w - l.shape[1], cv2.BORDER_CONSTANT, value=(236, 236, 236)) for l in L]
    while len(L) % cols: L.append(np.full_like(L[0], 236))
    L = [np.hstack(L[i:i + cols]) for i in range(0, len(L), cols)]
w = max(l.shape[1] for l in L)
o = np.vstack([cv2.copyMakeBorder(l, 0, 2, 0, w - l.shape[1], cv2.BORDER_CONSTANT) for l in L])
cv2.imencode('.png' if sys.argv[2].endswith('png') else '.jpg', o)[1].tofile(sys.argv[2]); print(o.shape)
