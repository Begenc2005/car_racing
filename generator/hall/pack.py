# baked garage -> game: light maps, mirror panorama, atlas of the scanned gear, vertex data
import os; os.environ["OPENCV_IO_ENABLE_OPENEXR"]="1"
import numpy as np,json,cv2,ctypes,sys
os.environ['OPENCV_IO_ENABLE_OPENEXR']='1'
G='/home/claude/game/'; B='/home/claude/hall/bake/'; PH='/home/claude/assets/ph/models/'; OUT=G+'build_src/hall/'; os.makedirs(OUT,exist_ok=True)
lib=ctypes.CDLL('/home/claude/gi/bc6.so'); lib.enc.argtypes=[ctypes.c_void_p,ctypes.c_int,ctypes.c_int,ctypes.c_void_p]
def exr(p):
    import OpenEXR; c=OpenEXR.File(p).channels(); 
    if 'RGB' in c or 'RGBA' in c: return np.asarray((c.get('RGB') or c.get('RGBA')).pixels)[...,:3].astype(np.float32)
    k={q.split('.')[-1]:q for q in c}; return np.stack([np.asarray(c[k[x]].pixels) for x in 'RGB'],-1).astype(np.float32)
def enc(im): im=np.ascontiguousarray(im,np.float32); h,w=im.shape[:2]; o=np.zeros(((h+3)//4)*((w+3)//4)*16,np.uint8); lib.enc(im.ctypes.data,w,h,o.ctypes.data); return o
def mips(im):
    o=[enc(im)]
    while max(im.shape[:2])>1: im=cv2.resize(im,(max(im.shape[1]//2,1),max(im.shape[0]//2,1)),interpolation=cv2.INTER_AREA); o.append(enc(im))
    return np.concatenate(o)
def L(n): return np.load(B+n+'_sun.npy')+np.load(B+n+'_rest.npy')
def fill(im,it=40):      # grow the light over unused texels, so no black creeps in at the seams
    w=(im.sum(-1)>1e-6).astype(np.float32); lv=[(im*w[...,None],w)]
    while min(lv[-1][0].shape[:2])>8: a,k=lv[-1]; s=(a.shape[1]//2,a.shape[0]//2); lv.append((cv2.resize(a,s,interpolation=cv2.INTER_AREA),cv2.resize(k,s,interpolation=cv2.INTER_AREA)))
    a,k=lv[-1]; c=a/np.maximum(k,1e-6)[...,None]
    for a,k in lv[-2::-1]: u=cv2.resize(c,(a.shape[1],a.shape[0]),interpolation=cv2.INTER_LINEAR); q=np.clip(k*4,0,1)[...,None]; c=np.where(k[...,None]>1e-4,a/np.maximum(k,1e-4)[...,None],0)*q+u*(1-q)
    return c
def den(im,s):           # edge keeping smoothing in log space
    l=np.log(im+.02).astype(np.float32); return np.maximum(np.exp(cv2.bilateralFilter(l,0,.35,s))-.02,0)
def pack_light():
    P=[]; fl=den(L('floor')[::-1].copy(),2.0); ar=den(fill(L('arch')[::-1].copy()),1.6); P+= [mips(fl),mips(ar)]        # images start at the top in the game
    pn=exr(B+'pano.exr'); pn=np.roll(pn,pn.shape[1]//2,1); np.save(B+'pano.npy',pn)   # u = 0 looks along -z
    N=1024; ys,xs=np.mgrid[0:N,0:N]; e=(np.stack([(xs+.5)/N,(ys+.5)/N],-1)-.00390625)/.9921875*2-1; e=np.clip(e,-1,1); y=1-abs(e[...,0])-abs(e[...,1]); x=np.where(y<0,(1-abs(e[...,1]))*np.where(e[...,0]>=0,1,-1),e[...,0]); z=np.where(y<0,(1-abs(e[...,0]))*np.where(e[...,1]>=0,1,-1),e[...,1]); d=np.stack([x,y,z],-1); d/=np.linalg.norm(d,axis=-1,keepdims=True)
    def samp(p,d): h,w=p.shape[:2]; u=(np.arctan2(d[...,0],-d[...,2])/(2*np.pi))%1.0; v=np.arccos(np.clip(d[...,1],-1,1))/np.pi; q=np.concatenate([p,p[:,:1]],1); return cv2.remap(q,(u*w-.5).astype(np.float32),(v*h-.5).astype(np.float32),cv2.INTER_LINEAR,borderMode=cv2.BORDER_REPLICATE)
    # rougher levels: blur on the sphere, brute force on a small copy
    sm=cv2.resize(pn,(128,64),interpolation=cv2.INTER_AREA); th=(np.arange(64)+.5)/64*np.pi; ph=(np.arange(128)+.5)/128*2*np.pi; T,Pq=np.meshgrid(th,ph,indexing='ij'); sd=np.stack([np.sin(T)*np.sin(Pq),np.cos(T),-np.sin(T)*np.cos(Pq)],-1).reshape(-1,3); sw=np.sin(T).reshape(-1,1); sc=sm.reshape(-1,3)
    pn=pn/(1+np.maximum(pn.max(-1,keepdims=True)-2.0,0)*.12)      # the panes a little softer in the paint
    o=[enc(samp(pn,d))]; k=N//2; l=1
    while k>=1:
        dd=cv2.resize(d.astype(np.float32),(k,k),interpolation=cv2.INTER_AREA); dd/=np.linalg.norm(dd,axis=-1,keepdims=True)+1e-9; r=l/6.0
        if r<.2: im=samp(cv2.GaussianBlur(pn,(0,0),2.2*l),dd)
        else:
            a=min(r,1)**2; D=dd.reshape(-1,3); im=np.empty_like(D)
            for s in range(0,len(D),4096): c=np.clip(D[s:s+4096]@sd.T,0,1); nh=np.sqrt((1+c)/2); g=(a*a/((nh*nh*(a*a-1)+1)**2))*c; im[s:s+4096]=(g@(sc*sw))/np.maximum((g@sw),1e-9)
            im=im.reshape(k,k,3)
        o.append(enc(im.astype(np.float32))); k//=2; l+=1
    P.append(np.concatenate(o)); A=[]
    for ax in np.array([[1,0,0],[-1,0,0],[0,1,0],[0,-1,0],[0,0,1],[0,0,-1]],float): c=np.clip(sd@ax,0,1)[:,None]*sw; A.append((c*sc).sum(0)/c.sum())
    print('ambient',np.round(A,3).tolist(),'floor',fl[400:620,400:620].mean((0,1)))
    sk=exr(B+'sky.exr'); sk=np.roll(sk,sk.shape[1]//2,1); P.append(mips(sk))
    np.concatenate(P).tofile(OUT+'light.raw'); json.dump(dict(floor=fl.shape[0],arch=ar.shape[0],refl=N,sky=[sk.shape[1],sk.shape[0]],amb=np.round(A,4).tolist(),ground=[float(q) for q in fl[400:620,400:620].mean((0,1))]),open(G+'data/hall.json','w'))
def atlas():
    J=json.load(open(B+'ph_tex.json')); K={}; 
    for n,v in J.items():
        b=n.split('.')[0]
        if b not in K: K[b]=v
    names=sorted(K); S=512; W=4096; al=np.zeros((W,W,3),np.uint8); nr=np.full((W,W,3),(255,128,128),np.uint8); ar=np.zeros((W,W,3),np.uint8); ar[...]=(0,140,255); slot={}
    import glob
    src={os.path.basename(p):p for p in glob.glob(PH+'*/textures/*.jpg')+glob.glob(PH+'*/textures/*.png')}
    for i,n in enumerate(names):
        x,y=(i%8)*S,(i//8)*S; slot[n]=[x/W,y/W,S/W]; v=K[n]
        def get(k):
            p=v.get(k); p=src.get(os.path.basename(p)) if p else None; a=cv2.imread(p) if p else None; return cv2.resize(a,(S,S),interpolation=cv2.INTER_AREA) if a is not None else None
        a=get('a'); c=np.array(v['c'][::-1]); al[y:y+S,x:x+S]=a if a is not None else np.clip(255*np.where(c<.0031,c*12.92,1.055*c**(1/2.4)-.055),0,255).astype(np.uint8) if v['t']<.5 else (90,92,94)
        q=get('n'); 
        if q is not None: nr[y:y+S,x:x+S]=q
        q=get('r')
        if q is not None: ar[y:y+S,x:x+S]=q
        elif v['t']>.5: ar[y:y+S,x:x+S]=(0,40,255)
    cv2.imwrite(G+'assets/hall/gear_a.png',al); cv2.imwrite(G+'assets/hall/gear_n.png',cv2.resize(nr,(2048,2048),interpolation=cv2.INTER_AREA)); cv2.imwrite(G+'assets/hall/gear_r.png',cv2.resize(ar,(2048,2048),interpolation=cv2.INTER_AREA)); return slot
def geom(slot):
    out=open(OUT+'mesh.bin','wb'); H=[]
    def put(name,p,n,uv,col,cu,idx):
        A=[p.astype(np.float32),n.astype(np.float32),uv.astype(np.float32),col.astype(np.float32) if col is not None else None,cu.astype(np.float32) if cu is not None else None,idx.astype(np.int32)]; H.append(dict(name=name,nv=len(p),ni=idx.size,off=out.tell(),col=col is not None,cu=0 if cu is None else cu.shape[1])); [out.write(a.tobytes()) for a in A if a is not None]; print(name,'verts',len(p),'tris',idx.size//3)
    def weld(cols,t):
        k=np.concatenate([np.round(c*s).astype(np.int64) for c,s in cols],1); _,f,inv=np.unique(k.view([('',k.dtype)]*k.shape[1]).ravel() if 0 else np.ascontiguousarray(k).view(np.dtype((np.void,k.dtype.itemsize*k.shape[1]))).ravel(),return_index=True,return_inverse=True); return f,inv[t]
    def smooth(p,n,l):   # one light value per point and direction
        k=np.concatenate([np.round(p*500),np.round(n*3)],1).astype(np.int64); _,inv=np.unique(np.ascontiguousarray(k).view(np.dtype((np.void,k.dtype.itemsize*k.shape[1]))).ravel(),return_inverse=True); c=np.bincount(inv).astype(float); return np.stack([np.bincount(inv,l[:,i])/c for i in range(3)],1)[inv]
    f=np.load(B+'floor_geo.npz'); put('floor',f['p'],f['n'],f['UV0'],None,f['UV1']*[1,-1]+[0,1],f['t'][:,::-1])
    a=np.load(B+'arch_geo.npz'); M=json.load(open(B+'arch_mats.json')); uv1=a['UV1']*[1,-1]+[0,1]
    for i,m in enumerate(M):
        s=a['m']==i
        if s.any(): t=a['t'][s]; u,inv=np.unique(t,return_inverse=True); put('arch_'+m[0],a['p'][u],a['n'][u],a['UV0'][u],None,uv1[u],inv.reshape(-1,3)[:,::-1])
    g=np.load(B+'glassw_geo.npz'); put('glass',g['p'],g['n'],g['UV0'],None,None,g['t'][:,::-1])
    a=np.load(B+'gear_geo.npz'); M=json.load(open(B+'gear_mats.json')); l=smooth(a['p'],a['n'],L('gear')); mi=np.zeros(len(a['p']),int); mi[a['t'].ravel()]=np.repeat(a['m'],3); C=np.array([(m[1] or [0,0,0])+[m[2] or .5] for m in M]); me=np.array([m[3] or 0 for m in M]); nm=[m[0] for m in M]; me[nm.index('glow')]=2; me[nm.index('led')]=3; col=C[mi]; cu=np.concatenate([l,me[mi][:,None]],1); uv=a['UV0']
    f,t=weld([(a['p'],2000),(a['n'],40),(np.concatenate([col,cu[:,3:]],1),500),(uv,60)],a['t']); put('gear',a['p'][f],a['n'][f],uv[f],col[f],cu[f],t[:,::-1])
    a=np.load(B+'ph_geo.npz'); M=json.load(open(B+'ph_mats.json')); l=smooth(a['p'],a['n'],L('ph')); mi=np.zeros(len(a['p']),int); mi[a['t'].ravel()]=np.repeat(a['m'],3); uv=np.clip(a['UV0']%1.0001,.002,.998); uv[:,1]=1-uv[:,1]; S=np.array([slot.get((m[0] or '').split('.')[0],[0,0,0]) for m in M]); uv=S[mi][:,:2]+uv*S[mi][:,2:]; lampg=np.array(['lamp_glass' in (m[0] or '') for m in M]); cu=np.concatenate([l,lampg[mi][:,None]*1.0],1)
    f,t=weld([(a['p'],2000),(a['n'],30),(uv,8192)],a['t']); put('ph',a['p'][f],a['n'][f],uv[f],None,cu[f],t[:,::-1])
    json.dump(H,open(OUT+'mesh.json','w')); out.close()
if __name__=='__main__':
    W=sys.argv[1:] or ['light','geom']
    if 'light' in W: pack_light()
    if 'geom' in W: geom(atlas())
