"""street lamps where the circuits are still dark at night: greedy choice of kerb positions, clear of trees, masts and the race line"""
import json,numpy as np,pickle,cv2,shutil,os
from scipy.spatial import cKDTree
D='/home/claude/game/data/'; m=pickle.load(open('/home/claude/gi/meta.pkl','rb')); gi=m['gi']; RES=4096;W=1100.; px=2*W/RES; lut=np.full(RES*RES,-1,np.int32); lut[gi]=np.arange(len(gi)); G=np.fromfile('/home/claude/gi/out_g.bin',np.float32).reshape(-1,5,3)[:,4].mean(1)
bk='/home/claude/build/instances_440a.json'
if not os.path.exists(bk): shutil.copy(D+'instances.json',bk)
J=json.load(open(bk)); I=J['inst']; T=json.load(open(D+'tracks.json'))
C=np.concatenate([np.array(t['c']).reshape(-1,3) for t in T.values()]); Wd=np.concatenate([np.array(t['w']) for t in T.values()]); tt=cKDTree(C[:,[0,2]])
S=pickle.load(open('/home/claude/city/stage2_base.pkl','rb'))['M']
def rast(names):
    im=np.zeros((RES,RES),np.uint8); Y=np.full((RES,RES),-99.,np.float32)
    for k,g in S.items():
        if k[0] in names:
            q=g['p'][g['i']]; z=np.round((q[:,:,[0,2]]+W)/px*16).astype(np.int32)
            for a in range(len(z)): cv2.fillConvexPoly(im,z[a],255,cv2.LINE_8,4)
            c=q.mean(1); 
    return im
road=rast({'road'}); walk=rast({'COLW'}); walk[road>0]=0; bm=m['bm']; walk[cv2.dilate(bm,np.ones((3,3),np.uint8))>0]=0
d=cv2.distanceTransform(255-road,cv2.DIST_L2,5)*px; cand=(walk>0)&(d>.55)&(d<1.35); iy,ix=np.nonzero(cand); X=(ix+.5)*px-W; Z=(iy+.5)*px-W; H=m['h'][iy,ix]; print('kerb points',len(X))
gx=cv2.Sobel(d,cv2.CV_32F,1,0,ksize=5)[iy,ix]; gz=cv2.Sobel(d,cv2.CV_32F,0,1,ksize=5)[iy,ix]; l=np.hypot(gx,gz)+1e-6; nx,nz=-gx/l,-gz/l   # towards the road
ob=[]; R={'treeA':2.6,'treeB':2.6,'treeC':3.,'palm':2.2,'pine':3.,'lamp1':9.,'lamp2':9.,'lamp3':6.,'tl_arm':2.2,'tl_pole':1.6,'bench':1.6,'hydrant':1.2,'ubox1':1.3,'ubox2':1.3,'bin':1.,'planter':1.6,'cafe':2.2}
ok=np.ones(len(X),bool); K=cKDTree(np.column_stack([X,Z]))
for k,r in R.items():
    for q in I.get(k,[]): ok[K.query_ball_point([q[0],q[2]],r)]=False
for k,v in json.load(open(D+'decor.json')).items():
    for q in v:
        if isinstance(q,list): ok[K.query_ball_point([q[0],q[2]],{'bollard':.7,'busstop':3.2,'dumpster':2.,'clocklamp':5.}.get(k,1.5))]=False
dd,j=tt.query(np.column_stack([X,Z])); ok&=(dd>Wd[j]+.75)&(dd<34); X,Z,H,nx,nz=[a[ok] for a in(X,Z,H,nx,nz)]; print('free',len(X))
# points that should be lit
P=[];
for t in T.values():
    c=np.array(t['c']).reshape(-1,3); w=np.array(t['w']); f=np.roll(c,-1,0)-np.roll(c,1,0); s=np.column_stack([-f[:,2],f[:,0]]); s/=np.linalg.norm(s,axis=1,keepdims=True)+1e-9
    for o in(-.65,0,.65): P.append(np.column_stack([c[:,0]+s[:,0]*o*w,c[:,1],c[:,2]+s[:,1]*o*w]))
P=np.concatenate(P); _,u=np.unique(np.round(P[:,[0,2]]/3).astype(int),axis=0,return_index=True); P=P[u]; q=lut[np.clip((P[:,2]+W)/px,0,RES-1).astype(int)*RES+np.clip((P[:,0]+W)/px,0,RES-1).astype(int)]; P=P[q>=0]; E=G[q[q>=0]].astype(float); tun=m['h'][np.clip((P[:,2]+W)/px,0,RES-1).astype(int),np.clip((P[:,0]+W)/px,0,RES-1).astype(int)]-P[:,1]; keep=np.abs(tun)<1.5; P,E=P[keep],E[keep]; E0=E.copy(); print('targets',len(P),'dark',(E<.055).mean())
pt=cKDTree(P[:,[0,2]]); I0=1.; LC=.72   # mean of the lamp colour
def add(k):
    x,z,y=X[k]+nx[k]*2.3,Z[k]+nz[k]*2.3,H[k]+8.40; n=np.array(pt.query_ball_point([x,z],34.)); 
    if not len(n): return n,None
    dx=x-P[n,0]; dz=z-P[n,2]; dy=y-.25-P[n,1]; d2=dx*dx+dy*dy+dz*dz; wy=np.maximum(dy/np.sqrt(d2),0); return n,I0*30*wy*wy**.55*(.35+.65*wy*wy)/(d2+2)*np.exp(-d2/900)*LC
TG=.075; sub=np.random.default_rng(0).permutation(len(X))[:6000]; A={k:add(k) for k in sub}; new=[]; blocked=np.zeros(len(X),bool); K=cKDTree(np.column_stack([X,Z]))
gain={k:(np.minimum(E[n]+e,TG)-np.minimum(E[n],TG)).sum() if e is not None else 0 for k,(n,e) in A.items()}
import heapq; Hq=[(-g,k) for k,g in gain.items()]; heapq.heapify(Hq)
while Hq and len(new)<240:
    g,k=heapq.heappop(Hq)
    if blocked[k]: continue
    n,e=A[k]; g2=(np.minimum(E[n]+e,TG)-np.minimum(E[n],TG)).sum()
    if Hq and g2<-Hq[0][0]-1e-9: heapq.heappush(Hq,(-g2,k)); continue
    if g2<.32: break
    E[n]+=e; new.append(k); blocked[K.query_ball_point([X[k],Z[k]],13.)]=True
print('new lamps',len(new),'dark now',(E<.055).mean(),'<.03',(E0<.03).mean(),(E<.03).mean())
for k in new:
    yaw=float(np.arctan2(-nx[k],-nz[k])); I['lamp1'].append([round(float(X[k]),3),round(float(H[k])-.02,3),round(float(Z[k]),3),round(yaw,3),1.0,0.0]); J['lamps'].append([round(float(X[k]+nx[k]*2.3),3),round(float(H[k])+8.40,3),round(float(Z[k]+nz[k]*2.3),3),1.0])
json.dump(J,open(D+'instances.json','w')); json.dump([[float(X[k]),float(Z[k])] for k in new],open('/tmp/newl.json','w'))
