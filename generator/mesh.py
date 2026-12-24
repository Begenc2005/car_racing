import numpy as np
class MB:
    """vectorised quad/tri mesh builder. Vertices: pos, nrm, uv, uv2, col(0..1 rgba)."""
    def __init__(s): s.p=[];s.n=[];s.u=[];s.w=[];s.c=[];s.i=[];s.k=0
    def quads(s,P,N,UV,UV2,C):
        """P (K,4,3) ccw seen from front; N (K,3) or (K,4,3); UV (K,4,2); UV2 (K,2)/(K,4,2)/(2,); C (K,4)/(K,4,4)/(4,)"""
        P=np.asarray(P,np.float32); K=len(P)
        if K==0: return
        def ex(a,d):
            a=np.asarray(a,np.float32)
            if a.ndim==1: a=np.broadcast_to(a,(K,4,d))
            elif a.ndim==2: a=np.broadcast_to(a[:,None],(K,4,d))
            return a.reshape(-1,d)
        s.p.append(P.reshape(-1,3)); s.n.append(ex(N,3)); s.u.append(np.asarray(UV,np.float32).reshape(-1,2)); s.w.append(ex(UV2,2)); s.c.append(ex(C,4))
        b=s.k+np.arange(K)[:,None]*4; s.i.append(np.concatenate([b+[0,1,2],b+[0,2,3]],0)); s.k+=K*4
    def tris(s,P,I,N,UV,UV2,C):
        P=np.asarray(P,np.float32); K=len(P)
        def ex(a,d):
            a=np.asarray(a,np.float32); return np.broadcast_to(a,(K,d)) if a.ndim==1 else a
        s.p.append(P); s.n.append(ex(N,3)); s.u.append(np.asarray(UV,np.float32)); s.w.append(ex(UV2,2)); s.c.append(ex(C,4)); s.i.append(np.asarray(I)+s.k); s.k+=K
    def get(s):
        if s.k==0: return None
        c=lambda a:np.concatenate(a,0).astype(np.float32); return dict(p=c(s.p),n=c(s.n),u=c(s.u),w=c(s.w),c=c(s.c),i=np.concatenate(s.i,0).astype(np.int32))
class Fr:
    """facade frame: s to the right seen from outside, t up, d outwards"""
    def __init__(f,O,S): 
        f.O=np.asarray(O,float); S=np.asarray(S,float); f.S=S/np.linalg.norm(S); f.U=np.array([0,1.,0]); f.N=np.cross(f.S,f.U)
    def pt(f,s,t,d): s,t,d=np.broadcast_arrays(*[np.asarray(q,float) for q in(s,t,d)]); return f.O+s[...,None]*f.S+t[...,None]*f.U+d[...,None]*f.N
def A(*a): return [np.atleast_1d(np.asarray(q,float)) for q in np.broadcast_arrays(*a)]
def rect(mb,fr,s0,s1,t0,t1,d,layer,col,uvo=(0,0),extra=0.):
    s0,s1,t0,t1,d=A(s0,s1,t0,t1,d); k=(s1-s0>1e-3)&(t1-t0>1e-3); s0,s1,t0,t1,d=[q[k] for q in(s0,s1,t0,t1,d)]
    if not len(s0): return
    P=np.stack([fr.pt(s0,t0,d),fr.pt(s1,t0,d),fr.pt(s1,t1,d),fr.pt(s0,t1,d)],1)
    UV=np.stack([np.stack([s0,t0],-1),np.stack([s1,t0],-1),np.stack([s1,t1],-1),np.stack([s0,t1],-1)],1)+np.asarray(uvo)
    if np.ndim(col)==2: col=np.asarray(col)[k]
    mb.quads(P,fr.N,UV,[layer,extra],col)
