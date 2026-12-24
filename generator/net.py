"""Meridian City: road network, junctions, blocks. Coordinates: x east, z south, y up."""
import numpy as np, math
from collections import defaultdict
X=[-600,-450,-300,-150,0,150,300,450,600]; Z=[-480,-340,-200,-60,80,220,360]
def sstep(a,b,x): t=np.clip((x-a)/(b-a),0,1); return t*t*(3-2*t)
def warp(p):
    p=np.asarray(p,float); x,z=p[...,0],p[...,1]
    return np.stack([x+30*np.sin(z/215+.6)+13*np.sin(x/130), z+34*np.sin(x/235+.3)+9*np.sin(z/110+1)],-1)
def H(x,z):
    """smooth city ground height"""
    x=np.asarray(x,float); z=np.asarray(z,float)
    k=1-sstep(-520,330,z)
    b=2.6*np.sin(x/165+1)*np.sin(z/150)*(1-sstep(250,380,z))
    old=6.5*np.exp(-((x+430)**2+(z+260)**2)/(120**2))+4.0*np.exp(-((x-420)**2+(z+300)**2)/(140**2))
    return 3.6+19*k+b+old
# type: half width, sidewalk, lanes/dir, lane width, median, parking
T={'AV':dict(hw=13.0,sw=5.6,n=3,lw=3.55,med=3.2,park=0,id=1),
   'ST':dict(hw=9.1,sw=4.4,n=2,lw=3.3,med=0,park=2.35,id=2),
   'LN':dict(hw=6.6,sw=3.6,n=1,lw=3.7,med=0,park=2.35,id=3),
   'CO':dict(hw=13.0,sw=5.6,n=3,lw=3.55,med=3.2,park=0,id=1),
   'EX':dict(hw=13.6,sw=0,n=3,lw=3.7,med=1.0,park=0,id=4)}
class Edge:
    __slots__=('a','b','t','P','L','cum','trA','trB','id','C','S','hprof','name','kind')
def resample(P,step):
    P=np.asarray(P,float); d=np.r_[0,np.cumsum(np.hypot(*np.diff(P,axis=0).T))]; n=max(2,int(round(d[-1]/step))+1); s=np.linspace(0,d[-1],n)
    return np.stack([np.interp(s,d,P[:,0]),np.interp(s,d,P[:,1])],-1),d[-1]
def catmull(pts,n=40):
    p=np.asarray(pts,float); p=np.vstack([2*p[0]-p[1],p,2*p[-1]-p[-2]]); out=[]
    for i in range(1,len(p)-2):
        t=np.linspace(0,1,n,endpoint=False)[:,None]; a,b,c,d=p[i-1],p[i],p[i+1],p[i+2]
        out.append(.5*((2*b)+(-a+c)*t+(2*a-5*b+4*c-d)*t**2+(-a+3*b-3*c+d)*t**3))
    return np.vstack(out+[p[-2][None]])
class Path:
    """arc-length parametrised polyline"""
    def __init__(s,P):
        s.P=np.asarray(P,float); d=np.diff(s.P,axis=0); s.d=np.r_[0,np.cumsum(np.hypot(d[:,0],d[:,1]))]; s.L=s.d[-1]
    def at(s,t):
        t=np.asarray(t,float); return np.stack([np.interp(t,s.d,s.P[:,0]),np.interp(t,s.d,s.P[:,1])],-1)
    def tan(s,t,e=.6):
        t=np.asarray(t,float); a=s.at(np.clip(t-e,0,s.L)); b=s.at(np.clip(t+e,0,s.L)); v=b-a; return v/np.maximum(np.hypot(v[...,0],v[...,1])[...,None],1e-9)
