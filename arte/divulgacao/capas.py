# Ícone (3 versões, 512x512) e capas (3 versões, 1920x1080) do jogo, feitos só com a arte do próprio jogo.
# uso: na bancada, lune run capas <esta pasta>/bonecos.json ; nesta pasta, python capas.py
import json, math, random
import numpy as np, cv2
S = json.load(open("bonecos.json", encoding="utf-8"))
INK = (30, 18, 44)
BAYER = np.array([[0,8,2,10],[12,4,14,6],[3,11,1,9],[15,7,13,5]]) / 16.0
def canvas(w, h): return np.zeros((h, w, 3), np.uint8)
def put(c, x, y, col):
    if 0 <= x < c.shape[1] and 0 <= y < c.shape[0]: c[y, x] = col
def steps(c, fn, ramp):
    # degradê em degraus com pontilhado, como o céu de jogo antigo
    h, w = c.shape[:2]
    for y in range(h):
        for x in range(w):
            v = min(max(fn(x, y), 0), 0.9999) * (len(ramp) - 1)
            i = int(v); c[y, x] = ramp[min(i + (1 if v - i > BAYER[y % 4, x % 4] else 0), len(ramp) - 1)]
def sprite(name):
    s = S.get(name) or S[name + "_stand"]; g = s["grid"]; h, w = len(g), max(len(r) for r in g)
    a = np.zeros((h, w, 4), np.uint8)
    for y, r in enumerate(g):
        for x, ch in enumerate(r):
            p = s["pal"].get(ch)
            if p: a[y, x] = (*[int(v) for v in p[:3]], 255)
    ys, xs = np.where(a[..., 3] > 0); return a[ys.min():ys.max()+1, xs.min():xs.max()+1]
def blit(c, a, x, y, k=1, flip=False, tint=None, amt=0.0, rim=None):
    # (x, y) = centro dos pés
    if flip: a = a[:, ::-1]
    a = np.repeat(np.repeat(a, k, 0), k, 1); h, w = a.shape[:2]; x0, y0 = x - w // 2, y - h
    if rim:
        for yy in range(h):
            for xx in range(w):
                if a[yy, xx, 3]:
                    for dx, dy in ((1,0),(-1,0),(0,1),(0,-1)):
                        nx, ny = xx + dx, yy + dy
                        if not (0 <= nx < w and 0 <= ny < h) or not a[ny, nx, 3]: put(c, x0 + nx, y0 + ny, rim)
    for yy in range(h):
        for xx in range(w):
            if a[yy, xx, 3]:
                col = a[yy, xx, :3].astype(float)
                if tint: col = col * (1 - amt) + np.array(tint) * amt
                put(c, x0 + xx, y0 + yy, col.astype(np.uint8))
def shadow(c, x, y, rx, ry, col):
    for yy in range(-ry, ry + 1):
        for xx in range(-rx, rx + 1):
            if (xx / rx) ** 2 + (yy / max(ry, 1)) ** 2 <= 1: put(c, x + xx, y + yy, col)
def star(c, x, y, r, core=(255,255,255), mid=(255,232,130), out=(255,150,60)):
    # faísca de quatro pontas do Parry
    for yy in range(-r, r + 1):
        for xx in range(-r, r + 1):
            ax, ay = abs(xx), abs(yy); d = (math.sqrt(ax) + math.sqrt(ay)) / math.sqrt(r)
            if d <= 0.72: put(c, x + xx, y + yy, core)
            elif d <= 0.88: put(c, x + xx, y + yy, mid)
            elif d <= 1.0: put(c, x + xx, y + yy, out)
def rays(c, cx, cy, a, b, n=14, turn=0.1, fade=None):
    h, w = c.shape[:2]
    for y in range(h):
        for x in range(w):
            t = (math.atan2(y - cy, x - cx) / (2 * math.pi) * n + turn) % 1
            if t < 0.5:
                if fade and math.hypot(x - cx, y - cy) > fade * (0.75 + BAYER[y % 4, x % 4] * 0.5): continue
                c[y, x] = a if b is None or math.hypot(x - cx, y - cy) > min(w, h) * 0.42 else b
