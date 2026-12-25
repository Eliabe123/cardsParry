# Desenha as peças de N2_arena.luau como a câmera da luta vê (mesma lente, mesma névoa aproximada). uso: python N2_arena.py <a.json> <saida.jpg> [dia|tarde|noite] [colunas] [largura] [câmera x,y,z,olhax,olhay,olhaz]
import sys, json, math, cv2, numpy as np
D = json.load(open(sys.argv[1], encoding='utf8')); HORA = sys.argv[3] if len(sys.argv) > 3 else 'dia'
COLS = int(sys.argv[4]) if len(sys.argv) > 4 else 1; W = int(sys.argv[5]) if len(sys.argv) > 5 else 960; H = int(W * 0.485)
LUZ = {'dia': ((150, 205, 245), (96, 160, 225), (190, 215, 240), 1.0, (255, 250, 240)), 'tarde': ((250, 190, 150), (120, 120, 180), (235, 170, 140), 0.86, (255, 226, 200)), 'noite': ((40, 52, 110), (14, 18, 52), (55, 70, 125), 0.42, (190, 200, 255))}[HORA]
cam = [float(v) for v in sys.argv[6].split(',')] if len(sys.argv) > 6 and ',' in sys.argv[6] else None
def draw(S):
    d = 22.5; eye = np.array(cam[:3]) if cam else np.array([1.8, 5 + d * .15, d]); at = np.array(cam[3:]) if cam else np.array([2., 5., 0.])
    f = at - eye; f /= np.linalg.norm(f); r = np.cross(f, [0, 1, 0]); r /= np.linalg.norm(r); u = np.cross(r, f)
    F = H / 2 / math.tan(math.radians(26))
    img = np.zeros((H, W, 3), np.float32); zb = np.full((H, W), 1e-6, np.float32); glow = np.zeros((H, W, 3), np.float32)
    for y in range(H): 
        k = y / H; img[y] = np.array(LUZ[1]) * (1 - min(1, k * 1.7)) + np.array(LUZ[0]) * min(1, k * 1.7)
    indoor = bool(S.get('back'))
    def proj(P):
        q = P - eye; return np.stack([q @ r, q @ u, q @ f], -1)
    def poly(P, col, a, neon):
        c = proj(P); out = []; N = 0.6
        for i in range(len(c)):
            p, q = c[i], c[(i + 1) % len(c)]
            if p[2] > N: out.append(p)
            if (p[2] > N) != (q[2] > N): t = (N - p[2]) / (q[2] - p[2]); out.append(p + (q - p) * t)
        if len(out) < 3: return
        c = np.array(out); x = W / 2 + c[:, 0] / c[:, 2] * F; y = H / 2 - c[:, 1] / c[:, 2] * F
        x0, x1, y0, y1 = max(0, int(x.min())), min(W, int(x.max()) + 2), max(0, int(y.min())), min(H, int(y.max()) + 2)
        if x0 >= x1 or y0 >= y1: return
        m = np.zeros((y1 - y0, x1 - x0), np.uint8); cv2.fillPoly(m, [np.round((np.stack([x - x0, y - y0], -1)) * 16).astype(np.int32)], 1, shift=4)
        # 1/z é um plano na tela
        n = np.cross(c[1] - c[0], c[2] - c[0]); 
        if len(c) > 3 and np.linalg.norm(n) < 1e-6: n = np.cross(c[2] - c[0], c[3] - c[0])
        dd = n @ c[0]
        if abs(dd) < 1e-9: return
        gx = (np.arange(x0, x1) - W / 2) / F; gy = (H / 2 - np.arange(y0, y1)) / F
        iz = (n[0] * gx[None] + n[1] * gy[:, None] + n[2]) / dd
        Z = zb[y0:y1, x0:x1]; ok = (m > 0) & (iz > Z)
        if not ok.any(): return
        z = 1 / np.maximum(iz, 1e-5); fog = 1 - np.exp(-np.maximum(0, z - 20) * (0.0034 if not indoor else 0.0012)); fog = (fog * (0.35 if neon else 1))[..., None]
        px = col * (1 - fog) + np.array(LUZ[2] if not indoor else (70, 50, 60)) * LUZ[3] * fog
        I = img[y0:y1, x0:x1]; I[ok] = (I * a + px * (1 - a))[ok]
        if neon: glow[y0:y1, x0:x1][ok] += (px * (1 - a))[ok] * 0.55
        elif a < 0.02: glow[y0:y1, x0:x1][ok] = 0
        if a < 0.02: Z[ok] = iz[ok]
    if S.get('back'):
        b = S['back']; g = np.zeros((330, 1300, 3), np.float32)
        for q in S['bands']: g[int(q['y'] * 330):int((q['y'] + q['h']) * 330) + 1] = q['k']
        for q in S['puffs']:
            x0, y0 = int(max(0, q['x']) * 1300), int(q['y'] * 330); s = g[y0:y0 + int(q['h'] * 330), x0:int((q['x'] + q['w']) * 1300)]; s[:] = s * q['t'] + np.array(q['k']) * (1 - q['t'])
        g = cv2.resize(g, (W * 2, 660), interpolation=cv2.INTER_NEAREST)
        P = proj(np.array([[-b['w'] / 2, b['y'] + b['h'] / 2, b['z']], [b['w'] / 2, b['y'] + b['h'] / 2, b['z']], [b['w'] / 2, b['y'] - b['h'] / 2, b['z']], [-b['w'] / 2, b['y'] - b['h'] / 2, b['z']]]))
        xy = np.float32(np.stack([W / 2 + P[:, 0] / P[:, 2] * F, H / 2 - P[:, 1] / P[:, 2] * F], -1))
        M = cv2.getPerspectiveTransform(np.float32([[0, 0], [W * 2, 0], [W * 2, 660], [0, 660]]), xy); img[:] = cv2.warpPerspective(g, M, (W, H), flags=cv2.INTER_NEAREST)
    sun = np.array([-0.45, 0.8, 0.4]); sun /= np.linalg.norm(sun)
    Q = [([1, 0, 0], [[1, -1, -1], [1, 1, -1], [1, 1, 1], [1, -1, 1]]), ([-1, 0, 0], [[-1, -1, -1], [-1, 1, -1], [-1, 1, 1], [-1, -1, 1]]), ([0, 1, 0], [[-1, 1, -1], [1, 1, -1], [1, 1, 1], [-1, 1, 1]]), ([0, 0, 1], [[-1, -1, 1], [1, -1, 1], [1, 1, 1], [-1, 1, 1]]), ([0, 0, -1], [[-1, -1, -1], [1, -1, -1], [1, 1, -1], [-1, 1, -1]]), ([0, -1, 0], [[-1, -1, -1], [1, -1, -1], [1, -1, 1], [-1, -1, 1]])]
    for p in sorted(S['parts'], key=lambda p: p['t'] > 0.02):
        if p['t'] >= 0.995: continue
        c = p['c']; o = np.array(c[:3]); R = np.array(c[3:]).reshape(3, 3); h = np.array(p['s']) / 2; col = np.array(p['k'], np.float32)
        for n, V in Q:
            nw = R @ np.array(n); V = o + (np.array(V) * h) @ R.T
            if nw @ (eye - V[0]) <= 0: continue
            k = 1.0 if p['n'] else (0.62 + 0.42 * max(0, nw @ sun)) * (LUZ[3] if not indoor else 0.9)
            poly(V, col * k * (np.array(LUZ[4]) / 255 if not p['n'] else 1), p['t'], p['n'])
    img += cv2.GaussianBlur(glow, (0, 0), W / 90)
    for s in S['sprites'] + [None]:
        if s is None: break
        a = proj(np.array(s['at'], float)[None])[0]; q = s['q']; n = len(q['grid']); px = s['size'] / q['n'] * F / a[2]; cx = W / 2 + a[0] / a[2] * F; foot = H / 2 - (a[1] - s['size'] / 2) / a[2] * F
        cv2.ellipse(img, (int(cx), int(foot)), (int(q['n'] * px * .32), int(q['n'] * px * .07)), 0, 0, 360, (18, 12, 26), -1)
        g = np.zeros((n, n, 4), np.uint8)
        for y, l in enumerate(q['grid']):
            for x, ch in enumerate(l):
                k = q['pal'].get(ch)
                if k: g[y, x] = (*k, 255)
        if s.get('flip'): g = g[:, ::-1]
        w = max(1, int(n * px)); g = cv2.resize(g, (w, w), interpolation=cv2.INTER_NEAREST); x0, y0 = int(cx - w / 2), int(foot - w)
        X0, Y0, X1, Y1 = max(0, x0), max(0, y0), min(W, x0 + w), min(H, y0 + w); sub = g[Y0 - y0:Y1 - y0, X0 - x0:X1 - x0]; m = sub[..., 3] > 0; img[Y0:Y1, X0:X1][m] = sub[..., :3][m]
    for fl in S['flames']:
        a = proj(np.array(fl['at'], float)[None])[0]
        if a[2] < 1: continue
        k = F / a[2]; w, h = 4.2 * k, 5 * k; cx = W / 2 + a[0] / a[2] * F; by = H / 2 - (a[1] - 2.5) / a[2] * F
        for g in sorted(fl['f'], key=lambda g: g['z']):
            if g['h'] > 0: cv2.rectangle(img, (int(cx - w / 2 + g['x'] * w), int(by - g['h'] * h)), (int(cx - w / 2 + (g['x'] + g['w']) * w), int(by)), g['k'], -1)
    if S.get('tint'): img *= np.array(S['tint']) / 255
    return np.clip(img, 0, 255).astype(np.uint8)[..., ::-1]
L = [draw(s) for s in D]
if len(L) > 1 and '--mexe' in sys.argv:
    a, b = L[0].astype(int), L[1].astype(int); print('tela que muda entre as duas fotos: %.1f%%' % (100 * (np.abs(a - b).max(-1) > 14).mean()))
while len(L) % COLS: L.append(np.zeros_like(L[0]))
o = np.vstack([np.hstack(L[i:i + COLS]) for i in range(0, len(L), COLS)])
cv2.imencode('.jpg', o, [cv2.IMWRITE_JPEG_QUALITY, 88])[1].tofile(sys.argv[2]); print(o.shape)
