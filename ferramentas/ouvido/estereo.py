import sys,numpy as np; sys.path.insert(0,'C:/cardsParry/ferramentas/ouvido'); from ouve import le,lufs
x,r=le(sys.argv[1]); mid=x.mean(1); side=(x[:,0]-x[:,1])/2
print('lado/meio: %.1f dB'%(10*np.log10((side**2).mean()/(mid**2).mean()+1e-12)))
# volume por minuto
k=lufs(x[:len(x)//r*r],r)
for i in range(0,len(k)//(60*r)): s=k[i*60*r:(i+1)*60*r]; print(i,'%.1f'%(-0.691+10*np.log10((s**2).mean(0).sum()+1e-12)),end='  ')
print()
