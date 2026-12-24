import numpy as np, math, json, sys, time, pickle
from collections import defaultdict
from shapely.geometry import Polygon,Point,LineString,MultiPolygon,box as sbox
from shapely.ops import unary_union
from shapely import prepared, affinity
from scipy.interpolate import PchipInterpolator
from net import *
import net
from mesh import *
from bld import *
rng=np.random.default_rng(20261223)
N=build(); FACES=faces(N); CS=170.
chunks=defaultdict(Ctx); road=defaultdict(MB); decal=defaultdict(MB); col=MB(); ground=defaultdict(MB); inst=[]; lamps=[]
def key(x,z): return (int(math.floor(x/CS)),int(math.floor(z/CS)))
CF=.015
# ---------- expressway profiles
def exprof(e):
    ya=float(H(*N.nodes[e.a])); yb=float(H(*N.nodes[e.b])); L_=e.L
    if e.kind=='bridge': f=[0,45,.12*L_,.30*L_,.5*L_,.70*L_,.88*L_,L_-45,L_]; y=[ya,ya+.2,10,25,29,25,10,yb+.2,yb]
    else: f=[0,45,.15*L_,.33*L_,.5*L_,.67*L_,.85*L_,L_-45,L_]; y=[ya,ya+.4,31,41,44,41,31,yb+.4,yb]
    e.hprof=PchipInterpolator(f,y)
for e in N.edges:
    e.hprof=None
    if e.t=='EX': exprof(e)
def ey(e,s,u,bank=True):
    """road surface height"""
    s=np.asarray(s,float); u=np.asarray(u,float); p=e.P.at(s); v=e.P.tan(s); q=p+left(v)*u[...,None]
    if e.hprof is None: return H(q[...,0],q[...,1])-CF*np.abs(u)
    b=0
    if bank:
        t0=e.P.tan(np.clip(s-25,0,e.L)); t1=e.P.tan(np.clip(s+25,0,e.L)); k=(t0[...,0]*t1[...,1]-t0[...,1]*t1[...,0])/50.
        w=sstep(60,140,s)*(1-sstep(e.L-140,e.L-60,s)); b=np.clip(k*34,-.075,.075)*w   # k>0 : turns right (z south)
    y=e.hprof(s); f=sstep(20,70,s)*(1-sstep(e.L-70,e.L-20,s)); g=H(q[...,0],q[...,1])
    return (1-f)*g+f*y-CF*np.abs(u)+b*u
def epos(e,s,u): 
    p=e.P.at(s); v=e.P.tan(s); q=p+left(v)*np.asarray(u,float)[...,None]; return np.stack([q[...,0],ey(e,s,u),q[...,1]],-1)
def nrm_grid(P):
    du=np.gradient(P,axis=0); dv=np.gradient(P,axis=1); n=np.cross(dv,du); n/=np.linalg.norm(n,axis=-1,keepdims=True); n*=np.sign(n[...,1:2]); return n
def strip(mbf,P,UV,UV2,C,flip=False,N_=None):
    """grid (m,n,3) -> quads, routed to chunk sinks"""
    m,n=P.shape[:2]; Nn=nrm_grid(P) if N_ is None else N_
    for i in range(m-1):
        c=P[i:i+2].reshape(-1,3).mean(0); mb=mbf(c[0],c[2])
        q=np.stack([P[i,:-1],P[i,1:],P[i+1,1:],P[i+1,:-1]],1); nn=np.stack([Nn[i,:-1],Nn[i,1:],Nn[i+1,1:],Nn[i+1,:-1]],1); uv=np.stack([UV[i,:-1],UV[i,1:],UV[i+1,1:],UV[i+1,:-1]],1)
        fnm=np.cross(q[:,1]-q[:,0],q[:,3]-q[:,0])+np.cross(q[:,3]-q[:,2],q[:,1]-q[:,2]); fl=(fnm*nn.mean(1)).sum(1)<0
        if fl.any(): q[fl]=q[fl][:,::-1]; nn[fl]=nn[fl][:,::-1]; uv[fl]=uv[fl][:,::-1]
        mb.quads(q,nn,uv,UV2,C)
