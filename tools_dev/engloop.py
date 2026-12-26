"""real engine recordings -> phase-locked constant-rpm loops (on / off throttle), every loop starts at the same crank angle.
engloop.py ID...   reads build/snd/eng.json + <id>.npz (rpmtrack.py), writes build/snd/out/<id>_{on,off}_<i>.wav + <id>.json"""
import sys,json,os,numpy as np,subprocess,wave
from scipy.ndimage import map_coordinates,gaussian_filter1d
from scipy.signal import butter,sosfiltfilt
B='/home/claude/build/snd/'; SR=48000; SS=96000; os.makedirs(B+'out',exist_ok=True)
def load(f): return np.frombuffer(subprocess.run(['ffmpeg','-v','error','-i',f,'-ac','1','-ar',str(SS),'-f','f32le','-'],capture_output=True).stdout,np.float32).copy()
def segs(t,r,q,l,up,minlen,c):
    """contiguous rising (up) or falling parts of the rpm track"""
    lr=np.log(gaussian_filter1d(r,6)); d=np.gradient(lr,t); ok=(d>c.get('smin',.02)) if up else (d<-c.get('smin',.02)); ok&=abs(d)<c.get('smax',1.6); ok&=q>np.percentile(q,c.get('qp',25)); out=[]; i=0
    while i<len(ok):
        if ok[i]:
            j=i
            while j<len(ok) and (ok[j] or ok[min(j+6,len(ok)-1)]) : j+=1
            if t[j-1]-t[i]>minlen: out.append((i,j-1))
            i=j
        i+=1
    return out
class Rec:
    def __init__(s,c,k):
        z=np.load(B+k+'.npz'); s.t,s.r,s.q,s.l=z['t'],z['r'],z['q'],z['l']; s.c=c; x=load('/home/claude/assets/snd/eng/'+c['f'])
        x=sosfiltfilt(butter(3,[c.get('hp',28),20500],'band',fs=SS,output='sos'),x).astype(np.float32)
        s.x=x; s.lp=sosfiltfilt(butter(4,2400,'low',fs=SS,output='sos'),x).astype(np.float32)
    def part(s,i,j):
        """crank phase (cycles) at SS over frames i..j, refined by demodulating the strongest orders"""
        a,b=s.t[i],s.t[j]; n=int((b-a)*SS); tt=a+np.arange(n)/SS; rp=np.interp(tt,s.t[i:j+1],gaussian_filter1d(s.r,3)[i:j+1]); th=np.cumsum(rp/120./SS); p0=int(a*SS)
        for it,(K,sg) in enumerate(((s.c['dem'],3.0),(s.c['dem'],1.6))):
            N=64; m=int((th[-1]-th[0])*N); g=th[0]+np.arange(m)/N; pos=np.interp(g,th,np.arange(n)); y=map_coordinates(s.lp[p0:p0+n+4],[pos],order=1,mode='nearest')
            best=None
            for k in K:
                if k>28: continue
                z=y*np.exp(-2j*np.pi*k*(np.arange(m)/N)); w=gaussian_filter1d(z.real,sg*N)+1j*gaussian_filter1d(z.imag,sg*N); am=np.abs(w); sc=np.percentile(am,15)*k**.5
                if best is None or sc>best[0]: best=(sc,k,w)
            k=best[1]; ph=np.unwrap(np.angle(best[2]))/(2*np.pi*k); ph-=ph[0]; ph=gaussian_filter1d(ph,.5*N); th=th+np.interp(th,g,ph)
        return p0,th,k
    def cut(s,p0,th,R,c0,nc):
        """nc whole cycles from phase c0, played at constant R rpm (SR)"""
        N=int(round(SR*120./R)); g=c0+np.arange(nc*N)/N; pos=np.interp(g,th,np.arange(len(th))); return map_coordinates(s.x[p0:p0+len(th)+4],[pos],order=3,mode='nearest').astype(np.float32),N