def box(mb,fr,s0,s1,t0,t1,d0,d1,layer,col,faces='FTBLR',uvo=(0,0)):
    s0,s1,t0,t1,d0,d1=A(s0,s1,t0,t1,d0,d1)
    if not len(s0): return
    st=lambda *q:np.stack(q,1); uv=lambda *q:np.stack([np.stack(a,-1) for a in q],1)+np.asarray(uvo)
    for f in faces:
        if f=='F': P=st(fr.pt(s0,t0,d1),fr.pt(s1,t0,d1),fr.pt(s1,t1,d1),fr.pt(s0,t1,d1)); n=fr.N; UV=uv((s0,t0),(s1,t0),(s1,t1),(s0,t1))
        elif f=='K': P=st(fr.pt(s1,t0,d0),fr.pt(s0,t0,d0),fr.pt(s0,t1,d0),fr.pt(s1,t1,d0)); n=-fr.N; UV=uv((s1,t0),(s0,t0),(s0,t1),(s1,t1))
        elif f=='T': P=st(fr.pt(s0,t1,d1),fr.pt(s1,t1,d1),fr.pt(s1,t1,d0),fr.pt(s0,t1,d0)); n=fr.U; UV=uv((s0,d1),(s1,d1),(s1,d0),(s0,d0))
        elif f=='B': P=st(fr.pt(s0,t0,d0),fr.pt(s1,t0,d0),fr.pt(s1,t0,d1),fr.pt(s0,t0,d1)); n=-fr.U; UV=uv((s0,d0),(s1,d0),(s1,d1),(s0,d1))
        elif f=='L': P=st(fr.pt(s0,t0,d0),fr.pt(s0,t0,d1),fr.pt(s0,t1,d1),fr.pt(s0,t1,d0)); n=-fr.S; UV=uv((d0,t0),(d1,t0),(d1,t1),(d0,t1))
        elif f=='R': P=st(fr.pt(s1,t0,d1),fr.pt(s1,t0,d0),fr.pt(s1,t1,d0),fr.pt(s1,t1,d1)); n=fr.S; UV=uv((d1,t0),(d0,t0),(d0,t1),(d1,t1))
        mb.quads(P,n,UV,[layer,0],col)
def reveal(mb,fr,s0,s1,t0,t1,dep,layer,col,sill=None):
    """inner sides of an opening of depth dep"""
    s0,s1,t0,t1=A(s0,s1,t0,t1); d=np.zeros_like(s0); e=d-dep; st=lambda *q:np.stack(q,1); uv=lambda *q:np.stack([np.stack(a,-1) for a in q],1)
    mb.quads(st(fr.pt(s0,t0,d),fr.pt(s0,t0,e),fr.pt(s0,t1,e),fr.pt(s0,t1,d)),fr.S,uv((d,t0),(e,t0),(e,t1),(d,t1)),[layer,0],col)
    mb.quads(st(fr.pt(s1,t0,e),fr.pt(s1,t0,d),fr.pt(s1,t1,d),fr.pt(s1,t1,e)),-fr.S,uv((e,t0),(d,t0),(d,t1),(e,t1)),[layer,0],col)
    mb.quads(st(fr.pt(s0,t1,e),fr.pt(s1,t1,e),fr.pt(s1,t1,d),fr.pt(s0,t1,d)),-fr.U,uv((s0,e),(s1,e),(s1,d),(s0,d)),[layer,0],col)
    mb.quads(st(fr.pt(s0,t0,d),fr.pt(s1,t0,d),fr.pt(s1,t0,e),fr.pt(s0,t0,e)),fr.U,uv((s0,d),(s1,d),(s1,e),(s0,e)),[layer if sill is None else sill,0],col)
def glass(mb,fr,s0,s1,t0,t1,d,cw,ch,seed,style,room,ao=1.):
    s0,s1,t0,t1,d,cw,ch,seed,style,room,ao=A(s0,s1,t0,t1,d,cw,ch,seed,style,room,ao)
    P=np.stack([fr.pt(s0,t0,d),fr.pt(s1,t0,d),fr.pt(s1,t1,d),fr.pt(s0,t1,d)],1); w=s1-s0; h=t1-t0; z=0*w
    UV=np.stack([np.stack([z,z],-1),np.stack([w,z],-1),np.stack([w,h],-1),np.stack([z,h],-1)],1)
    mb.quads(P,fr.N,UV,np.stack([cw,ch],-1),np.stack([seed,style/255.,room/255.,ao],-1))
def profile(mb,fr,s0,s1,pts,layer,col,ext=True):
    """extrude (d,t) profile along facade, closing ends with mitre extension"""
    for (d0,t0),(d1,t1) in zip(pts[:-1],pts[1:]):
        e0=d0 if ext else 0; e1=d1 if ext else 0
        n=np.array([t1-t0,-(d1-d0)]); n=n/np.linalg.norm(n); nv=fr.N*n[0]+fr.U*n[1]; l=np.hypot(d1-d0,t1-t0)
        P=np.stack([fr.pt(s0-e0,t0,d0),fr.pt(s1+e0,t0,d0),fr.pt(s1+e1,t1,d1),fr.pt(s0-e1,t1,d1)])[None]
        mb.quads(P,nv,np.array([[[s0-e0,t0],[s1+e0,t0],[s1+e1,t0+l],[s0-e1,t0+l]]]),[layer,0],col)
        for sg,sx in((-1,s0),(1,s1)):   # end caps as slivers
            pass
