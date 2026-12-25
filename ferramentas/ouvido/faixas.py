import sys,re,numpy as np,datetime as dt
sys.path.insert(0,'C:/cardsParry/ferramentas/ouvido'); from ouve import le
import importlib.util
f,reg=sys.argv[1:3]; quais=sys.argv[3].split(',') if len(sys.argv)>3 else None
x,r=le(f); m=x.mean(1); h,mi,s=open(f+'.txt').read().strip().split(':'); t0=int(h)*3600+int(mi)*60+float(s)
src=open('C:/cardsParry/ferramentas/ouvido/avisos.py',encoding='utf-8').read(); NOMES=eval(re.search(r'NOMES=(\[.*?\])\n\n?ev',src,re.S).group(1))
fuso=dt.datetime.now().astimezone().utcoffset().total_seconds(); lista=[]
for l in open(reg,encoding='utf-8',errors='ignore'):
    k=re.search(r'OUVE s (\d+) (\S+) ([\d.]+) ([\d.]+)',l)
    if k:
        g=k.groups(); t=(int(g[0])/1000+fuso)%86400-t0
        if 1<t<len(m)/r-1:
            c=[(abs(np.log(float(g[2])/n[2])),n[0]) for n in NOMES if n[1]==g[1]]; lista.append((t,min(c)[1] if c else g[1],float(g[3])))
LENTOS=('hold','gosp','bell','seal','rumble'); D=.170; F=[250*2**(i/3) for i in range(17)]; n=int(.060*r); w=np.hanning(n); fq=np.fft.rfftfreq(4*n,1/r)
def bandas(i):
    s=m[i:i+n]
    if len(s)<n: return None
    P=np.abs(np.fft.rfft(s*w,4*n))**2; return np.array([10*np.log10(P[(fq>=c/2**(1/6))&(fq<c*2**(1/6))].sum()+1e-9) for c in F])
por={}
for t,nome,v in lista:
    if quais and nome not in quais: continue
    i=int((t+D)*r); antes=[bandas(i-int(k*r)) for k in (.42,.36,.30,.24,.18,.12)]; dep=[bandas(i+int(k*r)) for k in ((-.02,0,.02,.04,.06) if nome not in LENTOS else (0,.04,.08,.12,.16,.20,.24))]
    if any(a is None for a in antes+dep): continue
    d=np.max(dep,axis=0)-np.max(antes,axis=0); por.setdefault(nome,[]).append((d.max(),F[int(d.argmax())],np.sort(d)[-4:].mean(),10*np.log10((m[i:i+int(.12*r)]**2).mean()+1e-12)))
print('%-8s %5s %9s %9s %11s %9s'%('som','vezes','melhor','pior 10%','faixa (Hz)','nivel dB'))
for k,g in sorted(por.items(),key=lambda q:-np.median([y[0] for y in q[1]])):
    if len(g)>=5: g=np.array(g); print('%-8s %5d %9.1f %9.1f %11.0f %9.1f'%(k,len(g),np.median(g[:,0]),np.percentile(g[:,0],10),np.median(g[:,1]),np.median(g[:,3])))
