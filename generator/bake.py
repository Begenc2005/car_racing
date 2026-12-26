import numpy as np, pickle, time, math, cv2, os, json, sys
from multiprocessing import get_context
from embreex import rtcore_scene as rtcs
from embreex.mesh_construction import TriangleMesh
S=pickle.load(open('stage1.pkl','rb')); M=S['M']; t0=time.time()
# occluder scene
tri=[]
for (nm,k),g in M.items():
    if nm in('arch0','glass0','road','terrain','fac'): tri.append(g['p'][g['i']])
T=np.concatenate(tri).astype(np.float32); print('occluder tris',len(T)); scene=rtcs.EmbreeScene(); TriangleMesh(scene,T)
def basis(n):
    a=np.where(np.abs(n[:,0:1])>.7,np.array([[0,1.,0]]),np.array([[1.,0,0]])); u=np.cross(n,a); u/=np.linalg.norm(u,axis=1,keepdims=True); return u,np.cross(n,u)
R=24
def ao(args):
    P,Nn,maxd,seed=args; r=np.random.default_rng(seed); K=len(P); u,v=basis(Nn); acc=np.zeros(K,np.float32)
    ph=r.random(K)*6.283; 
    for i in range(R):
        x=(i+.5)/R; ct=math.sqrt(1-x); st=math.sqrt(x); a=ph+i*2.39996
        d=(u*(np.cos(a)*st)[:,None]+v*(np.sin(a)*st)[:,None]+Nn*ct).astype(np.float32)
        o=(P+Nn*.04+d*.03).astype(np.float32); h=scene.run(o,d,query='DISTANCE'); h=np.where(h>1e30,maxd,h); acc+=np.clip(h/maxd,0,1)**.7
    return acc/R
def bake(P,Nn,maxd):
    q=np.round(np.column_stack([P*20,Nn*4])).astype(np.int32); _,ix,inv=np.unique(q,axis=0,return_index=True,return_inverse=True); inv=inv.ravel()
    Pu,Nu=P[ix],Nn[ix]; Nu=Nu/np.maximum(np.linalg.norm(Nu,axis=1,keepdims=True),1e-6); ch=np.array_split(np.arange(len(Pu)),max(1,len(Pu)//40000))
    with get_context('fork').Pool(2) as p: r=p.map(ao,[(Pu[c],Nu[c],maxd,i) for i,c in enumerate(ch)])
    return np.concatenate(r)[inv],len(Pu)
tot=0
for kind,maxd in(('arch0',28.),('glass0',28.),('arch1',28.),('glass1',28.),('road',30.),('fac',40.)):
    ks=[k for k in M if k[0]==kind]; 
    if not ks: continue
    P=np.concatenate([M[k]['p'] for k in ks]); Nn=np.concatenate([M[k]['n'] for k in ks]); a,n=bake(P,Nn,maxd); tot+=n; o=0
    for k in ks: l=len(M[k]['p']); M[k]['c']=M[k]['c'].copy(); M[k]['c'][:,3]=a[o:o+l]; o+=l
    print(kind,len(P),'unique',n,'ao mean %.2f'%a.mean(),'t %.0f'%(time.time()-t0),flush=True)
# top-down maps
RES=1024; W=1100.
xs=(np.arange(RES)+.5)/RES*2*W-W; X_,Z_=np.meshgrid(xs,xs); Pd=np.column_stack([X_.ravel(),np.full(RES*RES,150.),Z_.ravel()]).astype(np.float32)
gt=[]
for (nm,k),g in M.items():
    if nm in('road','terrain','COLW','COLG'): gt.append(g['p'][g['i']])
gs=rtcs.EmbreeScene(); TriangleMesh(gs,np.concatenate(gt).astype(np.float32)); h=gs.run(Pd,np.tile(np.array([[0,-1,0]],np.float32),(len(Pd),1)),query='DISTANCE'); gy=np.where(h>1e30,0,150-h); 
Pg=np.column_stack([Pd[:,0],gy+.4,Pd[:,2]]); up=np.tile([[0,1.,0]],(len(Pg),1)); ch=np.array_split(np.arange(len(Pg)),30)
with get_context('fork').Pool(2) as p: A=np.concatenate(p.map(ao,[(Pg[c],up[c],45.,i) for i,c in enumerate(ch)])).reshape(RES,RES)
inside=gs is None
# lamps
G=np.zeros((RES,RES),np.float32); gyy=gy.reshape(RES,RES)
for x,y,z,I in S['lamps']:
    cx,cz=(x+W)/(2*W)*RES,(z+W)/(2*W)*RES; r=16; x0,x1=int(max(0,cx-r)),int(min(RES,cx+r)); z0,z1=int(max(0,cz-r)),int(min(RES,cz+r))
    if x1<=x0 or z1<=z0: continue
    xx,zz=np.meshgrid(xs[x0:x1],xs[z0:z1]); hh=np.clip(y-gyy[z0:z1,x0:x1],2.5,14); d2=(xx-x)**2+(zz-z)**2; e=I*hh/(d2+hh*hh)**1.5*62*np.exp(-d2/500); G[z0:z1,x0:x1]+=e
A=cv2.GaussianBlur(A,(0,0),.7); print('lamp max',G.max(),np.percentile(G[G>0],[50,90,99]))
cv2.imwrite('/home/claude/game/assets/tex/groundmap.png',np.dstack([np.clip((gyy+10)/80,0,1)*255,np.clip(G/2.0,0,1)**.5*255,np.clip(A,0,1)*255])[...,::-1].astype(np.uint8)); print('maps t %.0f'%(time.time()-t0))
pickle.dump(S,open('stage2.pkl','wb'))
