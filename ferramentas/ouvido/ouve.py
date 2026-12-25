# Mede e desenha o som gravado do jogo. uso: ouve.py <som.wav> [desenho.jpg] [inicio] [fim]
# Desenho: em cima o volume (dB, linha branca = curto, amarela = pico), embaixo o espectro (graves embaixo, 60 Hz a 16 kHz).
import sys, wave, numpy as np, cv2, os
def le(f, a=0, b=None):
    w=wave.open(f); r=w.getframerate(); n=w.getnframes(); a=int(a*r); b=n if b is None else min(n,int(b*r)); w.setpos(a)
    x=np.frombuffer(w.readframes(b-a),dtype=np.int16).reshape(-1,w.getnchannels()).astype(np.float32)/32768
    return x,r
def db(v): return 20*np.log10(np.maximum(v,1e-6))
# filtro K da medida de volume (ITU 1770), em frequência
def lufs(x,r):
    X=np.fft.rfft(x,axis=0); f=np.fft.rfftfreq(len(x),1/r); s=1j*f
    hp=(s**2)/(s**2+s*38.1/0.5+38.1**2); g=10**(4/20); fc=1681.0
    sh=(g*(s**2)+s*fc*np.sqrt(g)/0.7072+fc**2)/((s**2)+s*fc/0.7072+fc**2)
    y=np.fft.irfft(X*(hp*sh)[:,None],n=len(x),axis=0); return y
if __name__=="__main__":
    f=sys.argv[1]; a=float(sys.argv[3]) if len(sys.argv)>3 else 0; b=float(sys.argv[4]) if len(sys.argv)>4 else None
    x,r=le(f,a,b); T=len(x)/r
    k=lufs(x,r); bl=int(.4*r); st=int(.1*r)
    m=np.array([(k[i:i+bl]**2).mean(0).sum() for i in range(0,max(1,len(k)-bl),st)]); L=-0.691+10*np.log10(np.maximum(m,1e-10))
    ab=L[L>-70]; gate=-0.691+10*np.log10(np.mean(10**((ab+0.691)/10)))-10 if len(ab) else -99; ok=ab[ab>gate]
    I=-0.691+10*np.log10(np.mean(10**((ok+0.691)/10))) if len(ok) else -99
    pico=np.abs(x).max(); est=np.count_nonzero(np.abs(x)>=0.999)
    q=np.percentile(ok,[10,50,95]) if len(ok) else [0,0,0]
    print('%.1f s  volume %.1f LUFS (10%% %.0f, meio %.0f, 95%% %.0f)  pico %.1f dBFS  amostras no teto %d  silencio %.0f%%'%(T,I,q[0],q[1],q[2],db(pico),est,100*np.mean(L<-60)))
    mono=x.mean(1); n=2048; hop=max(1,int(len(mono)/1700)); w=np.hanning(n)
    fr=np.arange(0,max(1,len(mono)-n),hop); S=np.zeros((len(fr),n//2+1),np.float32)
    for i in range(0,len(fr),256):
        seg=np.stack([mono[j:j+n]*w for j in fr[i:i+256]]); S[i:i+256]=np.abs(np.fft.rfft(seg,axis=1))
    P=S**2; fq=np.fft.rfftfreq(n,1/r); tot=P.sum()+1e-12
    faixas=[(20,120,'grave'),(120,400,'corpo'),(400,2000,'meio'),(2000,5000,'presenca'),(5000,16000,'brilho')]
    print('  energia: '+'  '.join('%s %.0f%%'%(c,100*P[:,(fq>=l)&(fq<h)].sum()/tot) for l,h,c in faixas))
    if len(sys.argv)>2 and sys.argv[2]!='-':
        H=360; ys=np.geomspace(60,16000,H)[::-1]; ix=np.clip((ys/(r/n)).astype(int),0,n//2); D=db(S[:,ix].T/ (n/4)); D=np.clip((D+90)/80,0,1)
        img=cv2.applyColorMap((D*255).astype(np.uint8),cv2.COLORMAP_INFERNO)
        W=img.shape[1]; top=np.full((140,W,3),24,np.uint8)
        for d in (-10,-20,-30,-40): cv2.line(top,(0,int(-d*2.8)),(W,int(-d*2.8)),(70,70,70),1); cv2.putText(top,str(d),(2,int(-d*2.8)-2),0,.35,(130,130,130),1)
        px=lambda v:int(np.clip(-v*2.8,0,139))
        c=np.interp(np.linspace(0,T,W),np.arange(len(L))*.1+.2,L); pk=[db(np.abs(mono[int(i*len(mono)/W):int((i+1)*len(mono)/W)+1]).max()) for i in range(W)]
        for i in range(1,W):
            cv2.line(top,(i-1,px(pk[i-1])),(i,px(pk[i])),(60,200,240),1); cv2.line(top,(i-1,px(c[i-1])),(i,px(c[i])),(255,255,255),2)
        out=np.vstack([top,img])
        passo=1 if T<=30 else 5 if T<=120 else 10 if T<=300 else 60
        for s in range(0,int(T)+1,passo): X0=int(s/T*W); cv2.line(out,(X0,136),(X0,144),(255,255,255),1); cv2.putText(out,str(int(a)+s),(X0+2,152),0,.38,(255,255,255),1)
        for hz in (100,250,500,1000,2000,4000,8000): y=140+int(np.argmin(np.abs(ys-hz))); cv2.putText(out,str(hz),(W-40,y),0,.35,(255,255,255),1)
        cv2.imwrite(sys.argv[2],out)
