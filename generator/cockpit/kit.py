import numpy as np
# materials
LEATHER,SUEDE,SOFT,CARBON,BRUSHED,GLOSS,CLOTH,RUBBER,CARPET,THREAD,CHROME,SCREEN,HARD,MIRROR,WOOD,KNIT=range(16)
def unit(a): return a/np.maximum(np.linalg.norm(a,axis=-1,keepdims=True),1e-9)
def sm(a,b,x): t=np.clip((np.asarray(x,float)-a)/(b-a),0,1); return t*t*(3-2*t)
def rot(ax,an):
    ax=unit(np.array(ax,float)); K=np.array([[0,-ax[2],ax[1]],[ax[2],0,-ax[0]],[-ax[1],ax[0],0]]); return np.eye(3)+np.sin(an)*K+(1-np.cos(an))*K@K
class Mesh:
    """collects parts; one group is one node of the finished cockpit"""
    def __init__(s): s.P=[];s.N=[];s.U=[];s.C=[];s.K=[];s.T=[];s.n=0
    def add(s,p,n,t,mat,col=(1,1,1),uv=None):
        p=np.asarray(p,'f4').reshape(-1,3); n=unit(np.asarray(n,'f4').reshape(-1,3)).astype('f4'); t=np.asarray(t,'i4').reshape(-1,3); q=len(p); u=np.zeros((q,2),'f4') if uv is None else np.asarray(uv,'f4').reshape(-1,2); c=np.broadcast_to(np.asarray(col,'f4'),(q,3)).copy(); k=np.broadcast_to(np.asarray(mat,'f4'),(q,)).copy()
        # where two materials meet every triangle belongs to one of them
        d=(k[t]!=k[t[:,:1]]).any(1)|(np.abs(c[t]-c[t[:,:1]]).max((1,2))>.002)
        if d.any(): w=t[d]; bs=w.min(1); f=w.ravel(); p=np.vstack([p,p[f]]); n=np.vstack([n,n[f]]); u=np.vstack([u,u[f]]); c=np.vstack([c,np.repeat(c[bs],3,0)]); k=np.r_[k,np.repeat(k[bs],3)]; t=t.copy(); t[d]=q+np.arange(len(f)).reshape(-1,3)
        s.P.append(p);s.N.append(n);s.U.append(u);s.C.append(c);s.K.append(k);s.T.append(t+s.n);s.n+=len(p)
    def join(s,o,R=np.eye(3),t=(0,0,0)):
        if not o.P: return
        p,n,u,c,k,i=o.arr(); s.P.append((p@R.T+np.asarray(t)).astype('f4')); s.N.append((n@R.T).astype('f4')); s.U.append(u); s.C.append(c); s.K.append(k); tt=i if np.linalg.det(R)>0 else i[:,::-1]; s.T.append(tt+s.n); s.n+=len(p)
    def arr(s): return tuple(np.concatenate(x) for x in (s.P,s.N,s.U,s.C,s.K,s.T))
def tri_normals(p,t,w=None):
    f=np.cross(p[t[:,1]]-p[t[:,0]],p[t[:,2]]-p[t[:,0]]); n=np.zeros_like(p,dtype='f8')
    for q in range(3): np.add.at(n,t[:,q],f)
    return unit(n)
def grid_tris(a,b,cu=False,cv=False):
    i,j=np.meshgrid(np.arange(a if cu else a-1),np.arange(b if cv else b-1),indexing='ij'); i=i.ravel();j=j.ravel(); i2=(i+1)%a;j2=(j+1)%b; return np.concatenate([np.stack([i*b+j,i2*b+j,i2*b+j2],1),np.stack([i*b+j,i2*b+j2,i*b+j2],1)])
def grid(m,P,mat,col=(1,1,1),flip=False,cu=False,cv=False,uv=None):
    """surface through a net of points; mat and col may be given for every point"""
    a,b=P.shape[:2]; t=grid_tris(a,b,cu,cv); t=t[:,::-1] if flip else t; p=P.reshape(-1,3); n=tri_normals(p,t); 
    ma=np.broadcast_to(np.asarray(mat),(a,b)).ravel(); co=np.broadcast_to(np.asarray(col,'f4'),(a,b,3)).reshape(-1,3)
    m.add(p,n,t,ma,co,uv)
