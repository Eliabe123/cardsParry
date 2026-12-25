# musica.py <gravacao.wav> <registro do Studio>
# A musica muda mesmo com a luta? Corta a gravacao do jogo em mapa, luta comum e cada fase de Chefe (o rugido marca a fase) e mede cada pedaco:
# volume, peso do grave, brilho (centro do espectro), ataques por segundo (quantas notas ou batidas novas) e as notas mais presentes.
import sys,re,numpy as np,datetime as dt
sys.path.insert(0,'C:/cardsParry/ferramentas/ouvido'); from ouve import le
f,reg=sys.argv[1:3]; x,r=le(f); m=x.mean(1); h,mi,s=open(f+'.txt').read().strip().split(':'); t0=int(h)*3600+int(mi)*60+float(s)
fuso=dt.datetime.now().astimezone().utcoffset().total_seconds(); D=.170; dur=len(m)/r; lutas=[]; rug=[]; voz=[]; ini=None
for l in open(reg,encoding='utf-8',errors='ignore'):
    k=re.search(r'OUVE a (\d+) InBattle (\S+)',l)
    if k:
        t=(int(k[1])/1000+fuso)%86400-t0
        if k[2]!='nil': ini=t
        elif ini is not None: lutas.append((ini,t)); ini=None
    k=re.search(r'OUVE s (\d+) (\S+) ([\d.]+) ([\d.]+)',l)
    # o rugido do Chefe: a voz grave (uuhhh) e, 0,05 s depois, o trovao
    if k and k[2]=='uuhhh': voz.append((int(k[1])/1000+fuso)%86400-t0)
    if k and k[2]=='HalloweenThunder':
        t=(int(k[1])/1000+fuso)%86400-t0
        if any(-.02<t-v<.2 for v in voz[-6:]): rug.append((t,k[2],float(k[3])))
lutas=[(a,b) for a,b in lutas if 0<a and b<dur]
N='do do# re re# mi fa fa# sol sol# la la# si'.split()
def mede(a,b):
    s=m[int((a+D)*r):int((b+D)*r)]; n=4096; w=np.hanning(n); q=[np.abs(np.fft.rfft(s[i:i+n]*w)) for i in range(0,len(s)-n,n//4)]; S=np.array(q); fq=np.fft.rfftfreq(n,1/r)
    E=(S**2); tot=E.sum(1)+1e-12; vol=10*np.log10(np.median(tot)/(n*(w**2).sum())+1e-12); cen=np.median((E*fq).sum(1)/tot); gra=np.median(E[:,fq<200].sum(1)/tot)
    L=np.log1p(1000*S/n); fl=np.maximum(0,np.diff(L,axis=0)).sum(1); lim=np.median(fl)+1.2*fl.std(); pk=sum(1 for i in range(1,len(fl)-1) if fl[i]>lim and fl[i]>=fl[i-1] and fl[i]>fl[i+1])
    c=np.zeros(12); ok=(fq>110)&(fq<1800); P=np.median(E,axis=0)
    for e,q2 in zip(P[ok],fq[ok]): c[int(round(12*np.log2(q2/261.626)))%12]+=e
    return vol,100*gra,cen,pk/(b-a),' '.join(N[i] for i in np.argsort(-c)[:4])
def linha(nome,seg):
    R=[mede(a,b) for a,b in seg if b-a>4]
    if not R: print('%-26s sem trecho'%nome); return
    A=np.array([z[:4] for z in R]); v=np.median(A,axis=0); print('%-26s %3d trechos  volume %6.1f dB  grave %3.0f%%  brilho %5.0f Hz  %4.1f ataques/s  notas %s'%(nome,len(R),*v,max(set(z[4] for z in R),key=[z[4] for z in R].count)))
cheio=[(a,b) for a,b in lutas if b-a<70]; chefe=[(a,b) for a,b in lutas if b-a>=80 and any(a-6<t<b for t,_,_ in rug)]
mapa=[(b+9,a2-1) for (a,b),(a2,b2) in zip(lutas,lutas[1:]) if a2-b>14]
linha('mapa, entre lutas',mapa); linha('luta comum',[(a+3,b-1) for a,b in cheio])
for i,(a,b) in enumerate(chefe):
    c=[a+8]+[t for t,_,_ in rug if a+14<t<b-6]; u=[c[0]]
    for t in c[1:]:
        if t-u[-1]>8: u.append(t)
    u.append(b-2); print('Chefe aos %.0f min, %.0f s, %d partes'%(a/60,b-a,len(u)-1))
    for j in range(len(u)-1): linha('  parte %d (%.0f s)'%(j+1,u[j+1]-u[j]),[(u[j]+1,u[j+1]-.5)])