rmb=lambda x,z: road[key(x,z)]
amb=lambda x,z: chunks[key(x,z)].arch
COLW=MB(); COLG=MB(); COLB=MB()
class Both:
    def __init__(s,x,z): s.a=amb(x,z)
    def quads(s,*k): s.a[0].quads(*k); s.a[1].quads(*k); COLW.quads(*k)
gmb=lambda x,z: Both(x,z)
class Vis:
    def __init__(s,x,z): s.a=amb(x,z)
    def quads(s,*k): s.a[0].quads(*k); s.a[1].quads(*k)
vmb=lambda x,z: Vis(x,z)
def us(t):
    hw=T[t]['hw']; return {'AV':[-13,-12.6,-9.1,-5.3,-1.6,1.6,5.3,9.1,12.6,13],'CO':[-13,-12.6,-9.1,-5.3,-1.6,1.6,5.3,9.1,12.6,13],'ST':[-9.1,-8.7,-6.7,-3.4,0,3.4,6.7,8.7,9.1],'LN':[-6.6,-6.2,-4,0,4,6.2,6.6],'EX':[-13.6,-11.6,-7.9,-4.2,-.5,.5,4.2,7.9,11.6,13.6]}[t]
def road_uv2(t): return [T[t]['id'],T[t]['hw']]
# ---------- roads
for e in N.edges:
    s=np.linspace(e.trA,e.L-e.trB,max(2,int((e.L-e.trA-e.trB)/4)+1)); u=np.array(us(e.t))[::-1]   # from left(+) to right(-)
    Sg,Ug=np.meshgrid(s,u,indexing='ij'); P=epos(e,Sg,Ug); strip(rmb,P,np.stack([Ug,Sg],-1),road_uv2(e.t),(1,1,1,1),flip=True)
    e.S=s
# ---------- junctions
def corner_y(N,n,i,C):
    l=N.out[n]; a=l[i][1]; b=l[(i+1)%len(l)][1]; h=np.linspace(T[a.t]['hw'],T[b.t]['hw'],len(C)); y=H(C[:,0],C[:,1])-CF*h
    # match EX ends exactly
    return y
CORN={}
for n,l in N.out.items():
    ring=[];yy=[]
    for i,(ang,e,fwd,d) in enumerate(l):
        t=N.trim[(e.id,fwd)]; u=np.array(us(e.t)); 
        s=np.full(len(u),t if fwd else e.L-t); uu=u if fwd else -u     # right(-) -> left(+) seen outgoing
        p=epos(e,s,uu); ring.append(p[:, [0,2]]); yy.append(p[:,1])
        c=corner(N,n,i); cy=corner_y(N,n,i,c); cy[0]=p[-1,1]; e2=l[(i+1)%len(l)]; t2=N.trim[(e2[1].id,e2[2])]; h2=T[e2[1].t]['hw']
        q=epos(e2[1],np.array([t2 if e2[2] else e2[1].L-t2]),np.array([-h2 if e2[2] else h2])); cy[-1]=q[0,1]; CORN[(n,i)]=(c,cy)
        ring.append(c[1:-1]); yy.append(cy[1:-1])
    R=np.vstack(ring); Y=np.concatenate(yy); cen=R.mean(0); m=len(R)
    if len(l)==2: cen=N.nodes[n]
    rs=[1,.75,.5,.25]; grid=[]
    for r in rs:
        q=cen+(R-cen)*r; y=H(q[:,0],q[:,1])-(H(R[:,0],R[:,1])-Y)*r**1.5; grid.append(np.column_stack([q[:,0],y,q[:,1]]))
    mb=rmb(*cen); 
    for a,b in zip(grid[:-1],grid[1:]):
        a2=np.roll(a,-1,0); b2=np.roll(b,-1,0); Q=np.stack([a,a2,b2,b],1); 
        nn=np.cross(a2-a,b-a); nn*=np.sign(nn[:,1:2]); nn/=np.maximum(np.linalg.norm(nn,axis=1,keepdims=True),1e-9); w=np.sign(np.cross(a2-a,b-a)[:,1]).mean()
        if w<0: Q=Q[:,::-1]
        mb.quads(Q,nn,Q[...,[0,2]],[0,0],(1,1,1,1))
    a=grid[-1]; a2=np.roll(a,-1,0); c3=np.array([cen[0],H(*cen),cen[1]]); Q=np.stack([a,a2,np.broadcast_to(c3,a.shape),np.broadcast_to(c3,a.shape)],1); 
    if w<0: Q=np.stack([a2,a,np.broadcast_to(c3,a.shape),np.broadcast_to(c3,a.shape)],1)
    mb.quads(Q,[0,1,0],Q[...,[0,2]],[0,0],(1,1,1,1))
