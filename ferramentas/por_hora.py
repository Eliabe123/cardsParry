# Números das fotos de fotos_studio.ps1 mais perto de cada hora. Uso: por_hora.py <pasta> HHMMSS HHMMSS ...
import sys, glob, os
def s(h): return int(h[:2]) * 3600 + int(h[2:4]) * 60 + int(h[4:6])
f = [(s(os.path.basename(p)[6:12]), int(os.path.basename(p)[:5])) for p in glob.glob(os.path.join(sys.argv[1], '*.jpg'))]
print(','.join(str(min(f, key=lambda x: abs(x[0] - s(h)))[1]) for h in sys.argv[2:]))
