"""gear.py id... : forged rims, brake discs, bells, calipers and centre caps modelled as distance fields and put into the finished car files.
Frame: a = distance towards the outside of the car (file x = -a), r/th = polar around the axle (y = r cos th, z = r sin th)."""
import numpy as np,json,struct,sys,math,trimesh,pyfqmr,os
from skimage.measure import marching_cubes
import meshoptimizer as mo,ctypes
from meshoptimizer._loader import lib as _ml
ATW=.5
_fn=ctypes.CFUNCTYPE(ctypes.c_size_t,ctypes.c_void_p,ctypes.c_void_p,ctypes.c_size_t,ctypes.c_void_p,ctypes.c_size_t,ctypes.c_size_t,ctypes.c_void_p,ctypes.c_size_t,ctypes.c_void_p,ctypes.c_size_t,ctypes.c_void_p,ctypes.c_size_t,ctypes.c_float,ctypes.c_uint,ctypes.c_void_p)(ctypes.cast(_ml.meshopt_simplifyWithAttributes,ctypes.c_void_p).value)
def simp(P,N,f,target,w=.5,lock=False,err=.02):      # triangles -> fewer triangles of the same vertices, normals weigh in
    i=np.ascontiguousarray(f,np.uint32).ravel(); p=np.ascontiguousarray(P,np.float32); n=np.ascontiguousarray(N,np.float32); o=np.zeros(i.size,np.uint32); ww=np.full(3,w,np.float32); e=np.zeros(1,np.float32)
    k=_fn(o.ctypes.data,i.ctypes.data,i.size,p.ctypes.data,len(p),12,n.ctypes.data,12,ww.ctypes.data,3,None,int(target)*3,err,1 if lock else 0,e.ctypes.data); f=o[:k].reshape(-1,3).astype(int); u=np.unique(f); mp=np.zeros(len(P),int); mp[u]=np.arange(len(u)); return u,mp[f],float(e[0])
G='/home/claude/game/assets/cars/hero/'; SRC='/home/claude/build/hero/'; META='/home/claude/game/data/hero/'
# ---------- distance helpers
def smax(a,b,k): h=np.maximum(k-np.abs(a-b),0)/k; return np.maximum(a,b)+h*h*k*.25
def smin(a,b,k): return -smax(-a,-b,k)
def rbox(d,k):       # rounded intersection of slabs
    o=d[0]
    for q in d[1:]: o=smax(o,q,k)
    return o
def poly(px,py,P):   # exact distance to a closed polygon
    P=np.asarray(P,np.float32); d=np.full(px.shape,1e9,np.float32); s=np.ones(px.shape,np.float32); n=len(P)
    for i in range(n):
        j=(i-1)%n; ex,ey=P[j]-P[i]; wx,wy=px-P[i,0],py-P[i,1]; t=np.clip((wx*ex+wy*ey)/(ex*ex+ey*ey),0,1); bx,by=wx-ex*t,wy-ey*t; d=np.minimum(d,bx*bx+by*by)
        c1=py>=P[i,1]; c2=py<P[j,1]; c3=ex*wy>ey*wx; f=(c1&c2&c3)|(~c1&~c2&~c3); s=np.where(f,-s,s)
    return s*np.sqrt(d)
