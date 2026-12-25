# folha_muda.py <pasta> <saida.jpg> <colunas> <largura> <de HHMMSS> <ate HHMMSS> [quanto muda] [max]  -> folha com uma foto por mudanca de tela
import sys,glob,os,cv2,numpy as np
p,sai,col,larg,de,ate=sys.argv[1:7]; col,larg=int(col),int(larg); lim=float(sys.argv[7]) if len(sys.argv)>7 else 3.5; mx=int(sys.argv[8]) if len(sys.argv)>8 else 30
ult=None; im=[]; F=[f for f in sorted(glob.glob(p+'/*.jpg')) if de<=os.path.basename(f)[6:12]<=ate]
for i,f in enumerate(F):
    a=cv2.imread(f); h,w=a.shape[:2]; a=a[int(h*.19):int(h*.934),:int(w*.906)]; q=cv2.resize(a,(80,36)).astype(int)
    if ult is not None and np.abs(q-ult).mean()<lim: continue
    # espera a tela assentar: usa a foto seguinte, se ela for quase igual a esta
    if i+1<len(F):
        b=cv2.imread(F[i+1]); b=b[int(h*.19):int(h*.934),:int(w*.906)]; q2=cv2.resize(b,(80,36)).astype(int)
        if np.abs(q2-q).mean()<lim*2: a,q,f=b,q2,F[i+1]
    ult=q; a=cv2.resize(a,(larg,int(a.shape[0]*larg/a.shape[1])),interpolation=cv2.INTER_AREA); cv2.putText(a,os.path.basename(f)[6:12],(6,a.shape[0]-8),0,.5,(255,255,255),1); im.append(a)
im=im[:mx]
while len(im)%col: im.append(np.zeros_like(im[0]))
f=np.vstack([np.hstack(im[i:i+col]) for i in range(0,len(im),col)]); cv2.imwrite(sai,f,[1,88]); print(f.shape,len(F))
