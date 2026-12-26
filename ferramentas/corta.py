# corta.py <foto> <saida> x0 y0 x1 y1 [x0 y0 x1 y1 ...] : recortes ampliados, um embaixo do outro
import sys
import cv2, numpy as np
im = cv2.imdecode(np.fromfile(sys.argv[1], np.uint8), cv2.IMREAD_COLOR)
v = list(map(int, sys.argv[3:]))
cs = []
for i in range(0, len(v), 4):
    x0, y0, x1, y1 = v[i:i + 4]
    c = im[y0:y1, x0:x1]
    k = min(5, max(1, 1000 / c.shape[1]))
    cs.append(cv2.resize(c, None, fx=k, fy=k, interpolation=cv2.INTER_NEAREST))
W = max(c.shape[1] for c in cs)
o = np.vstack([np.pad(c, ((0, 8), (0, W - c.shape[1]), (0, 0))) for c in cs])
cv2.imencode('.jpg', o, [cv2.IMWRITE_JPEG_QUALITY, 90])[1].tofile(sys.argv[2])