def embers(c, n, cols, rng, area=None):
    h, w = c.shape[:2]; x0, y0, x1, y1 = area or (0, 0, w, h)
    for _ in range(n): put(c, rng.randrange(x0, x1), rng.randrange(y0, y1), rng.choice(cols))
def card(c, x, y, w, h, skew=0, face=(108, 74, 168), edge=(255, 214, 110), heart=(255, 170, 70)):
    for yy in range(h):
        off = int(round((yy - h / 2) * skew))
        for xx in range(w):
            e = xx in (0, w - 1) or yy in (0, h - 1); e2 = xx in (1, w - 2) or yy in (1, h - 2)
            d = abs(xx - (w - 1) / 2) / (w / 2) + abs(yy - (h - 1) / 2) / (h / 2)
            put(c, x + xx - off, y + yy, INK if e else edge if e2 else heart if d < 0.42 else (140, 100, 205) if d < 0.62 else face)
F = { "P":["111110","110011","110011","111110","110000","110000","110000"], "A":["011110","110011","110011","111111","110011","110011","110011"],
      "R":["111110","110011","110011","111110","111100","110110","110011"], "Y":["110011","110011","110011","011110","001100","001100","001100"],
      "c":["00000","00000","01111","11000","11000","11000","01111"], "a":["00000","00000","01111","00011","01111","11011","01111"],
      "r":["00000","00000","11011","11100","11000","11000","11000"], "d":["00011","00011","01111","11011","11011","11011","01111"], "s":["00000","00000","01111","11000","01110","00011","11110"] }
def word(c, text, x, y, k, top, bot):
    pts = []
    for ch in text:
        g = F[ch]
        for yy, r in enumerate(g):
            for xx, v in enumerate(r):
                if v == "1":
                    for a in range(k):
                        for b in range(k): pts.append((x + xx * k + a, y + yy * k + b, yy * k + b))
        x += (len(g[0]) + 1) * k
    for r in ((-1,-1),(0,-1),(1,-1),(-1,0),(1,0),(-1,1),(0,1),(1,1),(0,2),(1,2),(-1,2)):
        for px, py, _ in pts: put(c, px + r[0], py + r[1], INK)
    for px, py, t in pts: put(c, px, py, top if t < 7 * k * 0.5 else bot)
    return x
def logo(c, x, y, k=2):
    word(c, "cards", x + 2, y, 1, (255, 255, 255), (214, 206, 255))
    return word(c, "PARRY", x, y + 9, k, (255, 244, 178), (255, 178, 70))
def save(c, name, k, crop=None):
    big = cv2.resize(c[..., ::-1], None, fx=k, fy=k, interpolation=cv2.INTER_NEAREST)
    if crop: o = (big.shape[0] - crop) // 2; big = big[o:o+crop, o:o+crop]
    cv2.imwrite(name, big); print(name, big.shape)
FIRE = [(44, 18, 52), (96, 28, 62), (170, 48, 56), (232, 98, 48), (255, 176, 74)]
NIGHT = [(20, 16, 48), (34, 30, 84), (58, 52, 130), (104, 86, 176), (170, 130, 200)]
WIND = [(14, 34, 58), (22, 66, 92), (40, 118, 130), (110, 190, 170), (210, 240, 200)]

def icon_a():  # Brasinha atrás da carta, faísca do Parry
    c = canvas(30, 30); steps(c, lambda x, y: 1 - math.hypot(x - 15, y - 14) / 21, FIRE); rays(c, 15, 14, (255, 140, 60), (255, 206, 110), 12)
    blit(c, sprite("brasinha_angry"), 14, 33, 1, rim=(255, 244, 200)); star(c, 24, 7, 7); save(c, "icone_a.png", 18, 512)
