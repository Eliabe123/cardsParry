# amostra_fotos.py <pasta> <saida.jpg> <colunas> <largura> <quantas> <semente> [de] [ate]  -> fotos sorteadas, sem repetir trecho
import sys,glob,os,cv2,numpy as np,random
p,sai,col,larg,q,sem=sys.argv[1:7]; col,larg,q=int(col),int(larg),int(q); random.seed(int(sem)); F=sorted(glob.glob(p+'/*.jpg'))
de,ate=(sys.argv[7:9]+['000000','999999'])[:2] if len(sys.argv)>7 else ('000000','999999'); F=[f for f in F if de<=os.path.basename(f)[6:12]<=ate]
n=len(F)//q; im=[]
for i in range(q):
    f=F[i*n+random.randrange(n)]; a=cv2.imread(f); h,w=a.shape[:2]; a=a[int(h*.19):int(h*.934),:int(w*.906)]; a=cv2.resize(a,(larg,int(a.shape[0]*larg/a.shape[1])),interpolation=cv2.INTER_AREA); cv2.putText(a,os.path.basename(f)[6:12],(4,a.shape[0]-5),0,.4,(255,255,255),1); im.append(a)
while len(im)%col: im.append(np.zeros_like(im[0]))
f=np.vstack([np.hstack(im[i:i+col]) for i in range(0,len(im),col)]); cv2.imwrite(sai,f,[1,86]); print(f.shape,len(F))
