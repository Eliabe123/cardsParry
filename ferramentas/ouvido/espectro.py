import sys,re,numpy as np,datetime as dt
sys.path.insert(0,'C:/cardsParry/ferramentas/ouvido'); from ouve import le
f,reg,quais=sys.argv[1],sys.argv[2],sys.argv[3].split(',')
x,r=le(f); m=x.mean(1); h,mi,s=open(f+'.txt').read().strip().split(':'); t0=int(h)*3600+int(mi)*60+float(s)
src=open('C:/cardsParry/ferramentas/ouvido/avisos.py',encoding='utf-8').read(); NOMES=eval(re.search(r'NOMES=(\[.*?\])\n\n?ev',src,re.S).group(1))
fuso=dt.datetime.now().astimezone().utcoffset().total_seconds(); lista=[]
for l in open(reg,encoding='utf-8',errors='ignore'):
    k=re.search(r'OUVE s (\d+) (\S+) ([\d.]+) ([\d.]+)',l)
    if k:
        g=k.groups(); t=(int(g[0])/1000+fuso)%86400-t0
        if 1<t<len(m)/r-1:
            c=[(abs(np.log(float(g[2])/n[2])),n[0]) for n in NOMES if n[1]==g[1]]
            if c and min(c)[1] in quais: lista.append((t,min(c)[1],float(g[3])))
D=.170; F=[125*2**(i/2) for i in range(14)]; n=int(.080*r); w=np.hanning(n); fq=np.fft.rfftfreq(4*n,1/r); k0=1/(w**2).sum()/(4*n)
def b(i):
    s=m[i:i+n]
    if i<0 or len(s)<n: return None
    P=np.abs(np.fft.rfft(s*w,4*n))**2*k0*2; return [10*np.log10(P[(fq>=c/2**.25)&(fq<c*2**.25)].sum()+1e-10) for c in F]
print('%-14s'%'Hz',' '.join('%5d'%c for c in F))
for q in quais:
    L=[t for t,nn,v in lista if nn==q]
    if not L: print(q,'nenhum'); continue
    A=[b(int((t+D-.10)*r)) for t in L]; A2=[b(int((t+D-.19)*r)) for t in L]; B=[[b(int((t+D+k)*r)) for k in (0,.02,.04,.06,.08,.1)] for t in L]
    A=np.array([np.maximum(a,c) for a,c in zip(A,A2)]); B=np.array([np.max(q2,axis=0) for q2 in B]); d=B-A
    for nome,Z in (('antes',A),('no som',B)): print('%-6s %-7s'%(q,nome),' '.join('%5.0f'%v for v in np.median(Z,axis=0)),' n',len(Z),'vol %.2f'%np.median([v for t,nn,v in lista if nn==q]))
    m1=d.max(1); print('%-6s passa   '%q,' '.join('%5.0f'%v for v in np.median(d,axis=0)),'  melhor faixa: meio %.1f, piores 10%% %.1f'%(np.median(m1),np.percentile(m1,10)))