# ---------- curbs and sidewalks along faces
CB=.16
def side_strip(C,Y,sw,closed,pave,outer=False):
    """C curb polyline with road height Y, left side = sidewalk side"""
    C=np.asarray(C); m=len(C)
    if closed: t=np.roll(C,-1,0)-np.roll(C,1,0)
    else: t=np.gradient(C,axis=0)
    t/=np.maximum(np.hypot(t[:,0],t[:,1])[:,None],1e-9); n=left(t); sw=np.broadcast_to(sw,(m,)).astype(float)
    cum=np.r_[0,np.cumsum(np.hypot(*np.diff(np.vstack([C,C[:1]]) if closed else C,axis=0).T))]
    if closed: C=np.vstack([C,C[:1]]); Y=np.r_[Y,Y[0]]; n=np.vstack([n,n[:1]]); sw=np.r_[sw,sw[0]]
    v=cum[:len(C)]
    def ln(o,dy): q=C+n*np.asarray(o)[...,None] if np.ndim(o) else C+n*o; return np.stack([q[:,0],Y+dy,q[:,1]],-1)
    # curb face, bevel, curb top
    prof=[(0.,-.02),(.02,CB-.03),(.05,CB),(.32,CB+.005)]
    P=np.stack([ln(o,d) for o,d in prof],1); UV=np.stack([np.stack([v,np.full_like(v,o+d)],-1) for o,d in prof],1)
    nn=np.stack([np.stack([-n[:,0]*a,np.full(len(n),b),-n[:,1]*a],-1) for a,b in((1,.05),(.8,.6),(.3,.95),(0,1))],1)
    strip(vmb,P,UV,[L['granite'],0],(.62,.61,.6,1),flip=False,N_=nn)
    Pc=np.stack([ln(-.30,-.03),ln(.02,CB*.62),ln(.34,CB+.005)],1); strip(lambda x,z:COLW,Pc,Pc[...,[0,2]],[0,0],(1,1,1,1))
    k=[.32+(sw-.32)*f for f in(0,.35,.7,1)]; P=np.stack([ln(o,CB+.005+.018*(o-.32)) for o in k],1); UV=P[...,[0,2]]
    strip(gmb,P,UV,[pave,0],(1,1,1,1),flip=False)
    inner=C+n*sw[:,None]; iy=Y+CB+.005+.018*(sw-.32)
    if outer:
        Q=np.stack([np.stack([inner[:,0],iy,inner[:,1]],-1),np.stack([inner[:,0]+n[:,0]*.1,iy-2.5,inner[:,1]+n[:,1]*.1],-1)],1); strip(gmb,Q,np.stack([np.stack([v,0*v],-1),np.stack([v,0*v+2.5],-1)],1),[L['concrete'],0],(.7,.7,.7,1),N_=np.stack([np.stack([n[:,0],0*v,n[:,1]],-1)]*2,1))
    return inner,iy
def zone(c):
    x,z=c
    if abs(x-20)<330 and -230<z<235: return 'core'
    if x<-260 and z<-40: return 'old'
    if x>280 and z>60: return 'marina'
    if x<-280 and z>60: return 'mid'
    return 'mid'
