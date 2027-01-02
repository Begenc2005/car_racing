# road surfaces, junction plates, bridges, tunnels, barriers -> one binary for Godot, plus race lines and traffic lanes
import numpy as np,pickle,json,math,triangle
from scipy.interpolate import CubicSpline
from scipy.ndimage import gaussian_filter1d,map_coordinates,label
from scipy.spatial import cKDTree
from shapely.geometry import LineString,Polygon,Point,MultiPolygon
from shapely.ops import unary_union
import shapely
d=pickle.load(open('out/roads.pkl','rb')); X,N,ENDS=d['X'],d['N'],d['ENDS']; LAND=np.fromfile('out/land.bin',np.float32).reshape(4096,4096)
def ter(p): p=np.atleast_2d(p); return map_coordinates(LAND,[(p[:,1]+4096)/2-.5,(p[:,0]+4096)/2-.5],order=1,mode='nearest')
TY=dict(H=0,B=1,K=1,F=1,L=1,M=2,G=3,T=3,S=3,R=4)
class Edge: pass
ED={}
NE={k:[(n,e) for n in X for e in(0,1) if ENDS[n][e]==k] for k in N}
for n,x in X.items():
    e=Edge(); e.n=n; e.c=x['c']; p,z=x['p'],x['z']; s0=np.r_[0,np.cumsum(np.hypot(*np.diff(p,axis=0).T))]; e.L=s0[-1]; step=1.5 if e.c in 'MGTS' else 3.0; m=max(int(round(e.L/step)),8); s=np.linspace(0,e.L,m+1); f=CubicSpline(s0,np.column_stack([p,z])); q=f(s); t=f(s,1)[:,:2]; t/=np.hypot(*t.T)[:,None]
    e.s=s; e.p=q[:,:2]; e.z=q[:,2]; e.t=t; e.r=np.stack([-t[:,1],t[:,0]],1); e.bank=np.interp(s,s0,x['bank']); e.k=np.interp(s,s0,x['k']); e.st=x['st'][np.clip(np.searchsorted(s0,s+1e-6)-1,0,len(s0)-1)].copy(); e.hw=np.full(m+1,x['hw']); ED[n]=e
for k,l in NE.items(): # change of width where two roads simply continue
    if len(l)==2:
        w=np.mean([ED[n].hw[0 if e==0 else -1] for n,e in l]) if False else min(ED[n].hw[0 if e==0 else -1] for n,e in l)
        for n,e in l: E_=ED[n]; dd=E_.s if e==0 else E_.L-E_.s; u=np.clip(dd/90,0,1); u=u*u*(3-2*u); E_.hw=w+(E_.hw-w)*u
def at(e,s): # position, height, tangent, right, bank, half width at distance s
    i=lambda a:np.interp(s,e.s,a); t=np.array([i(e.t[:,0]),i(e.t[:,1])]); t/=np.hypot(*t); return np.array([i(e.p[:,0]),i(e.p[:,1])]),float(i(e.z)),t,np.array([-t[1],t[0]]),float(i(e.bank)),float(i(e.hw))
TRIM={}
for k,l in NE.items():
    for n,e in l:
        if len(l)<3: TRIM[(n,e)]=0.; continue
        E_=ED[n]; best=10.
        for m,g in l:
            if m==n and g==e: continue
            G_=ED[m]; pl=G_.p[:60] if g==0 else G_.p[::-1][:60]; hw2=G_.hw[0]; ln=LineString(pl)
            for s in np.arange(6,110,1.):
                p,_,t,r,_,hw=at(E_,s if e==0 else E_.L-s); dd=min(ln.distance(Point(*(p+r*hw))),ln.distance(Point(*(p-r*hw)))); 
                if dd>hw2+1.5: break
            best=max(best,s+(7 if E_.c!='H' else 11))
        TRIM[(n,e)]=min(best,95)
