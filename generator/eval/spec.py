import sys,soundfile as sf,numpy as np
from scipy.ndimage import uniform_filter1d
for f in sys.argv[1:]:
    x,sr=sf.read(f,always_2d=True); m=x.mean(1); F=np.abs(np.fft.rfft(m*np.hanning(len(m))))**2; q=np.fft.rfftfreq(len(m),1/sr); t=F.sum(); b=[20,80,160,320,640,1250,2500,5000,10000,20000]; e=np.sqrt(uniform_filter1d(m**2,int(.12*sr),mode='wrap')); j=abs(m[0]-m[-1])
    print('%-28s %4.1fs ch%d rms %.3f pk %.2f'%('/'.join(f.split('/')[-2:]),len(m)/sr,x.shape[1],np.sqrt((m**2).mean()),np.abs(x).max()),' '.join('%5.1f'%(10*np.log10(F[(q>=a)&(q<c)].sum()/t+1e-9)) for a,c in zip(b[:-1],b[1:])),'pump %.1f dB'%(20*np.log10(np.percentile(e,97)/np.percentile(e,3))),'seam %.3f'%j)
