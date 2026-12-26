import soundfile as sf,numpy as np
from scipy.signal import bilinear,lfilter
def K(x,sr):
    # K weighting (BS.1770), good enough by RBJ filters
    import math
    f0,G,Q=1681.97,3.99984,.70717; K_=math.tan(math.pi*f0/sr); Vh=10**(G/20); Vb=Vh**.49967; a0=1+K_/Q+K_*K_; b=[(Vh+Vb*K_/Q+K_*K_)/a0,2*(K_*K_-Vh)/a0,(Vh-Vb*K_/Q+K_*K_)/a0]; a=[1,2*(K_*K_-1)/a0,(1-K_/Q+K_*K_)/a0]; x=lfilter(b,a,x,axis=0)
    f0,Q=38.135,.50033; K_=math.tan(math.pi*f0/sr); a0=1+K_/Q+K_*K_; return lfilter([1,-2,1],[1,2*(K_*K_-1)/a0,(1-K_/Q+K_*K_)/a0],x,axis=0)
def short(x,sr,w=.4):   # loudest momentary loudness, LUFS
    y=K(x,sr); p=(y**2).sum(1) if y.shape[1]>1 else 2*(y[:,0]**2); n=min(len(p),int(w*sr)); c=np.concatenate([[0],np.cumsum(p)]); return -.691+10*np.log10((c[n:]-c[:-n]).max()/int(w*sr)+1e-12)
def L(f): x,sr=sf.read(f,always_2d=True); return short(x,sr)
