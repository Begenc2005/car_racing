# the face of a sandstorm: heads upon heads, each round one carries smaller ones; baked as light from both sides, hollows and outline
import numpy as np,cv2
from scipy import ndimage as nd
W,H=2048,640; M=1200./W; rng=np.random.default_rng(11); z=np.full((H,W),-400.,np.float32); Y,X=np.mgrid[0:H,0:W].astype(np.float32)
def put(cx,cy,r,z0,sq=1.):
    x0=int(cx-r)-1;x1=int(cx+r)+2;y0=max(int(cy-r)-1,0);y1=min(int(cy+r)+2,H)
    if y1<=y0: return
    xs=np.arange(x0,x1); dx=(xs-cx)[None]; dy=(np.arange(y0,y1)-cy)[:,None]; q=r*r-dx*dx-dy*dy*sq; s=np.where(q>0,z0+np.sqrt(np.maximum(q,0)),-400); z[y0:y1,xs%W]=np.maximum(z[y0:y1,xs%W],s)
n1=nd.gaussian_filter1d(rng.standard_normal(W),130,mode='wrap'); n1/=n1.std(); n2=nd.gaussian_filter1d(rng.standard_normal(W),45,mode='wrap'); n2/=n2.std(); top=(215+38*n1+16*n2)/M       # outline in pixels above the ground
top=np.clip(top,175/M,268/M)
for r0,n,out in((120,70,.5),(74,260,.55),(45,800,.55),(27,2100,.52),(16,4300,.50),(9.5,7000,.48)):
    r0=r0/M*.60
    for i in range(n):
        cx=rng.uniform(0,W); h=top[int(cx)]; r=r0*rng.uniform(.6,1.35); cy=H-rng.random()**.8*max(h-r*.55+(0 if r0>110/M*.6 else 62/M),5); c=z[int(np.clip(cy,0,H-1)),int(cx)%W]
        if r0>110/M*.60: put(cx,cy,r,-r*.55+16*rng.standard_normal()/M*.3)
        elif c>-300: put(cx,cy,r,c-r*(1-out))
        elif rng.random()<.25: put(cx,cy,r,-r*.8)
z=np.where(z>-300,z,-400)
a=(z>-300).astype(np.float32); a0=a.copy(); z=np.where((z<-300)&(Y>H-np.interp(X,np.arange(W),top)*.9),nd.grey_dilation(z,size=(61,61),mode='wrap')-60,z); a=(z>-300).astype(np.float32); a[H-160:]=1; base=np.where(a>0,z,np.nan); ix=nd.distance_transform_edt(a<.5,return_distances=False,return_indices=True); zf=z[ix[0],ix[1]]
def bl(x,s): return nd.gaussian_filter(x,s,mode=('nearest','wrap'))
q1=bl(rng.standard_normal((H,W)).astype(np.float32),9); q2=bl(rng.standard_normal((H,W)).astype(np.float32),3.2); zf=zf+q1/q1.std()*3.2+q2/q2.std()*1.1; zs=bl(zf,2.3); gx=(np.roll(zs,-1,1)-np.roll(zs,1,1))/2; gy=np.gradient(zs,axis=0); nz=1/np.sqrt(1+gx*gx+gy*gy); nx=-gx*nz; ny=gy*nz   # ny up
def light(s): l=np.array([s*.62,.66,.42]); l/=np.linalg.norm(l); d=nx*l[0]+ny*l[1]+nz*l[2]; return np.clip(.30+.70*np.clip((d+.30)/1.30,0,1)**1.15,0,1)
ao=1.; 
for s,k in((4,.030),(12,.022),(34,.012)): ao=ao*np.clip(1-np.maximum(bl(zf,s)-zf,0)*k,.45,1)
# shadows that the heads throw upon each other
def shade(s):
    sh=np.ones_like(zf)
    for t in(4,8,14,22,34,50): dx=int(round(s*t*.7)); dy=int(round(t*.75)); q=np.roll(zf,-dx,1); q=np.vstack([np.repeat(q[:1],dy,0),q[:-dy]]); sh=np.minimum(sh,np.clip(1-(q-(zf+t*.55))/10.,0,1))
    return .50+.50*bl(sh,3.)
L=light(-1)*ao*shade(-1); R=light(1)*ao*shade(1); g=np.linspace(1,0,H)[:,None]**.8; L=L*(.55+.45*g)+.10*(1-g); R=R*(.55+.45*g)+.10*(1-g); hm=np.clip(bl(a0,5)*1.3-.3,0,1)*.60+.40; L=L*hm; R=R*hm; zz=zf-bl(zf,90); dep=np.clip(.5-zz/160.,0,1); al=np.clip(bl(a,4.5)*1.25-.20,0,1); L=L*.38+bl(L,5)*.62; R=R*.38+bl(R,5)*.62
im=np.dstack([L,R,dep,al]); cv2.imwrite('/home/claude/game/assets/tex/haboob.png',(np.clip(im,0,1)*255).astype(np.uint8)); print(al.mean(),L.mean(),dep.min(),dep.max())
p=(L*.8)[...,None]*np.array([.30,.50,.78])*1.3*al[...,None]+(1-al[...,None])*np.array([.85,.65,.5]); cv2.imwrite('/tmp/x.jpg',(np.clip(p,0,1)**(1/2.2)*255).astype(np.uint8))