def bez(p0,d0,p1,d1,n): L=np.hypot(*(p1-p0)); c=.40*L; t=np.linspace(0,1,n)[:,None]; a,b,c_,d=p0,p0+d0*c,p1-d1*c,p1; return (1-t)**3*a+3*(1-t)**2*t*b+3*(1-t)*t*t*c_+t**3*d
V={k:dict(p=[],n=[],uv=[],uv2=[],c=[],i=[],nv=0) for k in('road','conc','rail','stone','lamp','rock','wood')}
def emit(k,p,n,uv,uv2,c,idx):
    v=V[k]; p=np.asarray(p,np.float32); v['p'].append(p); v['n'].append(np.asarray(n,np.float32)); v['uv'].append(np.asarray(uv,np.float32)); v['uv2'].append(np.asarray(uv2,np.float32)); v['c'].append(np.asarray(c,np.float32)); v['i'].append(np.asarray(idx,np.int64).reshape(-1,3)+v['nv']); v['nv']+=len(p)
def grid_idx(a,b,flip=False):
    i=np.arange((a-1)*b).reshape(a-1,b)[:,:-1].ravel(); q=np.stack([i,i+b,i+1,i+1,i+b,i+b+1],1).reshape(-1,3); return q[:,::-1] if flip else q
def grid_nrm(P):
    a=np.gradient(P,axis=0); b=np.gradient(P,axis=1); n=np.cross(b,a); n/=np.maximum(np.linalg.norm(n,axis=-1,keepdims=True),1e-9); return n
RIB=[]
def ribbon(e):
    a,b=TRIM[(e.n,0)],TRIM[(e.n,1)]; s=np.r_[a,e.s[(e.s>a+.4)&(e.s<e.L-b-.4)],e.L-b]; I=lambda q:np.interp(s,e.s,q); p=np.stack([I(e.p[:,0]),I(e.p[:,1])],1); r=np.stack([I(e.r[:,0]),I(e.r[:,1])],1); r/=np.hypot(*r.T)[:,None]; z,bk,hw=I(e.z),I(e.bank),I(e.hw); st=e.st[np.clip(np.searchsorted(e.s,s),0,len(e.s)-1)]
    dj=np.minimum(s-a if len(NE[ENDS[e.n][0]])>2 else 99,e.L-b-s if len(NE[ENDS[e.n][1]])>2 else 99); cf=.017*np.clip(dj/14.,0,1)*np.clip(1-np.abs(bk)/.045,0,1)
    if e.c in 'GTS': cf=cf*1.4
    U=np.array([-9,-8,-1,-.86,-.5,0,.5,.86,1,8,9.]); rows=len(s); u=np.zeros((rows,11)); y=np.zeros((rows,11))
    for j,q in enumerate(U):
        if abs(q)<=1: u[:,j]=q*hw; y[:,j]=z-bk*u[:,j]-cf*np.abs(u[:,j])
        else:
            sg=np.sign(q); far=abs(q)>8.5; ext=(3.1 if far else 1.05); u[:,j]=sg*(hw+ext); ye=z-bk*sg*hw-cf*hw; dn=np.where(st>0,.0,.62 if far else .085); u[:,j]=np.where(st>0,sg*(hw+(.02 if far else .01)),u[:,j]); y[:,j]=ye-dn
    P=np.stack([p[:,None,0]+r[:,None,0]*u,y,p[:,None,1]+r[:,None,1]*u],-1); nr=grid_nrm(P); nr[nr[...,1]<0]*=-1; ed=hw[:,None]-np.abs(u); wear=np.clip(np.abs(I(e.k))*26,0,1); wr=gaussian_filter1d(np.maximum(wear,np.exp(-dj/25.)*.7),6)
    uv=np.stack([u,np.repeat(s[:,None],11,1)],-1); uv2=np.stack([ed,np.full(u.shape,TY[e.c]+ (0.))],-1); c=np.stack([np.repeat(wr[:,None],11,1),np.repeat((st[:,None]==1)*1.,11,1),np.repeat(np.clip(hw[:,None]/10,0,1),11,1),np.repeat((st[:,None]==2)*1.,11,1)],-1)
    emit('road',P.reshape(-1,3),nr.reshape(-1,3),uv.reshape(-1,2),uv2.reshape(-1,2),c.reshape(-1,4),grid_idx(rows,11)); e.rs,e.rp,e.rr,e.rz,e.rb,e.rh,e.rst,e.rcf=s,p,r,z,bk,hw,st,cf
