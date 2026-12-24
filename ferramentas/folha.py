# Junta varias fotos numa folha so. uso: python folha.py <saida.jpg> <colunas> <largura de cada> <foto1> <foto2> ...
import sys, cv2, numpy as np
sai, col, w = sys.argv[1], int(sys.argv[2]), int(sys.argv[3])
ims = []
for p in sys.argv[4:]:
    im = cv2.imdecode(np.fromfile(p, np.uint8), cv2.IMREAD_COLOR)
    h = int(im.shape[0] * w / im.shape[1])
    im = cv2.resize(im, (w, h), interpolation=cv2.INTER_AREA)
    ims.append(cv2.copyMakeBorder(im, 0, 6, 0, 6, cv2.BORDER_CONSTANT, value=(255, 0, 255)))
hm = max(i.shape[0] for i in ims)
ims = [cv2.copyMakeBorder(i, 0, hm - i.shape[0], 0, 0, cv2.BORDER_CONSTANT) for i in ims]
while len(ims) % col: ims.append(np.zeros_like(ims[0]))
folha = np.vstack([np.hstack(ims[i:i + col]) for i in range(0, len(ims), col)])
cv2.imencode('.jpg', folha, [cv2.IMWRITE_JPEG_QUALITY, 88])[1].tofile(sai)
print(folha.shape)
