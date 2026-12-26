"""merged CAD body -> visible faces only, turned outwards, sorted into materials"""
import numpy as np,trimesh,sys
z=np.load('/home/claude/build/lmp/seg.npz'); v,f,l=z['v'],z['f'],z['l']; comp=np.load('/home/claude/build/lmp/comp.npy')
m=trimesh.Trimesh(v,f,process=False); from trimesh.ray.ray_pyembree import RayMeshIntersector as RI
R=RI(m); n=m.face_normals; c=m.triangles_center; N=len(f); rng=np.random.default_rng(3)
# ground plane stops the rays that leave through the floor
def vis(sign,K=28):
    out=np.zeros(N)
    for k in range(K):
        u=rng.normal(size=(N,3)); u/=np.linalg.norm(u,axis=1)[:,None]; d=u+n*sign; d/=np.linalg.norm(d,axis=1)[:,None]+1e-9   # cosine weighted
        tri=v[f]; w=rng.dirichlet((1,1,1),N); p=(tri*w[...,None]).sum(1)+n*sign*4e-4
        h=R.intersects_any(p,d); up=d[:,1]>-.35; out+=(~h)&up
    return out/K
import os
P='/home/claude/build/lmp/vis.npz'
if os.path.exists(P): q=np.load(P); a,b=q['a'],q['b']
else: a=vis(1); b=vis(-1); np.savez(P,a=a,b=b)
from scipy.spatial import cKDTree
ad=m.face_adjacency; ms=np.maximum(a,b); keep=ms>=2/28
rs=np.bincount(l,m.area_faces*(b-a)); flip=rs[l]>0                                     # one side per smooth surface, not per triangle
T=cKDTree(c[keep]); d,i=T.query(c,k=6); ln=l[keep]; keep|=((d<.03)&(ln[np.minimum(i,len(ln)-1)]==l[:,None])).any(1)   # a margin around everything that is seen, so that edges stay clean
for _ in range(2): k2=keep.copy(); k2[ad[keep[ad[:,0]],1]]=1; k2[ad[keep[ad[:,1]],0]]=1; keep=k2
PAINT={0,3,4,7,8,14,23,24}; GLASS={2}; MATTE={1,5,6,9,10,12,13,15,16,18,19,20,21,22,25,28,29,30,31,32,33,36,37,38,39,40,45,61,66,71,88,106,115,116,122}
mt=np.full(N,'gloss_black',dtype=object); lab=lambda S: np.isin(l,list(S))
mt[lab(MATTE)]='matte_black'; mt[lab(PAINT)]='paint'; mt[lab(GLASS)]='glass_dark'
L=lambda S: np.isin(comp,list(S))
# slivers between the big surfaces take the material of the neighbour they share the longest edge with
rar=np.bincount(l,m.area_faces); ex=np.zeros(len(rar),bool); ex[list(PAINT|GLASS|MATTE)]=1; big=ex|(rar>.0026); mats=['paint','glass_dark','matte_black','gloss_black']; rm=np.full(len(rar),3); rm[list(PAINT)]=0; rm[list(GLASS)]=1; rm[list(MATTE)]=2
la,lb=l[ad[:,0]],l[ad[:,1]]; el=np.linalg.norm(v[m.face_adjacency_edges[:,0]]-v[m.face_adjacency_edges[:,1]],axis=1); done=big.copy()
for it in range(30):
    x=np.concatenate([la,lb]); y=np.concatenate([lb,la]); w=np.concatenate([el,el]); s=(~done[x])&done[y]
    if not s.any(): break
    G=np.zeros((len(rar),4)); np.add.at(G,(x[s],rm[y[s]]),w[s]); h=G.sum(1)>0; rm[h]=G[h].argmax(1); done|=h
