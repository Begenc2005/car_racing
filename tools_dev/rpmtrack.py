"""rpm track of an on-board engine recording: harmonic comb score + Viterbi. saves <out>.npz (t,rpm,lvl) and an overlay picture"""
import sys,numpy as np,cv2,subprocess,json,os
def load(f,sr,a=None,b=None):
    c=['ffmpeg','-v','error']+(['-ss',str(a)] if a is not None else [])+(['-to',str(b)] if b is not None else [])+['-i',f,'-ac','1','-ar',str(sr),'-f','f32le','-']
    return np.frombuffer(subprocess.run(c,capture_output=True).stdout,np.float32).copy()
def track(f,lo,hi,step,orders,sr=8000,n=2048,hop=160,smooth=.035,fmax=1500,weights=None,win=None):
    x=load(f,sr); w=np.hanning(n); idx=np.arange(0,len(x)-n,hop); nf=n*2
    S=np.empty((len(idx),nf//2+1),np.float32)
    for s in range(0,len(idx),4000): S[s:s+4000]=np.abs(np.fft.rfft(np.stack([x[i:i+n]*w for i in idx[s:s+4000]]),nf,axis=1))
    L=np.log(S+1e-4*S.max()*.05+1e-7)
    # whiten along frequency: line strength over local background
    k=int(60/(sr/nf)); bg=cv2.blur(L,(k*2+1,1)); W=np.clip(L-bg,-1.,3.)
    g=np.exp(np.arange(np.log(lo),np.log(hi),.008)); df=sr/nf; Q=np.zeros((len(idx),len(g)),np.float32); cnt=np.zeros(len(g))
    for o in range(1,orders+1):
        fr=g/60*step*o; ok=fr<fmax; p=fr/df; i0=np.floor(p).astype(int); a=(p-i0).astype(np.float32); i0=np.minimum(i0,W.shape[1]-2)
        we=1.0 if weights is None else weights[(o-1)%len(weights)]
        Q+=np.where(ok,we*(W[:,i0]*(1-a)+W[:,i0+1]*a),0); cnt+=ok*we
    Q/=np.maximum(cnt,1)**.75
    # Viterbi
    tc=(idx+n/2)/sr
    if win:
        lg=np.log(g); A=np.zeros(Q.shape,bool)
        for t0,t1,r0,r1 in win: m=(tc>=t0-.1)&(tc<=t1+.1); c=np.interp(tc[m],[t0,t1],[np.log(r0),np.log(r1)]); A[m]=np.abs(lg[None]-c[:,None])<.36
        an=A.any(1); Q[an&True]=np.where(A[an],Q[an],-3.)
    T,M=Q.shape; mv=max(1,int(round(smooth/.008))); D=np.full((T,M),-1e9,np.float32); B=np.zeros((T,M),np.int16); D[0]=Q[0]
    pen=(np.abs(np.arange(-mv,mv+1))/mv*.12).astype(np.float32)
    for t in range(1,T):
        P=np.stack([np.pad(D[t-1],mv,constant_values=-1e9)[mv+d:mv+d+M]-pen[d+mv] for d in range(-mv,mv+1)]); j=P.argmax(0); D[t]=P[j,np.arange(M)]+Q[t]; B[t]=j-mv
    r=np.zeros(T,int); r[-1]=D[-1].argmax()
    for t in range(T-1,0,-1): r[t-1]=np.clip(r[t]+B[t,r[t]],0,M-1)
    rp=g[r]; lv=np.sqrt(np.convolve(x**2,np.ones(n)/n,'same')[idx+n//2]); return (idx+n/2)/sr,rp,lv,L,Q[np.arange(T),r]
if __name__=='__main__':
    cfg=json.load(open('/home/claude/build/snd/eng.json')); ids=sys.argv[1:] or list(cfg)
    for k in ids:
        c=cfg[k]; f='/home/claude/assets/snd/eng/'+c['f']; t,r,lv,L,q=track(f,c['lo'],c['hi'],c['step'],c.get('n',10),weights=c.get('w'),smooth=c.get('sm',.035),fmax=c.get('fmax',1500),win=(c.get('on',[])+c.get('off',[])) or None); np.savez('/home/claude/build/snd/'+k+'.npz',t=t,r=r,l=lv,q=q)
        im=L[:,:400].T[::-1]; im=np.clip((im-np.percentile(im,25))/(np.percentile(im,99.8)-np.percentile(im,25))*255,0,255).astype(np.uint8); H=520; Wd=1880; im=cv2.resize(im,(Wd,H),interpolation=cv2.INTER_AREA); im=cv2.applyColorMap(im,cv2.COLORMAP_BONE)
        fm=400*8000/4096
        for o in c.get('show',[c['step']]):
            y=H-1-(r/60*o/fm*H); px=(np.arange(len(r))/len(r)*Wd).astype(int); cv2.polylines(im,[np.stack([px,y.astype(int)],1).reshape(-1,1,2)],False,(0,80,255),1,cv2.LINE_AA)
        T=t[-1]
        for s in range(0,int(T),10): cv2.putText(im,str(s),(int(s/T*Wd),H-4),0,.38,(0,255,255),1); cv2.line(im,(int(s/T*Wd),H-14),(int(s/T*Wd),H),(0,255,255),1)
        for s in range(0,int(T),10): j=np.argmin(abs(t-s)); cv2.putText(im,str(int(r[j])),(int(s/T*Wd),30 if (s//10)%2 else 44),0,.34,(0,255,0),1)
        cv2.putText(im,k,(6,14),0,.5,(255,255,255),1); cv2.imwrite('/tmp/rt_'+k+'.jpg',im); print(k,len(r),r.min(),r.max())
