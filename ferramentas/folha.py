# folha.py <saida> <colunas> <largura> <foto1> <foto2> ... : fotos escolhidas do Studio, só o jogo (sem as barras), lado a lado
import sys, cv2, numpy as np, os
sai, col, larg = sys.argv[1], int(sys.argv[2]), int(sys.argv[3])
im = []
for f in sys.argv[4:]:
    a = cv2.imdecode(np.fromfile(f, np.uint8), cv2.IMREAD_COLOR); h, w = a.shape[:2]
    a = a[int(h * .19):int(h * .934), :int(w * .906)]
    a = cv2.resize(a, (larg, int(a.shape[0] * larg / a.shape[1])), interpolation=cv2.INTER_AREA)
    cv2.putText(a, os.path.basename(f)[6:12], (4, a.shape[0] - 5), 0, .4, (255, 255, 255), 1); im.append(a)
while len(im) % col: im.append(np.zeros_like(im[0]))
cv2.imencode('.jpg', np.vstack([np.hstack(im[i:i + col]) for i in range(0, len(im), col)]), [1, 88])[1].tofile(sai)
