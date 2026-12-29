# woodview.py NAME... : preview of the baked game trees (near model, second model, distant picture) with sun from the right
import numpy as np,cv2,sys,math
from embreex import rtcore_scene as rtcs; from embreex.mesh_construction import TriangleMesh
O='/home/claude/build/wood/out/'; nz=lambda v:v/np.maximum(np.linalg.norm(v,axis=-1,keepdims=True),1e-9); sun=nz(np.array([.62,.62,.48]))
def tone(x): x=x*1.9; return np.clip((x*(2.51*x+.03))/(x*(2.43*x+.59)+.14),0,1)**(1/2.2)
rows=[]
for nm in sys.argv[1:]:
    at=cv2.imread(O+nm+'.png',-1); an=cv2.imread(O+nm+'_d.png'); L=(at[...,2::-1]/255.).astype('f4')**2.2; al=at[...,3]; row=[]; h=float(np.load(O+nm+'_0.npz')['p'][:,1].max())
    for lod in(0,1):
        z=np.load(O+nm+'_%d.npz'%lod); p=z['p'];I=z['i']; t=p[I]; sc=rtcs.EmbreeScene(); TriangleMesh(sc,t.reshape(-1,3).astype('f4'),np.arange(len(I)*3).reshape(-1,3).astype('i4')); W,H=560,700; f=h*.56; X,Y=np.meshgrid(((np.arange(W*2)+.5)/W/2*2-1)*f*W/H,(1-(np.arange(H*2)+.5)/H/2*2)*f); e=np.array([0,2.,h*2.2]); q=np.stack([X.ravel(),Y.ravel()+h*.5,np.zeros(X.size)],1); d=nz(q-e); o=np.tile(e,(len(d),1)); col=np.tile(np.array([.30,.42,.62])*1.1,(len(d),1)); act=np.arange(len(d))
        for it in range(16):
            r=sc.run(o[act].astype('f4'),d[act].astype('f4'),output=1); g=r['primID']; ok=g>=0; act=act[ok]
            if not len(act): break
            g=g[ok]; b=np.stack([1-r['u'][ok]-r['v'][ok],r['u'][ok],r['v'][ok]],1)[...,None]; tf=r['tfar'][ok]; ii=I[g]; uv=(z['u'][ii]*b).sum(1); c=(z['c'][ii]*b).sum(1); v=(z['v'][ii]*b).sum(1); n=nz((z['n'][ii]*b).sum(1)); lf=c[:,0]>.5; px=np.clip((uv[:,0]*4096).astype(int),0,4095); py=np.clip((uv[:,1]*4096).astype(int),0,4095); a=np.where(lf,al[py,px],255); hit=a>115; alb=np.where(lf[:,None],L[py,px],np.array([.10,.085,.065])); ta=np.where(lf,an[py//2,px//2,0]/255.,c[:,1])
            w=np.maximum(np.array([[1,0,0],[-1,0,0],[0,0,1],[0,0,-1],[0,1,0]])@sun,0)**2; sv=(v*w).sum(1)/w.sum(); nl=np.clip(.35+.65*(n@sun),0,1); tr=np.clip(d[act]@sun,0,1)**2; sh=alb*((nl*1.6+tr*lf*1.2)*sv*1.6*(.5+.5*ta))[:,None]*np.array([1.25,1.12,.95])+alb*(ta*(.4+.6*c[:,1]))[:,None]*np.array([.50,.62,.85])*1.0
            col[act[hit]]=sh[hit]; o[act[~hit]]+=d[act[~hit]]*(tf[~hit][:,None]+2e-3); act=act[~hit]
            if not len(act): break
        im=col.reshape(H,2,W,2,3).mean((1,3)); row.append((tone(im)*255).astype('u1')[...,::-1])
    for v in(0,1):
        z=np.load(O+nm+'_far%d.npz'%v); w=np.array([max(sun[0],0)**2,0,sun[1]**2,sun[2]**2,0]); sv=(z['v']*w).sum(-1)/w.sum(); nn=z['n']*2-1; nzv=np.sqrt(np.clip(1-(nn**2).sum(-1),0,1)); nl=np.clip(.35+.65*(nn[...,0]*sun[0]+nn[...,1]*sun[1]+nzv*sun[2]),0,1); sh=z['c']*(nl*1.6*sv*1.6*(.5+.5*z['ao']))[...,None]*np.array([1.25,1.12,.95])+z['c']*z['ao'][...,None]*np.array([.5,.62,.85]); im=sh*z['a'][...,None]+np.array([.30,.42,.62])*1.1*(1-z['a'][...,None]); im=(tone(im)*255).astype('u1')[...,::-1]; k=np.full((700,300,3),0,'u1'); k[:]=im[2,2]; hh=int(700*float(z['S'])/h/1.12); q=cv2.resize(im,(hh//2,hh),interpolation=cv2.INTER_AREA); q=q[-700:] if hh>700 else q; x0=max(0,(q.shape[1]-300)//2); q=q[:,x0:x0+300]; k[700-q.shape[0]:, (300-q.shape[1])//2:(300-q.shape[1])//2+q.shape[1]]=q; row.append(k)
    rows.append(np.hstack(row))
cv2.imwrite('/tmp/wv.jpg',np.vstack(rows),[1,90])