def left(v): return np.stack([v[...,1],-v[...,0]],-1)   # x east, z south: left of travel
class Net: pass
def build():
    N=Net(); nodes={}; 
    for i,x in enumerate(X):
        for j,z in enumerate(Z): nodes[(i,j)]=warp((x,z))
    et={}
    rowt=['AV','LN','ST','LN','AV','ST','CO']; colt=['AV','LN','ST','LN','AV','LN','ST','LN','AV']
    for i in range(9):
        for j in range(7):
            if i<8: et[((i,j),(i+1,j))]=rowt[j]
            if j<6: et[((i,j),(i,j+1))]=colt[i]
    rem=[((5,2),(5,3)),((5,3),(5,4)),((4,3),(5,3)),((5,3),(6,3)),   # central park
         ((1,5),(1,6)),((0,5),(1,5)) if False else ((1,5),(1,6)),
         ((7,0),(7,1)),((3,0),(3,1)),((3,5),(3,6)),((5,5),(5,6))]
    for r in rem: et.pop(r,None)
    raw=[]
    for (a,b),t in et.items():
        A=np.array([X[a[0]],Z[a[1]]],float); B=np.array([X[b[0]],Z[b[1]]],float)
        s=np.linspace(0,1,60)[:,None]; raw.append([a,b,t,warp(A+(B-A)*s),'city'])
    sw=nodes[(0,6)]; se=nodes[(8,6)]; nw=nodes[(0,0)]; ne=nodes[(8,0)]
    br=catmull([sw,sw+[-14,90],[-520,650],[-300,835],[0,905],[300,835],[520,650],se+[14,90],se],40)
    raw.append([(0,6),(8,6),'EX',br,'bridge'])
    hl=catmull([nw,nw+[-10,-90],[-560,-760],[-330,-900],[0,-950],[330,-900],[560,-760],ne+[10,-90],ne],40)
    raw.append([(0,0),(8,0),'EX',hl,'hill'])
    # merge degree-2 nodes of equal type
    ch=True
    while ch:
        ch=False; inc=defaultdict(list)
        for k,e in enumerate(raw): inc[e[0]].append(k); inc[e[1]].append(k)
        for n,l in inc.items():
            if len(l)==2 and raw[l[0]][2]==raw[l[1]][2]:
                e,f=raw[l[0]],raw[l[1]]; P=e[3] if e[1]==n else e[3][::-1]; a=e[0] if e[1]==n else e[1]; Q=f[3] if f[0]==n else f[3][::-1]; b=f[1] if f[0]==n else f[0]
                g=[a,b,e[2],np.vstack([P,Q[1:]]),e[4]]; raw=[r for q,r in enumerate(raw) if q not in l]+[g]; ch=True; break
    N.nodes={n:nodes[n] for n in {e[0] for e in raw}|{e[1] for e in raw}}
    N.edges=[]
    for k,(a,b,t,P,kind) in enumerate(raw):
        e=Edge(); e.a,e.b,e.t,e.kind,e.id=a,b,t,kind,k; P,_=resample(P,3.0); e.P=Path(P); e.L=e.P.L; N.edges.append(e)
    # half edges
    N.out=defaultdict(list)
    for e in N.edges:
        for n,fwd in((e.a,True),(e.b,False)):
            d=e.P.tan(6.0) if fwd else -e.P.tan(e.L-6.0); ang=math.atan2(-d[1],d[0]); N.out[n].append([ang,e,fwd,d])
    R=8.5; N.trim={}
    for n,l in N.out.items():
        l.sort(key=lambda q:q[0]); m=len(l)
        for i in range(m):
            tr=2.0
            for s in(1,-1):
                j=(i+s)%m
                if j==i: continue
                th=(l[j][0]-l[i][0])*s
                while th<=0: th+=2*math.pi
                if th>math.radians(150): continue
                h1,h2=T[l[i][1].t]['hw'],T[l[j][1].t]['hw']; tr=max(tr,(h2+h1*math.cos(th))/math.sin(th)+R)
            if m==2 : tr=max(tr,4)
            N.trim[(l[i][1].id,l[i][2])]=tr
    for e in N.edges: e.trA=N.trim[(e.id,True)]; e.trB=N.trim[(e.id,False)]
    return N
