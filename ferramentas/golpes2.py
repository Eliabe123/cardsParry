# folha automatica em volta de cada "ja!": golpes2.py <pasta do video> <registro> <saida.jpg> <quantos> <largura> [x0 y0 x1 y1]
import sys,re,json,glob,cv2,numpy as np
D,reg,sai,q,larg=sys.argv[1:6]; q=int(q); larg=int(larg); cx=list(map(float,sys.argv[6:10])) or [0,0,1,1]
t0=json.load(open(D+'/manifest.json'))['creation_timestamp_ms']%86400000/1000; v=glob.glob(D+'/*.mp4')[0]; c=cv2.VideoCapture(v); dur=c.get(7)/c.get(5); ev=[]
for l in open(reg,encoding='utf-8',errors='ignore'):
    k=re.search(r'OUVE s (\d+) (\S+) ([\d.]+)',l)
    if k and 0<int(k[1])/1000-t0<dur: ev.append((int(k[1])/1000-t0,k[2],float(k[3])))
go=[t for t,n,p in ev if n=='metal' and p>1.2]; print('ja!',[round(t,2) for t in go]); im=[]
for t in go[:q]:
    dep=[(round(e-t,2),n) for e,n,p in ev if 0<e-t<.8]; print(round(t,2),dep[:6])
    for d in (-.2,.08,.2,.3,.4,.55):
        c.set(0,(t+d)*1000); ok,f=c.read()
        if not ok: f=np.zeros((752,1728,3),np.uint8)
        h,w=f.shape[:2]; f=f[int(h*cx[1]):int(h*cx[3]),int(w*cx[0]):int(w*cx[2])]; f=cv2.resize(f,(larg,int(f.shape[0]*larg/f.shape[1])),interpolation=cv2.INTER_AREA); cv2.putText(f,'%+.2f'%d,(4,14),0,.45,(255,255,255),1); im.append(f)
f=np.vstack([np.hstack(im[i:i+6]) for i in range(0,len(im),6)]); cv2.imwrite(sai,f,[1,86]); print(f.shape)