def wrap(t,p): return (t+p/2)%p-p/2
def lerp(a,b,t): return a+(b-a)*t
def bar(r,t,a,r0,t0,r1,t1,w,f,d,e=.004,crown=0.,bulge=0.,per=None,flare=0.,groove=None):
    """tapered bar in the wheel plane from (r0,t0) to (r1,t1): half width w, face height f, depth d (pairs hub -> rim)"""
    out=None
    for k in ((-1,0,1) if per else (0,)):
        tt=t-(per or 0)*k; u=r*np.cos(tt); v=r*np.sin(tt); p0=np.array([r0*math.cos(t0),r0*math.sin(t0)]); p1=np.array([r1*math.cos(t1),r1*math.sin(t1)]); D=p1-p0; L=np.hypot(*D); D=D/L
        q=((u-p0[0])*D[0]+(v-p0[1])*D[1])/L; s=np.abs((u-p0[0])*D[1]-(v-p0[1])*D[0]); q=np.clip(q,0,1); al=((u-p0[0])*D[0]+(v-p0[1])*D[1])
        W=lerp(w[0],w[1],q)+flare*np.maximum(q-.8,0)**2*25; F=lerp(f[0],f[1],q)+bulge*4*q*(1-q); Z=lerp(d[0],d[1],q); top=F-crown*(s/W)**2
        o=rbox([s-W,a-top,(F-Z)-a,np.maximum(-al,al-L)-.004],e)
        if groove: gq0,gq1,gw0,gw1,gd=groove; gq=np.clip((q-gq0)/(gq1-gq0),0,1); o=smax(o,-rbox([s-lerp(gw0,gw1,gq),(F-gd)-a,np.maximum(gq0*L-al,al-gq1*L)],.004),.0016)
        out=o if out is None else np.minimum(out,o)
    return out
# ---------- field -> mesh
def cart(r,t,a): return np.stack([-a,r*np.cos(t),r*np.sin(t)],-1)
def polar(P): return np.hypot(P[...,1],P[...,2]),np.arctan2(P[...,2],P[...,1]),-P[...,0]
def field_grad(F,P,e=4e-4):
    g=np.empty_like(P)
    for i in range(3): d=np.zeros(3); d[i]=e; g[:,i]=(F(*polar(P+d))-F(*polar(P-d)))/(2*e)
    return g
def mesh(F,rr,tr,ar,h=.0011,n=1,target=4000,iters=0,keep=None):
    """F(r,t,a); n = number of repeats around the axle (tr is ignored then)"""
    if n>1: tr=(-math.pi/n,math.pi/n)
    rm=.62*rr[1]+.38*rr[0]; nt=max(12,int(round((tr[1]-tr[0])*rm/h))); r=np.arange(rr[0],rr[1]+h,h); t=np.linspace(tr[0],tr[1],nt+1); a=np.arange(ar[0],ar[1]+h,h)
    V=np.empty((len(r),len(t),len(a)),np.float32); 
    for i in range(0,len(r),24): R,T,A=np.meshgrid(r[i:i+24],t,a,indexing='ij'); V[i:i+24]=F(R,T,A)
    if n>1: V[:,-1]=V[:,0]
    q=np.abs(V)<h*.12; V[q]=np.where(V[q]<0,-h*.12,h*.12)      # no slivers
    v,f,_,_=marching_cubes(V,0.0); q=np.stack([r[0]+v[:,0]*h,t[0]+v[:,1]*(t[1]-t[0]),a[0]+v[:,2]*h],1); P=cart(q[:,0],q[:,1],q[:,2]).astype(np.float64)
    ed=(np.abs(q[:,1]-tr[0])<1e-6)|(np.abs(q[:,1]-tr[1])<1e-6)
    for _ in range(iters):
        g=field_grad(F,P); d=F(*polar(P)); st=-(d/np.maximum((g*g).sum(1),.09))[:,None]*g; st=np.clip(st,-h,h)
        if n>1:   # seam points stay in their plane
            tt=q[:,1]; et=np.stack([0*tt,-np.sin(tt),np.cos(tt)],1); st[ed]-=((st*et).sum(1)[:,None]*et)[ed]
        P+=st*.9
    f=f[:,[0,1,2]]; fn=np.cross(P[f[:,1]]-P[f[:,0]],P[f[:,2]]-P[f[:,0]]); c=P[f].mean(1); g=field_grad(F,c[::37]); 
    if np.median((fn[::37]*g).sum(1))<0: f=f[:,::-1]
    # shading-aware reduction: the direction of the surface counts as much as its place
    N=field_grad(F,P,5e-4); N/=np.linalg.norm(N,axis=1)[:,None]+1e-12; u,f,e=simp(P,N,f,target/max(n,1),ATW,n>1); P=P[u]; print('   reduced to',len(f),'error',e)
    if n>1:
        Q=[];Z=[];m=0
        for k in range(n):
            c,s_=math.cos(2*math.pi*k/n),math.sin(2*math.pi*k/n); Q.append(np.stack([P[:,0],P[:,1]*c-P[:,2]*s_,P[:,1]*s_+P[:,2]*c],1)); Z.append(f+m); m+=len(P)
        P=np.concatenate(Q); f=np.concatenate(Z); key=np.round(P/3e-5).astype(np.int64); _,ix,inv=np.unique(key,axis=0,return_index=True,return_inverse=True); f=inv.ravel()[f]; P=P[ix]; f=f[(f[:,0]!=f[:,1])&(f[:,1]!=f[:,2])&(f[:,0]!=f[:,2])]
    return P,f
