"""Quadros de um vídeo numa folha só. uso: quadros.py video.mp4 saida.jpg inicio fim passo_s [x y w h] [colunas] [escala]"""
import sys, cv2, numpy as np
v, out, a, b, st = sys.argv[1], sys.argv[2], float(sys.argv[3]), float(sys.argv[4]), float(sys.argv[5])
r = [int(k) for k in sys.argv[6:10]] if len(sys.argv) > 9 else None
cols = int(sys.argv[10]) if len(sys.argv) > 10 else 4
sc = float(sys.argv[11]) if len(sys.argv) > 11 else 0.5
c = cv2.VideoCapture(v)
fps, n = c.get(cv2.CAP_PROP_FPS), int(c.get(cv2.CAP_PROP_FRAME_COUNT))
print("fps", fps, "quadros", n, "dur", n / max(fps, 1), "tam", c.get(3), c.get(4))
want = []
t = a
while t <= b: want.append(int(t * fps)); t += st
ims, i = [], 0
while True:
    ok, f = c.read()
    if not ok: break
    if i in want:
        if r: f = f[r[1]:r[1] + r[3], r[0]:r[0] + r[2]]
        f = cv2.resize(f, None, fx=sc, fy=sc, interpolation=cv2.INTER_AREA)
        cv2.putText(f, "%.2f" % (i / fps), (4, 16), cv2.FONT_HERSHEY_SIMPLEX, .5, (255, 255, 255), 1)
        ims.append(f)
    i += 1
while len(ims) % cols: ims.append(np.zeros_like(ims[0]))
cv2.imwrite(out, np.vstack([np.hstack(ims[k:k + cols]) for k in range(0, len(ims), cols)]), [cv2.IMWRITE_JPEG_QUALITY, 88])
