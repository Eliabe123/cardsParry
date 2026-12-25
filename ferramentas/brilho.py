# Acha os clarões de um vídeo: subidas do brilho médio da tela. uso: brilho.py video [limite]
import sys, cv2, numpy as np
c=cv2.VideoCapture(sys.argv[1]); fps=c.get(5); lim=float(sys.argv[2]) if len(sys.argv)>2 else 6
m=[]
while True:
    ok,f=c.read()
    if not ok: break
    g=cv2.cvtColor(cv2.resize(f,(173,75),interpolation=cv2.INTER_AREA),cv2.COLOR_BGR2GRAY)
    m.append((g.mean(), (g>225).mean()*100))
m=np.array(m); base=np.array([np.median(m[max(0,i-15):i+1,0]) for i in range(len(m))])
picos=[]; i=0
while i<len(m):
    if m[i,0]-base[i]>lim:
        j=i
        while j<len(m) and m[j,0]-base[j]>lim*0.5: j+=1
        k=i+int(np.argmax(m[i:j+1,0])); picos.append((k/fps,m[k,0]-base[k],m[k,1],(j-i)/fps)); i=j
    i+=1
print('duração %.1f s, brilho médio %.0f, clarões %d'%(len(m)/fps,m[:,0].mean(),len(picos)))
for p in picos: print('  %.2f s  subiu %.0f  branco na tela %.1f%%  dura %.2f s'%p)
t=[p[0] for p in picos]
print('no máximo', max([sum(1 for y in t if x<=y<x+1) for x in t] or [0]), 'por segundo')
