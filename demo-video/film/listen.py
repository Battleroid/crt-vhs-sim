# listen.py: what can be told of the sound without ears: the balance of the parts, of the bands, and of the sections.
import numpy as np, wave
V='A:/Projects/crt-video/build/'; w=wave.open(V+'sim.wav'); a=np.frombuffer(w.readframes(w.getnframes()),'<i2').reshape(-1,2)/32768; z=np.load(V+'buses.npz'); BAR=100.7/60
secs=[0,2,4,8,11.5,14,18,22,25.5,27.5,30,34,37,41,44,46,49,50.98,52.4]; db=lambda x:int(round(20*np.log10(x+1e-5)))
print('bar   rms peak |  <120 -400 -2k -6k  >6k | '+' '.join(f'{k:>5}' for k in z.files)+' | L-R')
for p,q in zip(secs,secs[1:]):
    i,j=int(p*BAR*48000),int(q*BAR*48000); x=a[i:j]; m=x.mean(1); X=np.abs(np.fft.rfft(m))**2; f=np.fft.rfftfreq(len(m),1/48000); T=len(m)**2/2
    b=[db(np.sqrt(X[(f>=l)&(f<h)].sum()/T)) for l,h in [(20,120),(120,400),(400,2000),(2000,6000),(6000,20000)]]
    print(f'{p:5}',db(np.sqrt((x**2).mean())),db(np.abs(x).max()),' | ',*b,' | ',*[f"{db(np.sqrt((z[k][i//4000:j//4000]**2).mean())):5}" for k in z.files],' | ',db(np.sqrt(((x[:,0]-x[:,1])**2).mean())))
print('clicks (largest step between samples):',np.abs(np.diff(a,axis=0)).max().round(3),'DC',a.mean(0).round(5))