def split(P,f,g):     # cut along g=0 -> triangles with g>0, triangles with g<0
    P=np.asarray(P,float); f=np.asarray(f); g=np.where(np.abs(g)<1e-9,1e-9,g); s=g[f]>0; n=s.sum(1); A=[f[n==3]]; B=[f[n==0]]; Pn=[P]; m=len(P); E={}; new=[]
    for tr,ss in zip(f[(n==1)|(n==2)],s[(n==1)|(n==2)]):
        one=ss.sum()==1; k=int(np.where(ss==one)[0][0]); i,j,l=int(tr[k]),int(tr[(k+1)%3]),int(tr[(k+2)%3]); r=[]
        for x,y in((i,j),(i,l)):
            q=(min(x,y),max(x,y))
            if q not in E: t=g[x]/(g[x]-g[y]); E[q]=m+len(new); new.append(P[x]+(P[y]-P[x])*t)
            r.append(E[q])
        p,q=r; (A if one else B).append(np.array([[i,p,q]])); (B if one else A).append(np.array([[p,j,l],[p,l,q]]))
    if new: Pn.append(np.array(new))
    return np.concatenate(Pn),np.concatenate(A),np.concatenate(B)
def corner(P,f,ang=32.,F=None,wg=1.):   # area-weighted normals, hard edges stay hard -> unindexed-by-crease mesh
    P=np.asarray(P,float); f=np.asarray(f); fn=np.cross(P[f[:,1]]-P[f[:,0]],P[f[:,2]]-P[f[:,0]]); ar=np.linalg.norm(fn,axis=1); ok=ar>1e-14; f=f[ok]; fn=fn[ok]; ar=ar[ok]; u=fn/ar[:,None]; ca=math.cos(math.radians(ang))
    key=np.round(P/2e-5).astype(np.int64); _,inv=np.unique(key,axis=0,return_inverse=True); vi=inv.ravel()[f]; o=np.argsort(vi.ravel(),kind='stable'); sv=vi.ravel()[o]; tri=o//3; st=np.r_[0,np.where(np.diff(sv))[0]+1,len(sv)]
    N=np.empty((len(f)*3,3))
    for a,b in zip(st[:-1],st[1:]):
        T=tri[a:b]; U=u[T]; M=(U@U.T)>ca; N[o[a:b]]=(M*ar[T][None])@U
    N/=np.linalg.norm(N,axis=1)[:,None]+1e-12; C=P[f.ravel()]
    if F is not None:   # true direction of the surface, where it does not contradict the triangle
        g=field_grad(F,P,6e-4); g/=np.linalg.norm(g,axis=1)[:,None]+1e-12; g=g[f.ravel()]; ok=(g*np.repeat(u,3,0)).sum(1)>.25; N=np.where(ok[:,None],N*(1-wg)+g*wg,N); N/=np.linalg.norm(N,axis=1)[:,None]+1e-12
    if 1: pass; k=np.concatenate([np.round(C/1e-6),np.round(N/2e-3)],1).astype(np.int64); _,ix,inv=np.unique(k,axis=0,return_index=True,return_inverse=True)
    return C[ix].astype(np.float32),N[ix].astype(np.float32),inv.ravel().reshape(-1,3)
