# Junta o som gravado com o diário de sons do jogo (linhas OUVE do registro do Studio) e mede quanto cada efeito sobe acima da música.
# uso: avisos.py <som.wav> <registro do Studio> [minimo de vezes]
# "sobe" = energia nos 180 ms depois do som contra os 180 ms antes. "celular" = só o que uma caixinha de celular toca (acima de 500 Hz).
import sys, re, numpy as np, datetime as dt
sys.path.insert(0, __file__.rsplit('\\',1)[0].rsplit('/',1)[0]); from ouve import le, db
f,reg=sys.argv[1],sys.argv[2]; minimo=int(sys.argv[3]) if len(sys.argv)>3 else 5
x,r=le(f); mono=x.mean(1); h,m,s=open(f+'.txt',encoding='ascii').read().strip().split(':'); t0=int(h)*3600+int(m)*60+float(s)
NOMES=[('go','metal',1.35),('gosp','swoosh',.75),('cue','Kerplunk',1.15),('cue2','SWITCH3',1.4),('hold','unsheath',.95),('parry','swordlunge',1.5),('perfect','electronicpingshort',1.8),('dodge','swordslash',1.9),('hit','impact_water',.8),('bell','electronicpingshort',.51),
 ('fake','clickfast',.6),('grunt','uuhhh',1.22),('cry','uuhhh',2.0),('growl','uuhhh',.36),('bad','uuhhh',1.0),('rumble','HalloweenThunder',1.5),('click','button',1.1),('hover','clickfast',1.6),('talk','clickfast',1.0),('break','impact_explosion_03',1.2),
 ('good','victory',1.0),('seal','bass',1.4),('reveal','electronicpingshort',1.0),('open','swoosh',1.25),('close','swoosh',.85),('page','snap',1.7),('step','action_footsteps_plastic',1.0)]
ev=[]
fuso=dt.datetime.now().astimezone().utcoffset().total_seconds()
for l in open(reg,encoding='utf-8',errors='ignore'):
    k=re.search(r'^\S+T(\d+):(\d+):([\d.]+)Z.*OUVE s (\d+) (\S+) ([\d.]+) ([\d.]+)',l)
    if k:
        g=k.groups(); pc=int(g[0])*3600+int(g[1])*60+float(g[2]); ev.append((pc,int(g[3])/1000,g[4],float(g[5]),float(g[6])))
lista=[] # a hora do registro do Studio atrasa segundos; a que vale é a do jogo (DateTime), que segue o relógio do PC
for pc,ms,ass,sp,v in ev:
    t=(ms+fuso)%86400-t0
    if 1<t<len(mono)/r-1:
        c=[(abs(np.log(sp/n[2])),n[0]) for n in NOMES if n[1]==ass]; lista.append((t,min(c)[1] if c else ass,v))
def banda(sig,lo,hi):
    X=np.fft.rfft(sig*np.hanning(len(sig))); q=np.fft.rfftfreq(len(sig),1/r); return (np.abs(X[(q>=lo)&(q<hi)])**2).sum()/len(sig)
N=int(.18*r)
# atraso da saída de som: procura o deslocamento em que os estalos secos (metal, espada) mais sobem
at=[]
for d in np.arange(0,.30,.01):
    g=[]
    for t,n,v in lista:
        if n in('go','parry','dodge'):
            i=int((t+d)*r); a,b=mono[i-N//3:i],mono[i:i+N//3]
            if len(b)==N//3 and i>N: g.append(10*np.log10((banda(b,1500,9000)+1e-12)/(banda(a,1500,9000)+1e-12)))
    at.append(np.median(g) if g else 0)
D=float(np.arange(0,.30,.01)[int(np.argmax(at))]); print('sons no trecho: %d   atraso da saída: %.0f ms'%(len(lista),D*1000))
print('%-8s %5s %8s %8s %8s   (dB, mediana; e a pior décima parte)'%('som','vezes','tudo','celular','pior'))
por={}
for t,n,v in lista:
    i=int((t+D)*r); a,b=mono[i-N:i],mono[i:i+N]
    if i<N or len(b)<N: continue
    por.setdefault(n,[]).append((10*np.log10((banda(b,40,16000)+1e-12)/(banda(a,40,16000)+1e-12)),10*np.log10((banda(b,500,16000)+1e-12)/(banda(a,500,16000)+1e-12)),v))
for n,g in sorted(por.items(),key=lambda k:-np.median([y[1] for y in k[1]])):
    if len(g)>=minimo: g=np.array(g); print('%-8s %5d %8.1f %8.1f %8.1f'%(n,len(g),np.median(g[:,0]),np.median(g[:,1]),np.percentile(g[:,1],10)))
