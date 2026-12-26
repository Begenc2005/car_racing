"""tar snakes and open cracks for old asphalt: 24 m tile, R = sealed with bitumen, G = open hairline cracks, B = seal height for a soft edge"""
import numpy as np,cv2
N=2048; M=24.; rng=np.random.default_rng(21); P=N/M; S=8
def gb(a,s): k=48; return cv2.GaussianBlur(np.pad(a.astype(np.float32),k,mode='wrap'),(0,0),s)[k:-k,k:-k]
R=np.zeros((N,N),np.uint8); G=np.zeros((N,N),np.uint8)
def path(p,a,l,wig,step=.12):
    """random walk with a direction it keeps coming back to"""
    n=int(l/step); d=0.; v=0.; Q=[p]; 
    for i in range(n): v=v*.80+rng.normal(0,wig); d=d*.965+v*.35; p=p+step*np.array([np.cos(a+d),np.sin(a+d)]); Q.append(p)
    Q=np.array(Q); j=rng.normal(0,.030,Q.shape); j[1:-1]=(j[:-2]+j[1:-1]*2+j[2:])/3.; return Q+j
def draw(img,Q,w0,w1,val=255):
    W=np.interp(np.arange(len(Q)),np.linspace(0,len(Q)-1,9),rng.uniform(w0,w1,9)); W*=np.minimum(1,np.minimum(np.arange(len(Q))+2,len(Q)-np.arange(len(Q))+1)/6.)
    q=Q*P; lo=np.floor(q.min(0)/N).astype(int)-1; hi=np.ceil(q.max(0)/N).astype(int)+1
    for ox in range(lo[0],hi[0]):
        for oy in range(lo[1],hi[1]):
            z=((q-np.array([ox,oy])*N)*S).round().astype(np.int32)
            if z[:,0].max()<-400 or z[:,0].min()>(N+50)*S or z[:,1].max()<-400 or z[:,1].min()>(N+50)*S: continue
            for i in range(len(z)-1): cv2.line(img,tuple(z[i].tolist()),tuple(z[i+1].tolist()),val,max(1,int(round(W[i]*P))),cv2.LINE_AA,3)
def crack(p,a,l,wig,sealed,w):
    Q=path(p,a,l,wig); draw(R if sealed else G,Q,*w)
    for _ in range(rng.poisson(l/5.)):   # side branches
        i=int(rng.integers(5,max(6,len(Q)-3))); b=path(Q[min(i,len(Q)-1)],a+rng.choice([-1,1])*rng.uniform(.6,1.5),rng.uniform(.6,2.6),wig*1.2); draw(R if sealed and rng.random()<.6 else G,b,w[0]*(.7 if sealed else 1),w[1]*(.8 if sealed else 1))
for k in range(9): crack(rng.uniform(0,M,2),rng.normal(0,.12)+(np.pi if rng.random()<.5 else 0),rng.uniform(2.5,8.),.16,True,(.045,.085))        # across the lanes
for k in range(6): crack(rng.uniform(0,M,2),np.pi/2+rng.normal(0,.06),rng.uniform(5,15),.12,True,(.05,.095))      # along them
for k in range(26): crack(rng.uniform(0,M,2),rng.uniform(0,2*np.pi),rng.uniform(1.,5.),.22,False,(.008,.016))
from scipy.spatial import cKDTree
for k in range(5):   # alligator cracking: a net of small plates that fades out at its rim
    c=rng.uniform(0,M,2); rad=rng.uniform(.6,1.5); asp=rng.uniform(1.2,2.6); K=int(rad*rad*asp*46); pt=rng.uniform(-1.25,1.25,(K,2))*np.array([rad,rad*asp]); t=cKDTree(pt); m=int(rad*asp*1.2*P); yy,xx=np.mgrid[-m:m,-m:m].astype(np.float32)/P
    wx=gb(rng.random((N,N)),9.)[:2*m,:2*m]; wy=gb(rng.random((N,N)),9.)[:2*m,:2*m]; xx=xx+(wx-.5)*1.6; yy=yy+(wy-.5)*1.6; d,_=t.query(np.stack([xx.ravel(),yy.ravel()],1),k=2); e=(d[:,1]-d[:,0]).reshape(xx.shape); f=np.clip(1.25-np.hypot(xx/rad,yy/(rad*asp)),0,1); v=np.clip((.013*(.4+f)-e)/.010+.5,0,1)*np.clip(f*3.5,0,1)
    ix=(np.arange(-m,m)+int(c[0]*P))%N; iy=(np.arange(-m,m)+int(c[1]*P))%N; q=G[np.ix_(iy,ix)]; G[np.ix_(iy,ix)]=np.maximum(q,(v*255).astype(np.uint8))
n=gb(rng.random((N,N)),2.2); n=(n-n.mean())/n.std()
r=gb(R/255.,1.6); r=np.clip((r+n*.09-.36)*3.2,0,1); g=gb(G/255.,.7); g=np.clip(g*(1.+.35*n),0,1)
b=gb(r,3.)
cv2.imwrite('/home/claude/game/assets/tex/seal.png',(np.dstack([b,g,r])*255).round().astype(np.uint8)); cv2.imwrite('/tmp/seal.jpg',cv2.resize(255-(np.maximum(r,g*.7)*230).astype(np.uint8),(900,900),interpolation=cv2.INTER_AREA)); print(r.mean(),g.mean())