def rev(P,seg=96,close=True):    # surface of revolution of an (r,a) outline
    P=np.asarray(P,float); n=len(P); t=np.arange(seg)*2*math.pi/seg; V=np.concatenate([cart(np.full(seg,r),t,np.full(seg,a)) for r,a in P]); f=[]
    for i in range(n if close else n-1):
        j=(i+1)%n
        for k in range(seg): a,b=i*seg+k,i*seg+(k+1)%seg; c,d=j*seg+k,j*seg+(k+1)%seg; f+=[[a,b,d],[a,d,c]]
    f=np.array(f)
    if close:
        vol=np.einsum('ij,ij->i',np.cross(V[f[:,0]],V[f[:,1]]),V[f[:,2]]).sum()
        if vol<0: f=f[:,::-1]
    return V,f
def cyl(c,ax,r,h,seg=16,bev=.0008,hexa=False):    # small bevelled cylinder / hexagon
    n=6 if hexa else seg; ax=np.asarray(ax,float); ax/=np.linalg.norm(ax); e=np.cross(ax,[0,1,0] if abs(ax[1])<.9 else [1,0,0]); e/=np.linalg.norm(e); q=np.cross(ax,e); t=np.arange(n)*2*math.pi/n; R=np.cos(t)[:,None]*e+np.sin(t)[:,None]*q; c=np.asarray(c,float)
    rings=[c+R*r,c+R*r+ax*(h-bev),c+R*(r-bev)+ax*h,c+ax*h+R*0]; V=np.concatenate(rings); f=[]
    for i in range(3):
        for k in range(n): a,b=i*n+k,i*n+(k+1)%n; f+=[[a,b,b+n],[a,b+n,a+n]]
    f=np.array(f); g=trimesh.Trimesh(V,f,process=False)
    if ((g.triangles_center-c)*g.face_normals).sum(1).mean()<0: f=f[:,::-1]
    return V,f
def cat(L):
    V=[];F=[];n=0
    for v,f in L: V.append(v); F.append(np.asarray(f)+n); n+=len(v)
    return np.concatenate(V),np.concatenate(F)
