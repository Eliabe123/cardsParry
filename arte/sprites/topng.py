import json, struct, sys, zlib
cells = json.load(open("sheet.json", encoding="utf-8"))
cols, px, out = int(sys.argv[1]), int(sys.argv[2]), sys.argv[3]
N = 34
rows = (len(cells) + cols - 1) // cols
W, H = cols * N * px, rows * N * px
bg = (126, 178, 108)
buf = [bytearray(bytes(bg) * W) for _ in range(H)]
for i, c in enumerate(cells):
    g = c["grid"]; n = len(g)
    ox = (i % cols) * N + (N - n) // 2; oy = (i // cols) * N + (N - n) - 1
    for y, row in enumerate(g):
        for x, ch in enumerate(row):
            col = c["pal"].get(ch)
            if not col: continue
            if c.get("sil"): col = (20, 16, 30)
            for yy in range(px):
                o = ((ox + x) * px) * 3
                buf[(oy + y) * px + yy][o:o + 3 * px] = bytes(col[:3]) * px
raw = b"".join(b"\0" + bytes(r) for r in buf)
def ch(t, d): return struct.pack(">I", len(d)) + t + d + struct.pack(">I", zlib.crc32(t + d))
open(out, "wb").write(b"\x89PNG\r\n\x1a\n" + ch(b"IHDR", struct.pack(">IIBBBBB", W, H, 8, 2, 0, 0, 0)) + ch(b"IDAT", zlib.compress(raw)) + ch(b"IEND", b""))
print(W, H)