def spline(pts,n,closed=False):
    """smooth curve through points, even steps"""
    p=np.asarray(pts,float); q=np.vstack([p[-1],p,p[0],p[1]]) if closed else np.vstack([2*p[0]-p[1],p,2*p[-1]-p[-2]]); o=[]; k=len(p) if closed else len(p)-1
    for i in range(k):
        a,b,c,d=q[i],q[i+1],q[i+2],q[i+3]; t=np.linspace(0,1,24,endpoint=False)[:,None]; o.append(.5*(2*b+(c-a)*t+(2*a-5*b+4*c-d)*t*t+(3*b-a-3*c+d)*t**3))
    o=np.vstack(o+[p[:1] if closed else p[-1:]]); s=np.r_[0,np.cumsum(np.linalg.norm(np.diff(o,axis=0),axis=1))]; x=np.linspace(0,s[-1],n+1 if closed else n); r=np.stack([np.interp(x,s,o[:,i]) for i in range(p.shape[1])],1); return r[:-1] if closed else r
def frames(c,closed=False,up=None):
    """directions along a path: tangent, side, top without twist"""
    d=np.roll(c,-1,0)-np.roll(c,1,0) if closed else np.gradient(c,axis=0); d=unit(d); n=len(c); u=np.zeros_like(c); a=np.array([0,1,0.]) if up is None else np.array(up,float)
    if up is None:
        if abs(d[0]@a)>.9: a=np.array([1,0,0.])
        u[0]=unit(a-d[0]*(a@d[0]))
        for i in range(1,n): v=u[i-1]-d[i]*(u[i-1]@d[i]); u[i]=unit(v)
    else: u=unit(a-d*(d@a)[:,None])
    return d,np.cross(d,u),u
def tube(m,c,r,mat,col=(1,1,1),k=12,closed=False,up=None,sec=None,caps=True,uvs=False):
    """round or shaped section along a path; r may change along it"""
    c=np.asarray(c,float); n=len(c); d,s,u=frames(c,closed,up); r=np.broadcast_to(np.asarray(r,float),(n,)) if np.ndim(r)<2 else np.asarray(r)
    if sec is None: a=np.linspace(0,2*np.pi,k,endpoint=False); sec=np.stack([np.cos(a),np.sin(a)],1)
    k=len(sec); rr=r[:,None,None] if r.ndim==1 else r[:,None,:]; q=sec[None]*rr; P=c[:,None]+s[:,None]*q[...,:1]+u[:,None]*q[...,1:]
    grid(m,P,mat,col,cu=closed,cv=True,flip=False)
    if caps and not closed:
        for e,sg in((0,-1),(n-1,1)):
            p=np.vstack([P[e],c[e]]); t=[[i,(i+1)%k,k] for i in range(k)]; t=np.array(t); t=t if sg>0 else t[:,::-1]; m.add(p,np.broadcast_to(d[e]*sg,(k+1,3)),t,mat,col)
def rbox(m,size,r,mat,col=(1,1,1),R=np.eye(3),c=(0,0,0),seg=3,round2=None):
    """box with round edges"""
    h=np.asarray(size,float)/2; r=min(r,*(h*.999)); g=[]
    q=np.sin(np.linspace(0,np.pi/2,seg+1)); w=np.r_[-h[:,None]+r*(1-np.cos(np.linspace(0,np.pi/2,seg+1)))] if False else None
    for ax in range(3):
        for sg in(-1,1):
            u,v=(ax+1)%3,(ax+2)%3
            def line(H): a=np.linspace(0,1,seg+1); return np.r_[-H+r*a,(H-r)+r*a]
            U,W=np.meshgrid(line(h[u]),line(h[v]),indexing='ij'); p=np.zeros(U.shape+(3,)); p[...,ax]=sg*h[ax]; p[...,u]=U; p[...,v]=W; core=np.clip(p,-(h-r),h-r); n=unit(p-core); p=core+n*r; t=grid_tris(*U.shape); t=t if sg>0 else t[:,::-1]; m.add(p.reshape(-1,3)@R.T+np.asarray(c),n.reshape(-1,3)@R.T,t,mat,col)
def lathe(m,prof,mat,col=(1,1,1),R=np.eye(3),c=(0,0,0),k=40,smooth=True,uv=None):
    """turned body round the local z axis; profile = (radius, z)"""
    pr=np.asarray(prof,float); a=np.linspace(0,2*np.pi,k,endpoint=False); mt=np.broadcast_to(np.asarray(mat),(len(pr),)); cl=np.broadcast_to(np.asarray(col,'f4'),(len(pr),3))
    if smooth: P=np.stack([pr[:,None,0]*np.cos(a),pr[:,None,0]*np.sin(a),np.broadcast_to(pr[:,None,1],(len(pr),k))],-1); M=Mesh(); q=np.roll(pr,-1,0); grid(M,P,mt[:,None],cl[:,None],cv=True,flip=bool((pr[:,0]*q[:,1]-q[:,0]*pr[:,1]).sum()>0)); m.join(M,R,c)
    else:
        for i in range(len(pr)-1): lathe(m,pr[i:i+2],mt[i],cl[i],R,c,k)