def border(e,fwd,side,s,off=0.0):
    """point on border; s measured from start in direction fwd; side +1 left of travel"""
    t=s if fwd else e.L-s; p=e.P.at(t); v=e.P.tan(t); v=v if fwd else -v
    return p+left(v)*(side*(T[e.t]['hw']+off))
def corner(N,n,i):
    """arc from left border of outgoing edge i (ccw) to right border of next ccw edge, at node n. returns pts"""
    l=N.out[n]; a=l[i]; b=l[(i+1)%len(l)]
    ta=N.trim[(a[1].id,a[2])]; tb=N.trim[(b[1].id,b[2])]
    p0=border(a[1],a[2],1,ta); p2=border(b[1],b[2],-1,tb)
    th=(b[0]-a[0])%(2*math.pi)
    if len(l)==1: th=2*math.pi
    if th>math.radians(150):
        t=np.linspace(0,1,7)[:,None]; d0=-a[3]; d2=-b[3]; k=np.hypot(*(p2-p0))/3
        return (1-t)**3*p0+3*(1-t)**2*t*(p0+d0*k)+3*(1-t)*t*t*(p2+d2*k)+t**3*p2
    # control = intersection of borders
    d0=-a[3]; d2=-b[3]; A=np.array([[d0[0],-d2[0]],[d0[1],-d2[1]]]); s=np.linalg.solve(A,p2-p0); c=p0+d0*s[0]
    t=np.linspace(0,1,9)[:,None]; w=.8
    return ((1-t)**2*p0+2*w*t*(1-t)*c+t*t*p2)/((1-t)**2+2*w*t*(1-t)+t*t)
def faces(N):
    """trace blocks; each = list of ('edge',e,fwd) / ('corner',node,i) with left side = inside"""
    used=set(); F=[]
    for e in N.edges:
        for fwd in(True,False):
            if (e.id,fwd) in used: continue
            f=[]; ce,cf=e,fwd
            while (ce.id,cf) not in used:
                used.add((ce.id,cf)); f.append(('edge',ce,cf)); n=ce.b if cf else ce.a; l=N.out[n]
                k=next(i for i,q in enumerate(l) if q[1] is ce and q[2]!=cf)
                j=(k-1)%len(l)       # next clockwise from the reverse half-edge -> left face
                f.append(('corner',n,j)); ce,cf=l[j][1],l[j][2]
            F.append(f)
    return F
if __name__=='__main__':
    import cv2
    N=build(); F=faces(N); S=1.4; O=1100
    im=np.full((int(2300*S),int(2200*S),3),245,np.uint8)
    tp=lambda P:np.round((np.asarray(P)+[1100,1100])*S*8).astype(np.int32)
    col={'AV':(60,60,220),'CO':(200,120,40),'ST':(90,90,90),'LN':(150,150,150),'EX':(40,160,40)}
    for e in N.edges:
        s=np.arange(e.trA,e.L-e.trB,3); L=border(e,True,1,s); R=border(e,True,-1,s); cv2.fillPoly(im,[tp(np.vstack([L,R[::-1]]))],col[e.t],cv2.LINE_AA,3)
    for n,l in N.out.items():
        poly=[]
        for i in range(len(l)): c=corner(N,n,i); a=l[i]; poly+=[border(a[1],a[2],-1,N.trim[(a[1].id,a[2])])[None],c]
        cv2.fillPoly(im,[tp(np.vstack(poly))],(200,200,120),cv2.LINE_AA,3)
    print('nodes',len(N.nodes),'edges',len(N.edges),'faces',len(F),'km',sum(e.L for e in N.edges)/1000,'trim max',max(N.trim.values()))
    for e in N.edges: 
        if e.t=='EX': print(e.kind,e.L)
    cv2.imwrite('/tmp/net.png',cv2.resize(im,None,fx=.42,fy=.42,interpolation=cv2.INTER_AREA))
