# Mostra em que instantes de um vídeo a tela muda, para medir transições. uso: python mudancas.py <video> [limite]
import sys, cv2, numpy as np
c = cv2.VideoCapture(sys.argv[1]); fps = c.get(5); lim = float(sys.argv[2]) if len(sys.argv) > 2 else 2.0
prev, out, i = None, [], 0
while True:
    ok, f = c.read()
    if not ok: break
    g = cv2.cvtColor(cv2.resize(f, (434, 190)), cv2.COLOR_BGR2GRAY).astype(int)
    if prev is not None:
        v = float(np.abs(g - prev).mean())
        if v > lim: out.append((round(i / fps, 2), round(v, 1)))
    prev = g; i += 1
# junta instantes vizinhos numa transição só
grupos = []
for t, v in out:
    if grupos and t - grupos[-1][1] < 0.12: grupos[-1][1] = t; grupos[-1][2] = max(grupos[-1][2], v); grupos[-1][3] += 1
    else: grupos.append([t, t, v, 1])
for a, b, v, n in grupos: print(f"{a:.2f}s a {b:.2f}s  dura {b - a + 1 / fps:.2f}s  {n} quadros  maior salto {v}")
