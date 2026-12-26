# Desenha ícones de Lib/Icons.luau (ou de qualquer arquivo com linhas  nome = { "............", ... }) numa folha, para olhar antes de pôr no jogo.
# uso: .venv-video/Scripts/python.exe ver_icones.py <arquivo.luau> <saida.png> [nomes separados por vírgula, com * no fim] [tamanho do pixel]
import re, sys
import cv2, numpy as np
src, out = sys.argv[1], sys.argv[2]
want = sys.argv[3] if len(sys.argv) > 3 else ""
px = int(sys.argv[4]) if len(sys.argv) > 4 else 12
PAL = dict(k=(26,18,40), w=(250,246,236), l=(206,214,232), g=(168,172,196), G=(112,114,146), y=(255,208,92), o=(246,142,54), r=(232,78,82), R=(168,40,66), b=(66,112,206), c=(122,212,250),
           n=(112,214,128), N=(54,146,98), p=(150,98,226), t=(170,112,72), T=(112,68,52), s=(248,206,168), m=(164,240,214), e=(255,120,60))
text = open(src, encoding="utf-8").read()
icons = []
for m in re.finditer(r'(\w+)\s*=\s*\{\s*((?:"[^"]*"\s*,?\s*){12})\}', text):
    icons.append((m.group(1), re.findall(r'"([^"]*)"', m.group(2))))
names = [w for w in want.split(",") if w]
if names: icons = [i for i in icons if any(i[0] == n or (n.endswith("*") and i[0].startswith(n[:-1])) for n in names)]
cols = 6
cell = 12 * px + 24
H, W = ((len(icons) + cols - 1) // cols) * (cell + 40), cols * cell
im = np.full((H, W, 3), (68, 42, 46), np.uint8)
def rect(x, y, s, c): im[y:y + s, x:x + s] = (c[2], c[1], c[0])
for n, (name, rows) in enumerate(icons):
    ox, oy = (n % cols) * cell + 12, (n // cols) * (cell + 40) + 12
    bad = [i + 1 for i, r in enumerate(rows) if len(r) != 12]
    for y, r in enumerate(rows):
        for x, ch in enumerate(r):
            if ch in PAL:
                rect(ox + x * px, oy + y * px, px, PAL[ch])
                rect(ox + x * 2, oy + 12 * px + 6 + y * 2, 2, PAL[ch]) # do tamanho em que aparece no jogo
    cv2.putText(im, name + (" LINHA " + str(bad) if bad else ""), (ox + 32, oy + 12 * px + 24), cv2.FONT_HERSHEY_SIMPLEX, 0.45, (255, 255, 255), 1, cv2.LINE_AA)
cv2.imwrite(out, im)
print(len(icons), "icones em", out)
