"""Desenha cada animação como uma tira de quadros, já com a transformação do jogo. uso: tiras.py px saida.png [pose,pose...]"""
import json, math, struct, sys, zlib
px, out = int(sys.argv[1]), sys.argv[2]
strips = json.load(open("poses.json", encoding="utf-8"))
if len(sys.argv) > 3:
    want = sys.argv[3].split(",")
    strips = [s for s in strips if s["name"] in want]
CW, CH, U = 46, 40, 1.0
W, H = 12 * CW * px, len(strips) * CH * px
bg, line = (126, 178, 108), (96, 146, 84)
buf = [bytearray(bytes(bg) * W) for _ in range(H)]
for si, s in enumerate(strips):
    ground = (si * CH + CH - 4) * px
    buf[ground][:] = bytes(line) * W
    for ki, k in enumerate(s["keys"]):
        g = k["grid"]; n = len(g); scale = n / 24
        cx = (ki * CW + CW / 2 + k["x"] * scale) * px
        fy = ground + k["y"] * scale * px
        a = math.radians(k["r"]); ca, sa = math.cos(a), math.sin(a)
        low=0
        for gy0,row in enumerate(g):
            xs=[i for i,ch0 in enumerate(row) if ch0!="."]
            if xs:
                for u0 in (xs[0]-n/2,xs[-1]+1-n/2): low=max(low,sa*u0*k["w"]+ca*(gy0+1-n)*k["h"])
        if k["r"]: fy-=low*px
        for Y in range(max(0, si * CH * px), min(H, (si + 1) * CH * px)):
            for X in range(ki * CW * px, (ki + 1) * CW * px):
                dx, dy = (X + .5 - cx) / px, (Y + .5 - fy) / px
                u, v = ca * dx + sa * dy, -sa * dx + ca * dy   # desfaz o giro em volta do pe
                gx, gy = math.floor(u / k["w"] + n / 2), math.floor(v / k["h"] + n)
                if 0 <= gx < n and 0 <= gy < n:
                    c = k["pal"].get(g[gy][gx])
                    if c: buf[Y][X * 3:X * 3 + 3] = bytes(c[:3])
raw = b"".join(b"\0" + bytes(r) for r in buf)
def ch(t, d): return struct.pack(">I", len(d)) + t + d + struct.pack(">I", zlib.crc32(t + d))
open(out, "wb").write(b"\x89PNG\r\n\x1a\n" + ch(b"IHDR", struct.pack(">IIBBBBB", W, H, 8, 2, 0, 0, 0)) + ch(b"IDAT", zlib.compress(raw)) + ch(b"IEND", b""))
print(W, H)