sm=~big; mt[sm[l]]=np.array(mats,dtype=object)[rm[l[sm[l]]]]; print('slivers',int(sm[l].sum()))
mt[L({20,23,31,32,41,42,43,44,45,46,47,48,49,52})]='lamp_head'; mt[L({34})]='lamp_tail'; mt[L({11,12})]='chrome_dark'; mt[L({7,8,9,10})]='gloss_black'
ring=comp==33; 
def both(S):     # the same surfaces on the other side of the car
    A=lab(S); sm=trimesh.Trimesh(v,f[A],process=False); P,fi=trimesh.sample.sample_surface(sm,120000,seed=1); nr=sm.face_normals[fi]; T=cKDTree(P*[-1,1,1]); d,i=T.query(c); B=(d<.007)&(np.abs((n*(nr[i]*[-1,1,1])).sum(1))>.9); B&=c[:,0]<0; print('mirror area',m.area_faces[A].sum(),m.area_faces[B].sum()); return A|B
cover=both({49,109,132,133}); mt[cover]='gloss_black'
hl=L({20,23,31,32,41,42,43,44,45,46,47,48}); mt[hl]='none'; hd=L({11,12}); mt[hd]='none'; force=L({33}); LM=set(np.where(np.isin(mt,['none']))[0]); inner=lab({13,12,56,60,61,52,25,15}); mt[inner&~cover]='gloss_black'
tb=lab({72,113,114}); mt[tb]='lamp_case'; print('tail panel',v[f[lab({72})].ravel()].min(0),v[f[lab({72})].ravel()].max(0))
t=cKDTree(c[ring]*[-1,1,1]); d,_=t.query(c[c[:,0]<0]); I=np.where(c[:,0]<0)[0][d<.004]; mt[ring]='lamp_tail'; mt[I]='lamp_tail'; print('ring',ring.sum(),len(I))
for q in np.unique(comp[force]):     # closed lamp parts: outwards by volume
    s=comp==q; vol=(np.cross(v[f[s,0]],v[f[s,1]])*v[f[s,2]]).sum()/6; flip[s]=vol<0
keep|=force; keep&=(mt!='none'); tl=(mt=='lamp_tail')&~force; flip[tl]=(b>a)[tl]
F=f.copy(); F[flip]=F[flip][:,::-1]
# linings that lie right under a painted panel: move them 1 cm away, or the reduced meshes would cut through each other
pm=(mt=='paint')&keep; sn=np.where(flip[:,None],-n,n); PS=trimesh.Trimesh(v,F[pm],process=False); P,fi=trimesh.sample.sample_surface(PS,900000,seed=4); pn=PS.face_normals[fi]; TP=cKDTree(P)
o=np.where(keep&np.isin(mt,['gloss_black','matte_black']))[0]; ctr=(v[f[o]]).mean(1); d,i=TP.query(ctr); mid=np.stack([(v[f[o,a]]+v[f[o,b_]])/2 for a,b_ in((0,1),(1,2),(2,0))]); dm=np.max([TP.query(q)[0] for q in mid],0)
side=((ctr-P[i])*pn[i]).sum(1); s=(d<.009)&(dm<.012)&(np.abs((n[o]*pn[i]).sum(1))>.85)&(side<.0005); S=o[s]; print('linings',len(S),float(m.area_faces[S].sum()))
vv=np.unique(f[S]); oth=np.ones(N,bool); oth[S]=0; oth&=keep&(mt!='paint'); d,i=TP.query(v[vv]); v=v.copy(); 
nv=v[vv]-pn[i]*.010; new=np.arange(len(vv))+len(v); mp=np.arange(len(v)+len(vv)); mp[vv]=new; v=np.concatenate([v,nv]); f=f.copy(); f[S]=mp[f[S]]; F[S]=mp[F[S]]
sc=trimesh.Scene()
from scipy.ndimage import gaussian_filter1d
gf1=lambda P: gaussian_filter1d(P,1.2,axis=0,mode='nearest')
def add(name,mat,V,Fq):
    g=trimesh.Trimesh(V,Fq,process=False); g.visual=trimesh.visual.TextureVisuals(material=trimesh.visual.material.PBRMaterial(name='x_'+mat)); sc.add_geometry(g,node_name=name,geom_name=name)