def orders(y,N,K=40):
    c=y.reshape(-1,N).mean(0); F=np.fft.rfft(c)[1:K+1]/N; return F
def align(F,G):
    """shift (cycles) which moves F onto G"""
    K=len(F); k=np.arange(1,K+1); tau=np.arange(0,1,1/720.); w=(F*np.conj(G))/np.sqrt(np.abs(F*np.conj(G))+1e-12); v=(np.exp(-2j*np.pi*np.outer(tau,k))*w).real.sum(1); j=v.argmax(); return tau[j],v[j]/(np.abs(w).sum()+1e-12)
def xf(n): a=np.linspace(0,1,n,dtype=np.float32); return a
def coh(y,N):
    """how steady the piece is: share of the energy that sits exactly on the engine orders"""
    nc=len(y)//N; Y=np.abs(np.fft.rfft(y[:nc*N]*np.hanning(nc*N)))**2; K=np.arange(1,min(33,(len(Y)-nc//2)//nc))*nc; on=sum(Y[K+d] for d in(-1,0,1)).sum(); h=max(2,nc//2); lo=Y[nc-h:K[-1]+h].sum(); return float(on/(lo+1e-20))
def flat(y,N):
    e=np.sqrt(np.convolve(y**2,np.ones(N*2)/(N*2),'same')+1e-12); e=gaussian_filter1d(e,N*2); m=np.median(e); return y*np.clip(m/e,.4,2.5),m
def build(rec,parts,Rs,ref,dur,bw,name):
    out=[]; prev=ref
    for ri,R in enumerate(Rs):
        cand=[]
        for (i,j,p0,th,k,ld) in parts:
            r=np.interp(np.arange(len(th))/SS+p0/SS,rec.t,gaussian_filter1d(rec.r,3)); m=np.where(abs(np.log(r/R))<bw)[0]
            if len(m)<SS*.12: continue
            a,b=m[0],m[-1]; c0,c1=th[a],th[b]; nc=int(c1-c0)
            if nc<8: continue
            y,N=rec.cut(p0,th,R,c0,nc); c=coh(y,N); cand.append((ld*c**1.5,nc,p0,th,c0,c))
        if not cand: out.append(None); continue
        cm=max(c[5] for c in cand); cand=[c for c in cand if c[5]>cm*.62 and c[5]>.12]
        if not cand: out.append(None); continue
        cand.sort(key=lambda c:-c[0]*min(1,c[1]/24)**.5); need=int(dur*R/120)+4; XF=4; ps=[]; tot=0
        for ld,nc,p0,th,c0,ch in cand:
            y,N=rec.cut(p0,th,R,c0,nc); F=orders(y,N)
            G=ps[0][2] if ps else prev
            if G is not None:
                tau,v=align(F,G); f=(-tau)%1.0     # start later so that the shapes match
                best=None
                for s0 in (tau,(-tau)%1.0):
                    if c0+s0+nc-1>th[-1]: continue
                    y2,N=rec.cut(p0,th,R,c0+s0,nc-1); F2=orders(y2,N); k=np.arange(len(G)); vv=((F2*np.conj(G))/np.sqrt(np.abs(F2*np.conj(G))+1e-12)).real.sum()
                    if best is None or vv>best[0]: best=(vv,y2,F2)
                if best is None: continue
                y,F=best[1],best[2]
            y,lv=flat(y,N); ps.append((y,N,F,lv)); tot+=len(y)//N-XF
            if tot>=need: break
        if not ps: out.append(None); continue
        lvl=float(np.mean([p[3] for p in ps[:2]])); y=ps[0][0]*(lvl/ps[0][3])
        for p in ps[1:]:
            z=p[0]*(lvl/p[3]); n=XF*N; a=xf(n); mixx=y[-n:]*np.sqrt(1-a)*.5+y[-n:]*(1-a)*.5+z[:n]*np.sqrt(a)*.5+z[:n]*a*.5; y=np.concatenate([y[:-n],mixx,z[n:]])
        nc=min(len(y)//N,need+XF); y=y[:nc*N]; n=min(XF,nc//4)*N; a=xf(n); body=y[:-n].copy(); body[:n]=y[-n:]*(.5*np.sqrt(1-a)+.5*(1-a))+y[:n]*(.5*np.sqrt(a)+.5*a)   # seam
        prev=orders(body,N); out.append((body,N,lvl,len(ps))); print(f"{name} {R:6.0f} rpm  pieces {len(ps)}  {len(body)/SR:.2f}s  {len(body)//N} cyc  lvl {20*np.log10(lvl):.1f} dB coh {cm:.2f}")
    return out
def wr(p,y):
    with wave.open(p,'wb') as w: w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR); w.writeframes((np.clip(y,-1,1)*32767+np.random.default_rng(1).uniform(-.5,.5,len(y))).astype('<i2').tobytes())