def icon_b():  # Treinador defendendo o golpe do Forjão
    c = canvas(40, 40); steps(c, lambda x, y: 1 - math.hypot(x - 24, y - 16) / 34, NIGHT)
    a = sprite("forjao_angry"); blit(c, a, 31, 36, 1, tint=(40, 20, 60), amt=0.45, rim=(255, 120, 70)); blit(c, sprite("t1_guard_angry"), 14, 39, 1, rim=(255, 255, 255)); star(c, 25, 15, 9); save(c, "icone_b.png", 13, 512)
def icon_c():  # Brasinha saltando de dentro da carta
    c = canvas(40, 40); steps(c, lambda x, y: 1 - math.hypot(x - 20, y - 18) / 27, NIGHT); rays(c, 20, 18, (84, 72, 160), (130, 108, 200), 12, 0.3)
    card(c, 6, 4, 28, 34, 0.12); blit(c, sprite("brasinha_happy"), 20, 35, 1, rim=(255, 255, 255)); star(c, 33, 8, 6); save(c, "icone_c.png", 13, 512)

def floor(c, y0, a, b, line):
    h, w = c.shape[:2]
    for y in range(y0, h):
        z = 26 / (y - y0 + 1.5)
        for x in range(w):
            u = (x - w / 2) * z / 26; c[y, x] = a if (int(math.floor(u * 1.2)) + int(math.floor(z * 2.2))) % 2 else b
    for x in range(w): c[y0, x] = line
def hills(c, y0, col, rng, hmin, hmax, step=7):
    x = 0
    while x < c.shape[1]:
        w = rng.randrange(step, step * 2); h = rng.randrange(hmin, hmax)
        for xx in range(x, min(x + w, c.shape[1])):
            for y in range(y0 - h, y0): put(c, xx, y, col)
        x += w
def capa_1():  # o Parry contra o Forjão: o Treinador na frente, o Chefe enorme atrás da faísca
    rng = random.Random(4); c = canvas(160, 90); steps(c, lambda x, y: 1 - math.hypot((x - 92) * 0.8, y - 42) / 74, FIRE)
    hills(c, 62, (70, 26, 60), rng, 8, 26); hills(c, 62, (46, 18, 50), rng, 3, 14)
    rays(c, 88, 46, (255, 150, 66), (255, 206, 110), 18, 0.2, fade=64)
    floor(c, 62, (92, 44, 62), (78, 36, 58), (255, 176, 74))
    shadow(c, 126, 84, 38, 5, (44, 20, 44)); blit(c, sprite("forjao_angry"), 127, 86, 3, rim=(255, 206, 110))
    shadow(c, 53, 87, 22, 4, (44, 20, 44)); shadow(c, 18, 88, 13, 3, (44, 20, 44))
    blit(c, sprite("t1_guard_angry"), 54, 89, 2, rim=(255, 250, 230)); blit(c, sprite("brasinha_angry"), 17, 89, 1, rim=(255, 250, 230))
    star(c, 84, 56, 26); embers(c, 110, [(255, 226, 120), (255, 150, 60), (255, 255, 255)], rng, (0, 0, 160, 66))
    logo(c, 5, 4, 2); save(c, "capa_1_parry.png", 12)
def capa_2():  # quatro amigos contra o Ventania
    rng = random.Random(9); c = canvas(160, 90); steps(c, lambda x, y: 1 - math.hypot((x - 116) * 0.8, y - 34) / 80, WIND)
    hills(c, 56, (24, 74, 92), rng, 6, 22); hills(c, 56, (16, 50, 74), rng, 2, 12)
    for i in range(18):  # rajadas
        y = rng.randrange(6, 54); x = rng.randrange(0, 130); n = rng.randrange(8, 26)
        for k in range(n): put(c, x + k, y + (1 if k > n * 0.7 else 0), (226, 250, 236))
    floor(c, 56, (52, 110, 96), (44, 98, 92), (210, 240, 200))
    shadow(c, 120, 74, 34, 5, (20, 52, 62)); blit(c, sprite("ventania_angry"), 121, 76, 2, rim=(236, 255, 240))
    for n, x, y in (("t3", 60, 72), ("t4", 16, 72), ("t2", 38, 82), ("t1_guard_angry", 82, 86)):
        shadow(c, x, y - 1, 11, 2, (24, 62, 66)); blit(c, sprite(n), x, y, 1, rim=(250, 255, 250))
    star(c, 98, 62, 9); logo(c, 5, 4, 2); save(c, "capa_2_amigos.png", 12)