def tube(name,mat,P,r,k=8,close=False):
    P=np.asarray(P,float); N=len(P); T=np.gradient(P,axis=0) if not close else np.roll(P,-1,0)-np.roll(P,1,0); T/=np.linalg.norm(T,axis=1)[:,None]; U=np.cross(T,[0,.2,1.]); U/=np.linalg.norm(U,axis=1)[:,None]; W=np.cross(T,U); an=np.arange(k)*2*np.pi/k
    V=(P[:,None]+U[:,None]*np.cos(an)[None,:,None]*r+W[:,None]*np.sin(an)[None,:,None]*r).reshape(-1,3); Q=[]
    for i in range(N if close else N-1):
        for j in range(k): a=i*k+j; b=i*k+(j+1)%k; c2=((i+1)%N)*k+j; d2=((i+1)%N)*k+(j+1)%k; Q+=[[a,b,d2],[a,d2,c2]]
    g=trimesh.Trimesh(V,Q,process=False)
    if g.volume<0: Q=np.array(Q)[:,::-1]
    add(name,mat,V,Q)
# head lamps: the recess is part of the body, three projector units stand in it, one above the other
for sx,nm in((1,'R'),(-1,'L')):
    fn=np.array([-.05*sx,.10,1.]); fn/=np.linalg.norm(fn); e1=np.cross([0,1,0],fn); e1/=np.linalg.norm(e1); e2=np.cross(fn,e1); an=np.arange(40)*2*np.pi/40
    for k,(yy,rr) in enumerate(((.338,.027),(.268,.026),(.202,.022))):
        X=np.linspace(.60,.82,111)*sx; loc,ri,ti=R.intersects_location(np.stack([X,np.full(111,yy),np.full(111,3.)],1),np.tile([0,0,-1.],(111,1)),multiple_hits=False); h=cover[ti]&(loc[:,2]>1.55)
        if h.sum()<4: print('no recess at',nm,yy,int(h.sum())); continue
        xs=np.abs(loc[h,0]); zf=np.interp(np.median(xs),np.sort(np.abs(loc[~h,0])),loc[~h,2][np.argsort(np.abs(loc[~h,0]))]) if (~h).any() else 1.8; cx=(xs.min()+xs.max())/2; rr=min(rr,(xs.max()-xs.min())/2*.80); zb=np.median(loc[h,2]); o=np.array([cx*sx,yy,max(zb+.02,zf-.075)]); print('unit',nm,k,o.round(3),'width',(xs.max()-xs.min()).round(3),'back',zb.round(3),'front',float(zf),'r',round(rr,3))
        ring=lambda r,d: o+fn*d+(np.cos(an)[:,None]*e1+np.sin(an)[:,None]*e2)*r
        def loft(name,mat,R0):
            V3=np.concatenate(R0); Z3=[]; K3=len(R0)
            for i in range(K3-1):
                for j in range(40): a0=i*40+j; b0=i*40+(j+1)%40; Z3+=[[a0,b0,b0+40],[a0,b0+40,a0+40]]
            Z3=np.array(Z3); g=trimesh.Trimesh(V3,Z3,process=False)
            if (g.face_normals[-80:]@fn).mean()<0: Z3=Z3[:,::-1]
            add(name,mat,V3,Z3)
        loft('Proj%s%d'%(nm,k),'chrome',[ring(rr*1.25,-.06),ring(rr*1.25,.004),ring(rr*1.18,.008),ring(rr*1.08,.002),ring(rr*1.0,-.012)]); loft('ProjL%s%d'%(nm,k),'lamp_head',[ring(rr*1.0,-.010),ring(rr*.80,-.003),ring(rr*.45,.002),ring(rr*.02,.004)])
