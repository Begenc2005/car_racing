# woods and scrub on the hills around the city (always seen from a distance), dune plants and beach furniture on the sand
import pickle,json,numpy as np
from embreex import rtcore_scene as rtcs
from embreex.mesh_construction import TriangleMesh
rng=np.random.default_rng(77); S=pickle.load(open('stage2.pkl','rb')); M=S['M']; T=[M[k] for k in M if k[0]=='terrain']
P=np.concatenate([g['p'][g['i']] for g in T]).astype(np.float32); C=np.concatenate([g['c'][g['i']] for g in T]); Nn=np.concatenate([g['n'][g['i']] for g in T])
sc=rtcs.EmbreeScene(); TriangleMesh(sc,P)
R=np.concatenate([M[k]['p'][M[k]['i']].mean(1) for k in M if k[0]=='road']); 
from scipy.spatial import cKDTree
rt=cKDTree(R[:,[0,2]])
def ground(x,z):
    o=np.column_stack([x,np.full(len(x),900.),z]).astype(np.float32); d=np.tile(np.array([[0,-1,0]],np.float32),(len(x),1)); q=sc.run(o,d,output=1); t=q['primID']; h=900-q['tfar']; ok=t>=0; c=np.zeros((len(x),4)); c[ok]=C[t[ok]].mean(1); return np.where(ok,h,-999),c,ok
def vn(x,z,s,seed):
    r=np.random.default_rng(seed); g=r.random((256,256)); x,z=x/s+500,z/s+500; i=np.floor(x).astype(int); j=np.floor(z).astype(int); f=x-i; e=z-j; f=f*f*(3-2*f); e=e*e*(3-2*e); G=lambda a,b:g[a%256,b%256]
    return (G(i,j)*(1-f)+G(i+1,j)*f)*(1-e)+(G(i,j+1)*(1-f)+G(i+1,j+1)*f)*e
out={'treeA':[],'treeB':[],'treeC':[],'pine':[]}; n=60000; x=rng.uniform(-2450,2450,n); z=rng.uniform(-2500,440,n); y,c,ok=ground(x,z); d=rt.query(np.column_stack([x,z]))[0]
wood=vn(x,z,170,1)*.55+vn(x,z,62,2)*.45; rock=c[:,0]; sand=c[:,1]; city=(np.abs(x)<590)&(z>-600)&(z<420); near=np.maximum(np.abs(x)-1100,0)+np.maximum(-z-1100,0)
p=np.clip((wood-.44)*5,0,1)*np.exp(-near/900)*(1-np.clip(rock*1.5-.15,0,.93))*(sand<.12)*ok*(~city)*(y>2.4)*(d>26); k=rng.random(n)<p*.62
for X,Y,Z,w,r in zip(x[k],y[k],z[k],wood[k],rock[k]):
    t='pine' if (r>.25 or Y>95) and rng.random()<.8 else ['treeA','treeB','treeC'][int(rng.choice(3,p=[.36,.36,.28]))]; s=rng.uniform(.55,1.25)*(1.1 if t=='pine' else 1.0); out[t].append([round(float(X),1),round(float(Y)-.15,2),round(float(Z),1),round(float(rng.uniform(0,6.28)),2),round(float(s),2)])
print({a:len(b) for a,b in out.items()})
# --- the beaches on both sides of the city
bx=[];n=200000; x=np.concatenate([rng.uniform(575,1000,n),rng.uniform(-1000,-535,n)]); z=rng.uniform(80,440,2*n); y,c,ok=ground(x,z); d=rt.query(np.column_stack([x,z]))[0]; sand=c[:,1]; g=ok&(d>9)&(sand>.18)
water=.30; dune=g&(y>1.25); clump=vn(x,z,14,5)*.6+vn(x,z,5,6)*.4
tuft=[]; pick=dune&(rng.random(2*n)<np.clip((clump-.50)*4,0,1)*.10)
for X,Y,Z in zip(x[pick],y[pick],z[pick]): tuft.append([round(float(X),2),round(float(Y)-.03,2),round(float(Z),2),round(float(rng.uniform(0,6.28)),2),round(float(rng.uniform(.6,1.5)),2)])
bush=[]; pick=dune&(d>14)&(rng.random(2*n)<np.clip((clump-.58)*4,0,1)*.0040)
for X,Y,Z in zip(x[pick],y[pick],z[pick]): bush.append([round(float(X),2),round(float(Y)-.5,2),round(float(Z),2),round(float(rng.uniform(0,6.28)),2),round(float(rng.uniform(.16,.34)),2)])
palms=[]; cand=np.where(dune&(d>13)&(d<80))[0]; rng.shuffle(cand)
for i in cand:
    if len(palms)>=64: break
    if clump[i]<.5: continue
    q=np.array([x[i],z[i]])
    if all((q[0]-a[0])**2+(q[1]-a[2])**2>rng.uniform(9,16)**2 for a in palms): palms.append([round(float(x[i]),2),round(float(y[i])-.1,2),round(float(z[i]),2),round(float(rng.uniform(0,6.28)),2),round(float(rng.uniform(.75,1.25)),2)])
# loungers in rows along the water line
bx=[]; hh,_,_=ground(np.array([600.]),np.array([300.])); 
for sd in(1,-1):
    for u in np.arange(0,330,6.2):
        for row in range(2):
            X=(618+u) if sd>0 else (-575-u)
            zs=np.arange(100,440,1.0); yy,cc,oo=ground(np.full(len(zs),X),zs); w=np.where(oo&(yy>.9)&(cc[:,1]>.3))[0]
            if len(w)==0: continue
            Z=zs[w[-1]]-6-row*5.5
            if rng.random()<.25: continue
            yy,cc,oo=ground(np.array([X]),np.array([Z])); 
            if rt.query([X,Z])[0]<12 or cc[0,1]<.3: continue
            bx.append([round(float(X+rng.uniform(-.5,.5)),2),round(float(yy[0]),3),round(float(Z+rng.uniform(-.5,.5)),2),round(float(3.14159+rng.uniform(-.3,.3)),2),1.0])
print('tuft',len(tuft),'bush',len(bush),'palm',len(palms),'beach',len(bx)); json.dump({'far':out,'tuft':tuft,'bush':bush,'palm':palms,'beach':bx},open('/home/claude/game/data/wild.json','w'),separators=(',',':'))