# ---------- file access
CT={5126:'f4',5125:'u4',5123:'u2',5121:'u1'}; NC={'SCALAR':1,'VEC2':2,'VEC3':3,'VEC4':4}
class Glb:
    def __init__(s,p):
        b=open(p,'rb').read(); n=struct.unpack('<I',b[12:16])[0]; s.j=json.loads(b[20:20+n]); s.b=b[28+n:]; s.new={}
    def arr(s,i):
        if i in s.new: return s.new[i][0]
        a=s.j['accessors'][i]; v=s.j['bufferViews'][a['bufferView']]; t=CT[a['componentType']]; k=NC[a['type']]; assert 'byteStride' not in v or v['byteStride']==np.dtype(t).itemsize*k
        return np.frombuffer(s.b,t,a['count']*k,v.get('byteOffset',0)+a.get('byteOffset',0)).reshape(-1,k)
    def mat(s,n):
        for i,m in enumerate(s.j['materials']):
            if m['name']==n: return i
        s.j['materials'].append(dict(name=n,doubleSided=False,pbrMetallicRoughness=dict(metallicFactor=0.0))); return len(s.j['materials'])-1
    def node(s,n): return next((i for i,x in enumerate(s.j['nodes']) if x['name']==n),None)
    def put(s,arr,typ,norm=False,tgt=34962,mm=False):
        a=dict(componentType={'f':5126,'u4':5125,'u2':5123}[{'<f4':'f','<u4':'u4','<u2':'u2'}[arr.dtype.str]],count=len(arr),type=typ)
        if norm: a['normalized']=True
        if mm: a['min']=arr.min(0).tolist(); a['max']=arr.max(0).tolist()
        s.j['accessors'].append(a); i=len(s.j['accessors'])-1; s.new[i]=(arr,tgt); return i
    def prim(s,matname,P,N,f,uv=None,col=None):
        n=len(P); uv=np.zeros((n,2),np.float32) if uv is None else uv.astype(np.float32); col=np.ones(n) if col is None else col; r=np.hypot(P[:,1],P[:,2])+1e-9; T=np.stack([0*r,-P[:,2]/r,P[:,1]/r],1); T-=(T*N).sum(1)[:,None]*N; l=np.linalg.norm(T,axis=1); T[l<1e-3]=np.cross(N[l<1e-3],[1,0,0]); T/=np.linalg.norm(T,axis=1)[:,None]+1e-12
        C=np.ones((n,4)); C[:,:3]=np.clip(col,0,1)[:,None]
        return dict(attributes=dict(POSITION=s.put(P.astype('<f4'),'VEC3',mm=True),NORMAL=s.put(N.astype('<f4'),'VEC3'),TANGENT=s.put(np.concatenate([T,np.ones((n,1))],1).astype('<f4'),'VEC4'),TEXCOORD_0=s.put(uv.astype('<f4'),'VEC2'),COLOR_0=s.put(np.round(C*65535).astype('<u2'),'VEC4',norm=True)),indices=s.put(f.ravel().astype('<u4'),'SCALAR',tgt=34963),material=s.mat(matname),mode=4)
    def addnode(s,name,prims):
        i=s.node(name)
        if i is None: s.j['meshes'].append(dict(name=name,primitives=prims)); s.j['nodes'].append(dict(name=name,mesh=len(s.j['meshes'])-1)); s.j['scenes'][0]['nodes'].append(len(s.j['nodes'])-1)
        else: s.j['meshes'][s.j['nodes'][i]['mesh']]['primitives']=prims
    def save(s,p):
        j=s.j; used=sorted({k for m in j['meshes'] for q in m['primitives'] for k in list(q['attributes'].values())+[q['indices']]}); out=bytearray(); bv=[];ac=[];mp={}
        for i in used:
            a=dict(j['accessors'][i]); x=s.arr(i); tgt=s.new[i][1] if i in s.new else j['bufferViews'][a['bufferView']].get('target')
            while len(out)%4: out+=b'\0'
            v=dict(buffer=0,byteOffset=len(out),byteLength=x.nbytes); 
            if tgt: v['target']=tgt
            out+=x.tobytes(); bv.append(v); a['bufferView']=len(bv)-1; a.pop('byteOffset',None); a.setdefault('count',len(x)); ac.append(a); mp[i]=len(ac)-1
        for im in j.get('images',[]):
            if 'bufferView' in im:
                v=j['bufferViews'][im['bufferView']]
                while len(out)%4: out+=b'\0'
                bv.append(dict(buffer=0,byteOffset=len(out),byteLength=v['byteLength'])); out+=s.b[v.get('byteOffset',0):v.get('byteOffset',0)+v['byteLength']]; im['bufferView']=len(bv)-1
        while len(out)%4: out+=b'\0'
        for m in j['meshes']:
            for q in m['primitives']: q['attributes']={k:mp[v] for k,v in q['attributes'].items()}; q['indices']=mp[q['indices']]
        j['accessors']=ac; j['bufferViews']=bv; j['buffers']=[dict(byteLength=len(out))]; t=json.dumps(j,separators=(',',':')).encode(); t+=b' '*(-len(t)%4)
        open(p,'wb').write(b'glTF'+struct.pack('<II',2,28+len(t)+len(out))+struct.pack('<I',len(t))+b'JSON'+t+struct.pack('<I',len(out))+b'BIN\0'+bytes(out))