for sx,q in((1,12),(-1,11)):      # day-running line on the rim of the recess
    vv=v[np.unique(f[comp==q])]; o=np.argsort(vv[:,2]); vv=vv[o]; B=np.array_split(vv,26); P=np.array([x.mean(0) for x in B]); P=gf1(P); print('drl',sx,P[0].round(3),P[-1].round(3)); 0 and tube('Drl%d'%(sx>0),'lamp_head',P+np.array([-.004*sx,.005,.007]),.0042,6)
V=np.array([[-.60,.395,-1.93],[.60,.395,-1.93],[.60,.30,-.2],[-.60,.30,-.2]]); add('UnderPlate','matte_black',V,np.array([[0,1,2],[0,2,3]]) if np.cross(V[1]-V[0],V[2]-V[0])[1]<0 else np.array([[0,2,1],[0,3,2]]))
# light bar along the trailing edge of the tail
X=np.linspace(-.56,.56,113); Y=np.linspace(.425,.56,46); o=np.stack([np.repeat(X,46),np.tile(Y,113),np.full(113*46,-3.)],1); loc,ri,_=R.intersects_location(o,np.tile([0,0,1.],(len(o),1)),multiple_hits=False); Z=np.full(len(o),9.); Z[ri]=loc[:,2]; Z=Z.reshape(113,46); Z[Z>-1.95]=9; j=Z.argmin(1); print('edge',Y[j].min(),Y[j].max(),Z.min(1).min(),Z.min(1).max())
from scipy.ndimage import gaussian_filter1d as gf
zz=Z.min(1); g=(zz<-1.9)&(np.abs(X)>.10); py=np.polyfit(np.abs(X[g]),Y[j][g],2); pz=np.polyfit(np.abs(X[g]),zz[g],3); print('bar',py,pz,np.abs(np.polyval(py,np.abs(X[g]))-Y[j][g]).max())
for sx in(-1,1): xs=np.linspace(.085,.555,40); tube('TailBar%d'%(sx>0),'lamp_tail',np.stack([xs*sx,np.polyval(py,xs)-.006,np.polyval(pz,xs)-.004],1),.0075)
for q in sorted(set(mt)):
    s=(mt==q)&keep; g=trimesh.Trimesh(v,F[s],process=False); g.remove_unreferenced_vertices(); g.visual=trimesh.visual.TextureVisuals(material=trimesh.visual.material.PBRMaterial(name='x_'+q)); sc.add_geometry(g,node_name='L_'+q,geom_name='L_'+q); print(q,int(s.sum()),round(float(m.area_faces[s].sum()),2))
sc.export('/home/claude/assets/raw/new/lmp.glb'); print('kept',int(keep.sum()),'of',N)
import sys; sys.path.insert(0,'/tmp')
try:
    from ras import *; import ras
    C={'chrome':(255,255,255),'glass_clear':(255,180,60),'lamp_case':(40,40,120),'paint':(60,60,220),'glass_dark':(120,90,40),'matte_black':(70,70,70),'gloss_black':(140,140,140),'lamp_head':(255,255,120),'lamp_tail':(60,60,255),'none':(0,0,0)}; K=sorted(C); ras.col=lambda i:C[K[i]]; lb=np.array([K.index(x) for x in mt])[keep]; ff=f[keep]
    A=[shot(v,ff,lb,iso(35,25),1000,620,230,cull=False,number=False)[0],shot(v,ff,lb,iso(145,18),1000,620,230,cull=False,number=False)[0],shot(v,ff,lb,iso(180,8),1000,620,300,cull=False,number=False)[0],shot(v,ff,lb,iso(0,8),1000,620,300,cull=False,number=False)[0]]
    cv2.imwrite('/tmp/l.jpg',np.vstack([np.hstack(A[:2]),np.hstack(A[2:])]))
except ImportError: pass