def capa_3():  # a fogueira com as criaturas em volta
    rng = random.Random(2); c = canvas(160, 90); steps(c, lambda x, y: 1 - math.hypot((x - 80) * 0.62, (y - 62)) / 62, [(16, 14, 44), (30, 26, 76), (74, 44, 98), (170, 84, 84), (255, 176, 90)])
    embers(c, 46, [(255, 255, 255), (190, 190, 240)], rng, (0, 0, 160, 34)); hills(c, 50, (24, 20, 58), rng, 4, 18)
    for y in range(50, 90):
        for x in range(160):
            d = math.hypot((x - 80) * 0.6, (y - 70) * 1.3) / 46; r = [(196, 116, 74), (132, 78, 76), (76, 54, 78), (44, 36, 66)]
            v = min(d * 3, 2.999); i = int(v); c[y, x] = r[i + (1 if v - i > BAYER[y % 4, x % 4] else 0)]
    back = ["fagulha", "maresia", "pilha", "raiz", "chispa", "rajada"]; front = ["gotinha", "pedraio", "lume", "pluma", "cascalho"]
    for i, n in enumerate(back): blit(c, sprite(n + "_happy"), 14 + i * 26 + (0 if i < 3 else 4), 62, 1, flip=i > 2, tint=(40, 30, 80), amt=0.18)
    for i in range(5): blit(c, sprite(front[i] + "_happy"), (14, 40, 123, 147, 0)[i] if i < 4 else 0, 88, 1, flip=i > 1, rim=(255, 206, 130)) if i < 4 else None
    for k, (rad, col) in enumerate(((9, (232, 98, 48)), (7, (255, 160, 66)), (4, (255, 232, 130)), (2, (255, 255, 255)))):
        for y in range(-rad * 2, 3):
            half = rad * (1 - (abs(y + rad * 0.4) / (rad * 1.7)) ** 1.5) if abs(y + rad * 0.4) < rad * 1.7 else 0
            for x in range(-int(half), int(half) + 1): put(c, 80 + x, 80 + y, col)
    for x in range(-10, 11): put(c, 80 + x, 83, (86, 50, 44)); put(c, 80 + x, 84, (60, 34, 40))
    blit(c, sprite("t1_cheer_happy"), 63, 88, 1, rim=(255, 226, 160)); blit(c, sprite("brasinha_happy"), 99, 88, 1, flip=True, rim=(255, 226, 160))
    logo(c, 47, 3, 2); save(c, "capa_3_fogueira.png", 12)
for f in (icon_a, icon_b, icon_c, capa_1, capa_2, capa_3): f()
fig = np.zeros((1080 // 3 + 256, 1920, 3), np.uint8)
for i, n in enumerate(("capa_1_parry", "capa_2_amigos", "capa_3_fogueira")): fig[:360, i * 640:(i + 1) * 640] = cv2.resize(cv2.imread(n + ".png"), (640, 360), interpolation=cv2.INTER_AREA)
for i, n in enumerate("abc"):
    im = cv2.imread(f"icone_{n}.png"); fig[360:616, i * 270:i * 270 + 256] = cv2.resize(im, (256, 256), interpolation=cv2.INTER_AREA); fig[360:424, 900 + i * 80:964 + i * 80] = cv2.resize(im, (64, 64), interpolation=cv2.INTER_AREA)
cv2.imwrite("folha.png", fig)