CON={}
def patch(k):
    l=NE[k]
    if len(l)<3: return
    ends=[]; polys=[]
    for n,e in l:
        E_=ED[n]; T=TRIM[(n,e)]; s=np.linspace(0,T,max(int(T/2),6)); q=[at(E_,x if e==0 else E_.L-x) for x in s]; c=np.array([a[0] for a in q]); hw=q[-1][5]; polys.append(LineString(c).buffer(hw,cap_style='flat')); p,z,t,r,b,hw=q[-1]; t=t if e==0 else -t; ends.append((p,z,t,b if e==0 else -b,hw,n,e))   # t points away from the node
    for i in range(len(ends)):
        for j in range(len(ends)):
            if i==j: continue
            a,b=ends[i],ends[j]; q=bez(a[0],-a[2],b[0],b[2],24); CON[(a[5],a[6],b[5],b[6])]=q
            if i<j: polys.append(LineString(q).buffer(min(a[4],b[4]),cap_style='flat'))
    big=max(a[4] for a in ends); U=unary_union(polys+[Point(*N[k]).buffer(big*.98)]).buffer(6.5,join_style='round').buffer(-6.5,join_style='round').buffer(.02)
    # cut exactly at the road ends
    for p,z,t,b,hw,_,_ in ends:
        r=np.array([-t[1],t[0]]); far=Polygon([p+r*40,p-r*40,p-r*40+t*60,p+r*40+t*60]); near=Polygon([p+r*(hw+9),p-r*(hw+9),p-r*(hw+9)+t*30,p+r*(hw+9)+t*30]); U=U.difference(near)
    if isinstance(U,MultiPolygon): U=max(U.geoms,key=lambda g:g.area)
    U=Polygon(U.exterior).simplify(.03); out1=U.buffer(1.05,join_style='mitre',mitre_limit=2); out2=U.buffer(3.1,join_style='mitre',mitre_limit=2)
    for p,z,t,b,hw,_,_ in ends:
        r=np.array([-t[1],t[0]]); w=hw+9; near=Polygon([p+r*w,p-r*w,p-r*w+t*30,p+r*w+t*30]); out1=out1.difference(near); out2=out2.difference(near)
    out1=max(out1.geoms,key=lambda g:g.area) if isinstance(out1,MultiPolygon) else out1; out2=max(out2.geoms,key=lambda g:g.area) if isinstance(out2,MultiPolygon) else out2
    in1=U.buffer(-.9); in2=U.buffer(-2.6)
    # points: densified rings + inner grid
    pts=[];seg=[]
    def ring(g,stp,closed=True):
        if g.is_empty: return
        for h in(g.geoms if hasattr(g,'geoms') else [g]):
            c=np.array(shapely.segmentize(h.exterior,stp).coords)[:-1]; o=len(pts); pts.extend(c.tolist()); seg.extend([(o+i,o+(i+1)%len(c)) for i in range(len(c))])
    ring(out2,2.5)
    for g,sp in((out1,2.),(U,1.5)):
        # shares its end edges with out2: use only as steiner lines, slightly inset there
        c=np.array(shapely.segmentize(g.exterior,sp).coords)[:-1]; pts.extend(c.tolist())
    for g,sp in((in1,1.5),(in2,2.)):
        if not g.is_empty:
            for h in(g.geoms if hasattr(g,'geoms') else [g]): pts.extend(np.array(shapely.segmentize(h.exterior,sp).coords)[:-1].tolist())
    a,b,c,dd=in2.bounds if not in2.is_empty else U.bounds; gx,gz=np.meshgrid(np.arange(a,c,2.2),np.arange(b,dd,2.2)); gp=np.column_stack([gx.ravel(),gz.ravel()]); gp=gp[shapely.contains_xy(in2.buffer(-.8),gp[:,0],gp[:,1])]; pts.extend(gp.tolist())
    A=np.round(np.array(pts),3); A,inv=np.unique(A,axis=0,return_inverse=True); inv=np.asarray(inv).ravel(); S=inv[np.array(seg)]; S=S[S[:,0]!=S[:,1]]; tr=triangle.triangulate(dict(vertices=A,segments=S),'pQ'); P=tr['vertices']; T_=tr['triangles']
    cen=P[T_].mean(1); T_=T_[shapely.contains_xy(out2,cen[:,0],cen[:,1])]
    # height: blend of the planes of all arms
    zz=np.zeros(len(P)); ww=np.zeros(len(P))
    for n,e in l:
        E_=ED[n]; m=(E_.s if e==0 else E_.L-E_.s)<=TRIM[(n,e)]+8; q=E_.p[m]; dq,ii=cKDTree(q).query(P); lat=((P-q[ii])*E_.r[m][ii]).sum(1); al=((P-q[ii])*E_.t[m][ii]).sum(1); g=np.gradient(E_.z,E_.s)[m][ii]; hz=E_.z[m][ii]-E_.bank[m][ii]*np.clip(lat,-E_.hw[0],E_.hw[0])+g*np.clip(al,-3,3); w=1/np.maximum(np.maximum(dq-E_.hw[0]*.8,0),.25)**2.5; zz+=w*hz; ww+=w
    zz/=ww; B=U.exterior; inside=shapely.contains_xy(U,P[:,0],P[:,1]); db=shapely.distance(B,shapely.points(P)); ed=np.where(inside|(db<.02),db,-db)
    # the straight cuts are no edges: distance only to true borders
    ends_l=[LineString([p+np.array([-t[1],t[0]])*(hw+.05),p-np.array([-t[1],t[0]])*(hw+.05)]) for p,z,t,b,hw,_,_ in ends]; true=B.difference(unary_union([q.buffer(.12) for q in ends_l])); dt=shapely.distance(true,shapely.points(P)); ed=np.where(inside|(db<.02),dt,-dt)
    for p,z,t,b,hw,_,_ in ends: # exactly on a road end: same edge distance as the ribbon
        r=np.array([-t[1],t[0]]); rel=P-p; on=np.abs(rel@t)<.06; lt=np.abs(rel@r); on&=lt<hw+3.3; ed[on]=hw-lt[on]
    y=zz-np.where(ed<0,np.where(-ed<1.05,-ed/1.05*.085,.085+(-ed-1.05)/2.05*.535),0); y=np.where(ed<-3.05,zz-.62,y); P3=np.column_stack([P[:,0],y,P[:,1]]); fn=np.cross(P3[T_[:,1]]-P3[T_[:,0]],P3[T_[:,2]]-P3[T_[:,0]]); fl=fn[:,1]<0; T_[fl]=T_[fl][:,::-1]; fn[fl]*=-1; vn=np.zeros_like(P3); [np.add.at(vn,T_[:,q],fn) for q in range(3)]; vn/=np.maximum(np.linalg.norm(vn,axis=1,keepdims=True),1e-9)
    ty=max(TY[ED[n].c] for n,e in l) if all(ED[n].c in 'GTS' for n,e in l) else min(TY[ED[n].c] for n,e in l); emit('road',P3,vn,np.column_stack([np.full(len(P),99.),P[:,0]+P[:,1]]),np.column_stack([ed,np.full(len(P),float(ty))]),np.column_stack([np.full(len(P),.55),np.zeros(len(P)),np.full(len(P),.5),np.zeros(len(P))]),T_[:,[0,2,1]]); return U