def split(poly,target,minw,out,depth=0):
    if poly.area<target*rng.uniform(.8,1.5) or depth>9: out.append(poly); return
    r=np.array(poly.minimum_rotated_rectangle.exterior.coords)[:4]; e0=r[1]-r[0]; e1=r[2]-r[1]; l0,l1=np.hypot(*e0),np.hypot(*e1)
    if l1>l0: a=r[1]; d=e1/l1; l_=l1; n=e0/l0; wd=l0
    else: a=r[0]; d=e0/l0; l_=l0; n=e1/l1; wd=l1
    if l_<2*minw: out.append(poly); return
    f=rng.uniform(.42,.58); m=a+d*l_*f; n=n*(wd+50); big=400
    A_=Polygon([m-n*2,m+n*2,m+n*2+d*big,m-n*2+d*big]); B=Polygon([m-n*2,m+n*2,m+n*2-d*big,m-n*2-d*big])
    for q in(poly.intersection(A_),poly.intersection(B)):
        for g in(q.geoms if hasattr(q,'geoms') else [q]):
            if isinstance(g,Polygon) and g.area>20: split(g,target,minw,out,depth+1)
def simp(poly,t=.35):
    p=poly.simplify(t); c=np.array(p.exterior.coords)[:-1]; return c
PARK=None; blocks=[]; footprints=[]; bcount=0
def add_inst(t,x,y,z,yaw=0.,s=1.,extra=0.): inst.append((t,float(x),float(y),float(z),float(yaw),float(s),float(extra)))
for f in FACES:
    kinds=[q[1].t for q in f if q[0]=='edge']; pts=[];ys=[];sws=[]; runs=[]
    inner_face='EX' not in kinds
    def flush():
        global pts,ys,sws
    cur=[[],[],[]]; seq=f
    if not inner_face:
        # rotate so that we start right after an EX edge
        k=next(i for i,q in enumerate(f) if q[0]=='edge' and q[1].t=='EX'); seq=f[k+1:]+f[:k+1]
    for q in seq:
        if q[0]=='edge':
            _,e,fwd=q
            if e.t=='EX':
                if len(cur[0]): runs.append(cur); cur=[[],[],[]]
                continue
            s=e.S if fwd else e.S[::-1]; u=np.full(len(s),T[e.t]['hw']*(1 if fwd else -1)); p=epos(e,s,u); cur[0]+=list(p[:,[0,2]]); cur[1]+=list(p[:,1]); cur[2]+=[T[e.t]['sw']]*len(s)
        else:
            c,cy=CORN[(q[1],q[2])]; l=N.out[q[1]]; a=l[q[2]][1]; b=l[(q[2]+1)%len(l)][1]
            # travelling with the block on the left: arc runs from incoming edge to outgoing one -> reverse
            w=np.linspace(T[b.t]['sw'] or T[a.t]['sw'],T[a.t]['sw'] or T[b.t]['sw'],len(c)); cc=c[::-1]; yy=cy[::-1]
            cur[0]+=list(cc[1:-1]); cur[1]+=list(yy[1:-1]); cur[2]+=list(w[1:-1])
    if len(cur[0]): runs.append(cur)
    if inner_face:
        C=np.array(runs[0][0]); Y=np.array(runs[0][1]); sw=np.array(runs[0][2]); pg=Polygon(C); cen=np.array(pg.centroid.coords[0]); z=zone(cen)
        park=(0<cen[0]-20<320 and -190<cen[1]<60 and pg.area>50000)
        pave=L['pavers'] if z=='old' else (L['slab'] if z in('core','marina') else L['herring'])
        inner,iy=side_strip(C,Y,sw,True,pave); ip=Polygon(inner[:-1]).buffer(0); 
        if not isinstance(ip,Polygon): ip=max(ip.geoms,key=lambda g:g.area)
        blocks.append(dict(poly=ip,curb=C,cy=Y,cen=cen,zone=z,park=park,lvl=(inner,iy)))
    else:
        for r in runs:
            C=np.array(r[0]); Y=np.array(r[1]); coast=C[:,1].mean()>200; sw=np.array(r[2])*(1.0 if not coast else 1.0)+(5.5 if coast else 0.)
            side_strip(C,Y,sw,False,L['slab'] if coast else L['pavers'],outer=True); blocks.append(dict(outer=True,curb=C,cy=Y,sw=sw,coast=coast))
print('blocks',len(blocks),time.process_time())
exec(open('/home/claude/city/city2.py').read())
