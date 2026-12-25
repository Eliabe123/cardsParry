# Junta as fotos de fotos_studio.ps1 numa folha só com a parte do jogo.
# Uso: folha_studio.py <pasta> <saida.jpg> <colunas> <largura> <primeira> <ultima> <passo> [x0 y0 x1 y1 em fração da foto]
#      <primeira> pode ser uma lista "12,40,77" (aí <ultima> e <passo> são 0)
import sys, glob, os, cv2, numpy as np
pasta, saida, col, larg = sys.argv[1], sys.argv[2], int(sys.argv[3]), int(sys.argv[4])
corte = tuple(map(float, sys.argv[8:12])) if len(sys.argv) >= 12 else (0.0, 0.189, 0.906, 0.934)
fotos = {int(os.path.basename(f)[:5]): f for f in glob.glob(os.path.join(pasta, '*.jpg'))}
lista = [int(x) for x in sys.argv[5].split(',')]
if len(lista) == 1 and int(sys.argv[6]) > 0: lista = range(lista[0], int(sys.argv[6]) + 1, int(sys.argv[7]))
cel = []
for n in lista:
    if n not in fotos: continue
    im = cv2.imdecode(np.fromfile(fotos[n], np.uint8), cv2.IMREAD_COLOR)
    if im is None: continue
    h, w = im.shape[:2]
    im = im[int(corte[1] * h):int(corte[3] * h), int(corte[0] * w):int(corte[2] * w)]
    alt = int(im.shape[0] * larg / im.shape[1]); im = cv2.resize(im, (larg, alt), interpolation=cv2.INTER_AREA)
    t = f'{n} {os.path.basename(fotos[n])[6:12]}'
    cv2.putText(im, t, (4, alt - 5), cv2.FONT_HERSHEY_SIMPLEX, 0.38, (0, 0, 0), 3, cv2.LINE_AA)
    cv2.putText(im, t, (4, alt - 5), cv2.FONT_HERSHEY_SIMPLEX, 0.38, (255, 255, 255), 1, cv2.LINE_AA)
    cel.append(im)
if not cel: sys.exit('sem fotos')
while len(cel) % col: cel.append(np.zeros_like(cel[0]))
f = np.vstack([np.hstack(cel[i:i + col]) for i in range(0, len(cel), col)])
cv2.imencode('.jpg', f, [cv2.IMWRITE_JPEG_QUALITY, 86])[1].tofile(saida); print(f.shape, len(cel))