def run(k):
    cfg=json.load(open(B+'eng.json'))[k]; rec=Rec(cfg,cfg.get('trk',k)); dur=cfg.get('dur',1.8); R0,R1=cfg['band']; n=int(round(np.log(R1/R0)/cfg.get('sp',.085)))+1; Rs=np.exp(np.linspace(np.log(R0),np.log(R1),n)); P={}
    for up in(True,False):
        kk='on' if up else 'off'; W=cfg.get(kk); L=[]
        if W: L=[(np.searchsorted(rec.t,w[0]),min(np.searchsorted(rec.t,w[1]),len(rec.t)-1)) for w in W]
        else: L=segs(rec.t,rec.r,rec.q,rec.l,up,.7,cfg)
        ps=[]
        for i,j in L:
            p0,th,dk=rec.part(i,j); ld=float(np.median(rec.l[i:j])); ps.append((i,j,p0,th,dk,ld)); print(kk,f"{rec.t[i]:.1f}-{rec.t[j]:.1f}s {rec.r[i]:.0f}->{rec.r[j]:.0f} rpm order {dk/2} lvl {20*np.log10(ld):.0f}")
        P[kk]=ps
    on=build(rec,P['on'],Rs,None,dur,cfg.get('bw',.10),k+' on '); i0=next(i for i,o in enumerate(on) if o); ref=orders(on[i0][0],on[i0][1])
    off=build(rec,P['off'],Rs,ref,dur,cfg.get('bw',.10),k+' off')
    J={}; curves={}
    for kk,o in(('on',on),('off',off)):
        keep=[i for i in range(n) if o[i]]; v=np.array([20*np.log10(o[i][2]) for i in keep]); curves[kk]=(keep,gaussian_filter1d(v,1.3,mode='nearest'))
        print(kk,'missing',[int(Rs[i]) for i in range(n) if not o[i]])
    top=max(c[1].max() for c in curves.values())
    for kk,o in(('on',on),('off',off)):
        keep,cv=curves[kk]; J[kk]={'rpm':[],'db':[],'cyc':[],'n':[]}
        for a,i in enumerate(keep):
            y=o[i][0]; rms=np.sqrt((y**2).mean()); pk=np.abs(y).max(); g=min(.16/rms,.93/pk); wr(B+f'out/{k}_{kk}_{a}.wav',y*g); q=J[kk]; q['rpm'].append(round(float(Rs[i]),2)); q['db'].append(round(float(cv[a]-top-20*np.log10(g*rms/.16)),2)); q['cyc'].append(len(y)//o[i][1]); q['n'].append(len(y))
    json.dump(J,open(B+f'out/{k}.json','w')); print(k,'bands',len(J['on']['rpm']),len(J['off']['rpm'])); print(J['on']['db'],J['off']['db'])
if __name__=='__main__':
    for k in sys.argv[1:]: run(k)
