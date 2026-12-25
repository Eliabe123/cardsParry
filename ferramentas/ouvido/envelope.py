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
n=int(.02*r); FA=[(500,1500),(1500,4000),(4000,12000)]
fq=np.fft.rfftfreq(n*2,1/r); w=np.hanning(n)
def e(i):
    s=m[i:i+n]
    if i<0 or len(s)<n: return [np.nan]*3
    P=np.abs(np.fft.rfft(s*w,2*n))**2/(w**2).sum()/n; return [10*np.log10(P[(fq>=a)&(fq<b)].sum()+1e-10) for a,b in FA]
ks=np.arange(-.10,.62,.04)
print('ms depois do toque '+' '.join('%4d'%(k*1000) for k in ks))
for q in quais:
    L=[t for t,nn,v in lista if nn==q]
    if not L: print(q,'nenhum'); continue
    X=np.array([[e(int((t+k)*r)) for k in ks] for t in L])
    for j,nm in enumerate(('grave-medio','medio','agudo')): print('%-7s %-11s'%(q,nm),' '.join('%4.0f'%v for v in np.nanmedian(X[:,:,j],axis=0)),'n',len(L))