def disc(m,r,R,c,mat,col=(1,1,1),k=48,rect=(0,0,1,1)):
    a=np.linspace(0,2*np.pi,k,endpoint=False); p=np.vstack([[0,0,0],np.stack([np.cos(a)*r,np.sin(a)*r,0*a],1)]); t=np.array([[0,i+1,(i+1)%k+1] for i in range(k)]); uv=np.stack([.5+.5*p[:,0]/r,.5-.5*p[:,1]/r],1)*np.array(rect[2:])+np.array(rect[:2]); m.add(p@R.T+np.asarray(c),np.broadcast_to(R[:,2],p.shape),t,mat,col,uv)
def plate(m,w,h,r,R,c,mat,col=(1,1,1),rect=None,k=6,curve=0.):
    """flat rounded rectangle facing local +z, with picture coordinates; curve bends it round the local y axis"""
    a=np.concatenate([np.linspace(q*np.pi/2,(q+1)*np.pi/2,k) for q in range(4)]); sx=np.repeat([1,-1,-1,1],k); sy=np.repeat([1,1,-1,-1],k); e=np.stack([sx*(w/2-r)+np.cos(a)*r,sy*(h/2-r)+np.sin(a)*r],1); n=18 if curve else 1; 
    if curve:
        x=np.linspace(-w/2,w/2,40); hh=np.where(np.abs(x)>w/2-r,h/2-r+np.sqrt(np.maximum(r*r-(np.abs(x)-(w/2-r))**2,0)),h/2); Y=np.linspace(-1,1,7)[None]*hh[:,None]; X=np.broadcast_to(x[:,None],Y.shape); P=np.stack([X,Y,curve*(X/(w/2))**2],-1); uv=np.stack([X/w+.5,.5-Y/h],-1).reshape(-1,2); uv=uv if rect is None else uv*np.array(rect[2:])+np.array(rect[:2]); M=Mesh(); grid(M,P,mat,col,uv=uv); m.join(M,R,c); return
    p=np.vstack([[0,0],e]); t=np.array([[0,i+1,(i+1)%len(e)+1] for i in range(len(e))]); uv=np.stack([p[:,0]/w+.5,.5-p[:,1]/h],1); uv=uv if rect is None else uv*np.array(rect[2:])+np.array(rect[:2]); p3=np.c_[p,np.zeros(len(p))]; m.add(p3@R.T+np.asarray(c),np.broadcast_to(R[:,2],p3.shape),t,mat,col,uv)
def stitch(m,c,nrm,col,step=.0072,ln=.0046,r=.00062,lift=.0003,twin=0.):
    """a seam: short threads along a path that lies on a surface"""
    c=np.asarray(c,float); nrm=np.broadcast_to(np.asarray(nrm,float),c.shape); s=np.r_[0,np.cumsum(np.linalg.norm(np.diff(c,axis=0),axis=1))]; n=int(s[-1]/step)
    if n<2: return
    x=(np.arange(n)+.5)*step; p=np.stack([np.interp(x,s,c[:,i]) for i in range(3)],1); d=unit(np.stack([np.interp(x+.002,s,c[:,i]) for i in range(3)],1)-np.stack([np.interp(x-.002,s,c[:,i]) for i in range(3)],1)); u=unit(np.stack([np.interp(x,s,nrm[:,i]) for i in range(3)],1)); u=unit(u-d*(u*d).sum(1,keepdims=True)); sd=np.cross(d,u)
    for off in ([0.] if not twin else [-twin,twin]):
        a=np.linspace(0,2*np.pi,5,endpoint=False); k=5; L=np.array([-.5,-.32,.32,.5])*ln; rr=np.array([.35,1,1,.35])*r; dp=np.array([-.6,.25,.25,-.6])*r
        q=(p+sd*off+u*lift)[:,None,None]+d[:,None,None]*L[None,:,None,None]+sd[:,None,None]*(np.cos(a)[None,None,:,None]*rr[None,:,None,None]*1.25)+u[:,None,None]*((np.sin(a)[None,None,:,None]*rr[None,:,None,None])+dp[None,:,None,None]); nn=sd[:,None,None]*np.cos(a)[None,None,:,None]+u[:,None,None]*np.sin(a)[None,None,:,None]; nn=np.broadcast_to(nn,q.shape); t=grid_tris(4,k,cv=True); T=(t[None]+(np.arange(n)*4*k)[:,None,None]).reshape(-1,3); m.add(q.reshape(-1,3),nn.reshape(-1,3),T,THREAD,col)
