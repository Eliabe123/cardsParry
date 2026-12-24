# Desenha os quadros de um ou mais bonecos (saida de bancada/A_boneco). uso: [N=quantos quadros] python boneco.py <saida.png> <a.json> [b.json ...]
import sys, os, json, cv2, numpy as np
linhas = []
for p in sys.argv[2:]:
    d = json.load(open(p, encoding='utf8')); fs = []
    for f in d['frames'][:int(os.environ.get('N', 99))]:
        g = f['grid']; h = len(g); w = len(g[0])
        im = np.full((h + 2, w + 2, 3), (74, 107, 61), np.uint8)
        for y, l in enumerate(g):
            for x, ch in enumerate(l):
                c = d['pal'].get(ch)
                if c: im[y + 1, x + 1] = c[::-1]
        fs.append(im)
    linhas.append(np.hstack(fs))
w = max(l.shape[1] for l in linhas)
im = np.vstack([cv2.copyMakeBorder(l, 0, 0, 0, w - l.shape[1], cv2.BORDER_CONSTANT) for l in linhas])
k = max(1, min(9, 1900 // im.shape[1]))
im = cv2.resize(im, None, fx=k, fy=k, interpolation=cv2.INTER_NEAREST)
cv2.imencode('.png', im)[1].tofile(sys.argv[1]); print(im.shape)
