"""cut loops and one-shots for the game out of the raw recordings"""
import numpy as np,subprocess,glob,wave,sys,os
from scipy.signal import butter,sosfiltfilt
from scipy.ndimage import gaussian_filter1d
SR=44100; A='/home/claude/assets/snd/'
def load(f,a=None,b=None,st=False):
    g=glob.glob(A+f); assert g,f
    c=['ffmpeg','-v','error']+(['-ss',str(a)] if a is not None else [])+(['-to',str(b)] if b is not None else [])+['-i',g[0],'-ac','2' if st else '1','-ar',str(SR),'-f','f32le','-']
    x=np.frombuffer(subprocess.run(c,capture_output=True).stdout,np.float32).copy(); return x.reshape(-1,2) if st else x
def flt(x,hp=None,lp=None,o=3):
    if hp: x=sosfiltfilt(butter(o,hp,'high',fs=SR,output='sos'),x,axis=0)
    if lp: x=sosfiltfilt(butter(o,lp,'low',fs=SR,output='sos'),x,axis=0)
    return x.astype(np.float32)
from scipy.ndimage import uniform_filter1d
def env(x,w=.03): return np.sqrt(np.maximum(uniform_filter1d(((x if x.ndim==1 else x.mean(1)).astype(np.float64))**2,max(1,int(w*SR))),0)+1e-12)
def level(x,w=.12,k=1.): e=uniform_filter1d(uniform_filter1d(env(x,w),max(1,int(w*SR))),max(1,int(w*SR))); g=(np.median(e)/np.maximum(e,np.median(e)*.15))**k; return x*(g if x.ndim==1 else g[:,None])
def texture(src,dur,gl=.35,seed=1,ov=.5):
    """seamless loop out of overlapping random grains (keeps the timbre, loses any audible repeat)"""
    rng=np.random.default_rng(seed); n=int(dur*SR); G=int(gl*SR); H=int(G*(1-ov)); K=int(np.ceil(n/H)); n=K*H; ch=1 if src[0].ndim==1 else 2; out=np.zeros((n+G,ch),np.float32); w=np.sin(np.linspace(0,np.pi,G))[:,None].astype(np.float32); last=None
    S=[s.reshape(len(s),-1) for s in src if len(s)>G+10]; L=np.array([len(s)-G for s in S],float)
    for k in range(K):
        for _ in range(20):
            i=rng.choice(len(S),p=L/L.sum()); p=int(rng.integers(0,int(L[i])))
            if last is None or last[0]!=i or abs(last[1]-p)>G*.7: break
        last=(i,p); out[k*H:k*H+G]+=S[i][p:p+G]*w
    out[:G]+=out[n:n+G]; y=out[:n]; return y[:,0] if ch==1 else y
def xloop(x,f=.5):
    """simple loop: fade the tail into the head"""
    n=int(f*SR); a=np.linspace(0,1,n,dtype=np.float32); a=a if x.ndim==1 else a[:,None]; y=x[:-n].copy(); y[:n]=y[:n]*np.sqrt(a)+x[-n:]*np.sqrt(1-a); return y
def shot(x,fi=.002,fo=.05):
    n=int(fi*SR); m=int(fo*SR); x=x.copy(); a=np.linspace(0,1,n) ; b=np.linspace(1,0,m)**1.5
    if x.ndim==2: a=a[:,None]; b=b[:,None]
    x[:n]*=a; x[-m:]*=b; return x
def norm(x,rms=None,pk=.92):
    g=pk/np.abs(x).max()
    if rms: g=min(g,rms/np.sqrt((x**2).mean()))
    return x*g
def wr(p,y,sr=SR):
    os.makedirs(os.path.dirname(p),exist_ok=True); ch=1 if y.ndim==1 else 2
    with wave.open(p,'wb') as w: w.setnchannels(ch); w.setsampwidth(2); w.setframerate(sr); w.writeframes((np.clip(y,-1,1)*32767).round().astype('<i2').tobytes())
