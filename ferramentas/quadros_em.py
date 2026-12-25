# quadros_em.py <mp4> <saida.jpg> <colunas> <largura> t1,t2,...
import sys,cv2,numpy as np
v,sai,col,larg,ts=sys.argv[1:6]; col=int(col); larg=int(larg); c=cv2.VideoCapture(v); im=[]
for t in map(float,ts.split(',')):
    c.set(cv2.CAP_PROP_POS_MSEC,t*1000); ok,q=c.read()
    if not ok: continue
    q=cv2.resize(q,(larg,int(q.shape[0]*larg/q.shape[1])),interpolation=cv2.INTER_AREA); cv2.putText(q,'%.2f'%t,(6,q.shape[0]-8),0,.5,(255,255,255),2); im.append(q)
while len(im)%col: im.append(np.zeros_like(im[0]))
f=np.vstack([np.hstack(im[i:i+col]) for i in range(0,len(im),col)]); cv2.imwrite(sai,f,[1,86]); print(f.shape)
