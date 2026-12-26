import numpy as np,pickle,json,cv2,sys,time,ctypes,meshoptimizer as mo
from embreex import rtcore_scene as rtcs; from embreex.mesh_construction import TriangleMesh
from ray import tex,MN
import fixup
R=pickle.load(open('mods.pkl','rb')); OUT='/home/claude/bistro/out/'; import os; os.makedirs(OUT,exist_ok=True)
LAY=['MASTER_Concrete','MASTER_Concrete_Smooth','MASTER_Concrete_Smooth_BLENDSHADER','MASTER_Brick_Large_Beige_BLENDSHADER','MASTER_Brick_Large_White','MASTER_Brick_Small_Red','MASTER_Brick_Small_Red_BLENDSHADER','MASTER_Concrete_Grooved','MASTER_Building_Details','MASTER_Roofing_Metal_01','MASTER_Roofing_Shingle_Grey','MASTER_Roofing_Shingle_Green','MASTER_Wood_Painted_Green','MASTER_Wood_Painted3','MASTER_Wood_Painted_Cyan','MASTER_Wood_Brown','MASTER_Doors','Awnings_Fabric','Awnings_Hotel_Fabric','MASTER_Awning_Fabric_Cyan','Awnings_Beams','MASTER_Bistro_Main_Door','MASTER_Boulangerie','MASTER_Curtains','MASTER_Forge_Metal','MASTER_Room_Interior','MASTER_Trim_Cornice','Plaster','Shopsign_Bakery','MASTER_Side_Letters','PALETTE','MASTER_Focus','MASTER_Glass_Exterior','MASTER_Concrete_Yellow','Streetlight_Metal','MASTER_Rollup_Door','Shopsign_Ties_Shop','Shopsign_Pharmacy_Emissive','Plantpots','Paris_TrafficSign_A','ElectricBox','MASTER_Focus_Ornament']
SAME={'Concrete':'MASTER_Concrete','MASTER_Concrete_Plaster':'MASTER_Concrete_Smooth','MASTER_Concrete_Plaster1_BLENDSHADER':'MASTER_Concrete_Smooth','Concrete2':'MASTER_Concrete_Smooth_BLENDSHADER','Concrete_Striped':'MASTER_Concrete_Grooved','MASTER_Details_Dark':'MASTER_Building_Details','MASTER_Wood_Painted_Green_BLENDSHADER':'MASTER_Wood_Painted3','MASTER_Awning_Fabric_Red':'Awnings_Fabric','MASTER_Awning_Beams':'Awnings_Beams','MASTER_Light_Bulb':'MASTER_Focus','Spotlight_Main':'MASTER_Focus','Spotlight_Glass_Emissive':'MASTER_Focus','MASTER_Glass_Dirty':'MASTER_Glass_Exterior','MASTER_Frosted_Glass':'MASTER_Glass_Exterior','MASTER_Wood_Polished':'MASTER_Wood_Brown'}
PAL={'Antenna_Metal':0,'Antenna_Plastic':0,'Antenna_Plastic_Blue':0,'MASTER_Metal':0,'Banner_Metal':1,'Chimneys_Metal':1,'MASTER_Black_Metal':2,'MASTER_Grain_Metal':2,'MASTER_Metal_Pipe':3,'MASTER_Bronze_BLENDSHADER':4,'MASTER_Plastic':5,'Paris_StringLights_01_White_Color':6,'Streetlight_Support_Bulb':1}
DROP={'MASTER_Glass_Dirty_MASKED'}
WALL={'MASTER_Concrete','MASTER_Concrete_Smooth','MASTER_Concrete_Smooth_BLENDSHADER','MASTER_Brick_Large_Beige_BLENDSHADER','MASTER_Brick_Large_White','MASTER_Concrete_Grooved','MASTER_Building_Details','MASTER_Trim_Cornice','Plaster','MASTER_Concrete_Yellow'}
INN={'MASTER_Curtains','MASTER_Room_Interior','MASTER_Glass_Exterior','MASTER_Boulangerie'}
lm=np.full(len(MN),-1); pal=np.full(len(MN),-1)
for i,n in enumerate(MN):
    if n in PAL: lm[i]=LAY.index('PALETTE'); pal[i]=PAL[n]
    elif SAME.get(n,n) in LAY: lm[i]=LAY.index(SAME.get(n,n))
isw=np.array([n in WALL for n in LAY]); isi=np.array([n in INN for n in LAY])
PALC=np.array([[165,166,165],[16,16,17],[34,35,38],[96,97,102],[142,107,62],[155,99,74],[250,240,220],[60,60,60]],np.uint8)
MID={n:i for i,n in enumerate(MN)}
def ltex(l,kind,sz):
    n=LAY[l]
    if n=='PALETTE':
        t=np.zeros((sz,sz,4),np.uint8); t[...,3]=255
        if kind=='BaseColor':
            for i in range(8): t[:,i*sz//8:(i+1)*sz//8,:3]=PALC[i]
        else: t[...,:2]=127
        return t
    t=tex(MID[n],kind,sz); t=cv2.resize(t,(sz,sz),interpolation=cv2.INTER_AREA if t.shape[0]>sz else cv2.INTER_LINEAR) if t.shape[:2]!=(sz,sz) else t; return t
TX=[ltex(l,'BaseColor',1024) for l in range(len(LAY))]; TN=[ltex(l,'Normal',1024) for l in range(len(LAY))]
def smp(T,l,uv):
    out=np.zeros((len(l),4),np.float32)
    for q in np.unique(l):
        i=np.flatnonzero(l==q); t=T[q]; h,w=t.shape[:2]; u=np.floor((uv[i,0]%1)*w).astype(int)%w; v=np.floor((uv[i,1]%1)*h).astype(int)%h; out[i]=t[v,u]
    return out
def scene(p): s=rtcs.EmbreeScene(); TriangleMesh(s,p.astype(np.float32)); return s
def attrs(A,l,t,b): # barycentric interpolation of N, UV
    a=A[t]; return a[:,0]*(1-b.sum(1))[:,None]+a[:,1]*b[:,:1]+a[:,2]*b[:,1:]
def trace(sc,A,l,o,d,n=7):
    """first opaque hit, looking through alpha cut-outs"""
    N=len(o); T=np.full(N,-1); B=np.zeros((N,2)); Dp=np.full(N,1e9); act=np.arange(N); oo=o.copy().astype(np.float32); base=np.zeros(N)
    for it in range(n):
        r=sc.run(oo[act],d[act].astype(np.float32),output=1); h=r['primID']; ok=h>=0; act=act[ok]; h=h[ok]; b=np.stack([r['u'][ok],r['v'][ok]],1); tf=r['tfar'][ok]
        if not len(act): break
        cut=np.isin(l[h],[LAY.index('MASTER_Forge_Metal'),LAY.index('MASTER_Curtains'),LAY.index('MASTER_Side_Letters')]); al=np.full(len(h),255.)
        if cut.any(): uv=attrs(A,l,h[cut],b[cut])[:,6:8]; al[cut]=smp(TX,l[h[cut]],uv)[:,3]
        hit=al>110; T[act[hit]]=h[hit]; B[act[hit]]=b[hit]; Dp[act[hit]]=base[act[hit]]+tf[hit]; g=~hit; base[act[g]]+=tf[g]+2e-3; oo[act[g]]+=d[act[g]]*(tf[g]+2e-3)[:,None]; act=act[g]
        if not len(act): break
    return T,B,Dp
from meshoptimizer._loader import lib as _ml
_f=_ml.meshopt_simplifyWithAttributes; vp=ctypes.c_void_p; sz=ctypes.c_size_t; _f.restype=sz; _f.argtypes=[vp,vp,sz,vp,sz,sz,vp,sz,vp,sz,vp,sz,ctypes.c_float,ctypes.c_uint,vp]
def simp(p,at,wt,I,tgt,err):
    if len(I)<=tgt: return I
    I=np.ascontiguousarray(I,np.uint32).ravel(); d=np.zeros(len(I),np.uint32); P=np.ascontiguousarray(p,np.float32); A=np.ascontiguousarray(at,np.float32); W=np.array(wt,np.float32); e=np.zeros(1,np.float32)
    n=_f(d.ctypes.data,I.ctypes.data,len(I),P.ctypes.data,len(P),12,A.ctypes.data,A.shape[1]*4,W.ctypes.data,len(W),None,int(tgt)*3,err,4|8,e.ctypes.data); return d[:n].reshape(-1,3)
def dedupe(V,q):
    k=np.round(V*q).astype(np.int64); _,ix,inv=np.unique(k,axis=0,return_index=True,return_inverse=True); return ix,inv.ravel()
BK=1024
def do(k,seed=0):
    d=R[k]; A=d['A'].astype(np.float64); l=lm[d['m']]; keep=l>=0; A=A[keep]; l=l[keep]; m=d['m'][keep]; w=d['w']; A[...,7]=1-A[...,7]
    for i in np.unique(m):
        if pal[i]>=0: s=m==i; A[s,:,6]=(pal[i]+.5)/8; A[s,:,7]=.5
    A,l=fixup.foreign(k,A,l,w)
    # drop antenna clutter above the roof, find eave / ridge
    rng=np.random.default_rng(seed+1); sc=scene(A[...,:3]); PX=10; ny=int(45*PX); nx=int(np.ceil(w*PX)); X,Y=np.meshgrid((np.arange(nx)+.5)/PX*w/(nx/PX),(np.arange(ny)+.5)/PX); o=np.stack([X.ravel(),Y.ravel(),np.full(nx*ny,3.)],-1); dd=np.zeros_like(o); dd[:,2]=-1
    T,B,Dp=trace(sc,A,l,o,dd); hit=(T>=0).reshape(ny,nx); cov=hit.mean(1); H=(np.flatnonzero(cov>.35).max()+1)/PX; H={'bisW':30.4}.get(k,H); cz=A[...,1].min(1); s=cz<H-.02; A=A[s]; l=l[s]; A,l,FF=fixup.fix(sys.modules[__name__],k,A,l,w,H,rng); sc=scene(A[...,:3])
    # window clusters
    inn=isi[l]; im=(np.isin(T,-1)|False).reshape(ny,nx); TT=T.copy(); lab=np.zeros((ny,nx),np.uint8); T,B,Dp=trace(sc,A,l,o,dd); z=(3-Dp).reshape(ny,nx); lab=((T>=0)&isi[l[np.maximum(T,0)]]).reshape(ny,nx).astype(np.uint8); lab=cv2.morphologyEx(lab,cv2.MORPH_CLOSE,np.ones((5,5),np.uint8)); nl,L=cv2.connectedComponents(lab); rv=rng.random(nl+1)*.98+.01
    dist,nn=cv2.distanceTransformWithLabels((L==0).astype(np.uint8),cv2.DIST_L2,5,labelType=cv2.DIST_LABEL_PIXEL); mp=np.zeros(nn.max()+1,int); mp[nn[L>0]]=L[L>0]; L2=mp[nn]; c=A[...,:3].mean(1); wid=L2[np.clip((c[:,1]*PX).astype(int),0,ny-1),np.clip((c[:,0]/w*nx).astype(int),0,nx-1)]; flag=np.where(inn,1+rv[wid],0.); flag=np.where(FF>0,FF,flag)
    # ---- lod 0
    V=A.reshape(-1,8); lv=np.repeat(l,3); fv=np.repeat(flag,3); K=np.column_stack([V[:,:3]*2000,V[:,3:6]*60,V[:,6:8]*4000,lv*1000,fv*1000]); ix,inv=dedupe(K,1); p=V[ix,:3]; n=V[ix,3:6]; uv=V[ix,6:8]; lay=lv[ix]; fl=fv[ix]; I=inv.reshape(-1,3); n/=np.maximum(np.linalg.norm(n,axis=1,keepdims=True),1e-9)
    n0=len(I); at=np.column_stack([n,uv,lay*1.,fl]); wt=[.35,.35,.35,.25,.25,20,20]; I=simp(p,at,wt,I,0,.006 if n0<50000 else .009); LODS=[]
    u_,inv=np.unique(I,return_inverse=True); I=inv.reshape(-1,3); p,n,uv,lay,fl=[a[u_] for a in(p,n,uv,lay,fl)]
    # tangents
    e1=p[I[:,1]]-p[I[:,0]]; e2=p[I[:,2]]-p[I[:,0]]; t1=uv[I[:,1]]-uv[I[:,0]]; t2=uv[I[:,2]]-uv[I[:,0]]; det=t1[:,0]*t2[:,1]-t2[:,0]*t1[:,1]; sg=np.where(det<0,-1,1); tg=(e1*t2[:,1:]-e2*t1[:,1:])*sg[:,None]; bt=(e2*t1[:,:1]-e1*t2[:,:1])*sg[:,None]; Tn=np.zeros_like(p); Bt=np.zeros_like(p)
    for j in range(3): np.add.at(Tn,I[:,j],tg); np.add.at(Bt,I[:,j],bt)
    Tn-=n*(Tn*n).sum(1,keepdims=True); ln=np.linalg.norm(Tn,axis=1); bd=ln<1e-9; Tn[bd]=np.cross(n[bd],[0.3,1,.2]); Tn/=np.maximum(np.linalg.norm(Tn,axis=1,keepdims=True),1e-9); hs=np.where((np.cross(n,Tn)*Bt).sum(1)<0,-1.,1.)
    # ambient occlusion
    a=np.zeros(len(p)); NR=56; cen=np.zeros_like(p); cn=np.zeros(len(p)); tc=p[I].mean(1)
    for j in range(3): np.add.at(cen,I[:,j],tc); np.add.at(cn,I[:,j],1)
    off=cen/np.maximum(cn,1)[:,None]-p; off*=np.minimum(.03/np.maximum(np.linalg.norm(off,axis=1),1e-9),.35)[:,None]; po=p+off+n*.012; bx=np.cross(n,np.where(np.abs(n[:,1:2])<.9,[[0,1,0]],[[1,0,0]])); bx/=np.linalg.norm(bx,axis=1,keepdims=True); by=np.cross(n,bx)
    for j in range(NR):
        r1=(j+.5)/NR; r2=(j*.61803398875)%1; s=np.sqrt(r1); ph=2*np.pi*(r2+rng.random(len(p))); dr=bx*(s*np.cos(ph))[:,None]+by*(s*np.sin(ph))[:,None]+n*np.sqrt(1-r1); q=sc.run(po.astype(np.float32),dr.astype(np.float32),query='DISTANCE'); a+=np.clip(q/5.,0,1)**.7
    ao=a/NR; print(k,'w %.1f H %.1f'%(w,H),'L0',n0,'->',len(I),'v',len(p),'windows',nl-1,end=' ',flush=True)
    # ---- baked front view, 3x3 supersampled
    S=3; hh=BK; acc=np.zeros((hh,BK,9),np.float32); 
    for sy in range(S):
        for sx in range(S):
            X,Y=np.meshgrid((np.arange(BK)+(sx+.5)/S)/BK*w,(1-(np.arange(hh)+(sy+.5)/S)/hh)*H); o=np.stack([X.ravel(),Y.ravel(),np.full(BK*hh,3.)],-1).astype(np.float32); dd=np.zeros_like(o); dd[:,2]=-1; T,B,Dp=trace(sc,A,l,o,dd); ok=T>=0; t=T[ok]; at_=attrs(A,l,t,B[ok]); c=smp(TX,l[t],at_[:,6:8]); nm=smp(TN,l[t],at_[:,6:8]); nn_=at_[:,3:6]; nn_/=np.maximum(np.linalg.norm(nn_,axis=1,keepdims=True),1e-9)
            # ambient occlusion at the hit
            P_=at_[:,:3]+nn_*.02; an=np.zeros(len(t))
            for j in range(4):
                r1=(j+rng.random(len(t)))/4; ph=2*np.pi*rng.random(len(t)); b1=np.cross(nn_,np.where(np.abs(nn_[:,1:2])<.9,[[0,1,0]],[[1,0,0]])); b1/=np.maximum(np.linalg.norm(b1,axis=1,keepdims=True),1e-9); b2=np.cross(nn_,b1); s=np.sqrt(r1); dr=b1*(s*np.cos(ph))[:,None]+b2*(s*np.sin(ph))[:,None]+nn_*np.sqrt(1-r1)[:,None]; an+=np.clip(sc.run(P_.astype(np.float32),dr.astype(np.float32),query='DISTANCE')/5.,0,1)**.7
            dx=(nm[:,0]/255-.5)*2; dy=-(nm[:,1]/255-.5)*2; tn=nn_.copy(); b1=np.cross([0,1,0],nn_); b1/=np.maximum(np.linalg.norm(b1,axis=1,keepdims=True),.05); tn+=b1*dx[:,None]*.8; tn+=np.cross(nn_,b1)*dy[:,None]*.8; tn/=np.maximum(np.linalg.norm(tn,axis=1,keepdims=True),1e-9)
            F=np.zeros((BK*hh,9),np.float32); lin=(c[:,:3]/255)**2.2; F[ok]=np.column_stack([lin,tn[:,:2],an/4,np.where(isw[l[t]],.5,0)+0*an,np.where(isi[l[t]],1,0),flag[t]%1]); acc+=F.reshape(hh,BK,9)
    acc/=S*S; hole=acc[...,:3].sum(-1)<1e-5; g=np.clip(acc[...,:3],0,1)**(1/2.2); code=np.where(acc[...,7]>.5,1.,acc[...,6]); T0=np.dstack([g,code]); T1=np.dstack([acc[...,3]*.5+.5,acc[...,4]*.5+.5,acc[...,5],acc[...,8]])
    fillm=hole.astype(np.uint8)
    if hole.any():
        _,nn=cv2.distanceTransformWithLabels(fillm,cv2.DIST_L2,5,labelType=cv2.DIST_LABEL_PIXEL); yy,xx=np.nonzero(~hole); mp=np.zeros(nn.max()+1,int); mp[nn[yy,xx]]=yy*BK+xx; T0=T0.reshape(-1,4)[mp[nn]]; T1=T1.reshape(-1,4)[mp[nn]]
    T0=np.clip(T0*255+.5,0,255).astype(np.uint8); T1=np.clip(T1*255+.5,0,255).astype(np.uint8); pl=np.array([168,166,158,128]); T0[-12:,:12]=pl; T1[-12:,:12]=[128,128,210,0]
    cv2.imwrite(OUT+k+'_t0.png',T0[...,[2,1,0,3]]); cv2.imwrite(OUT+k+'_t1.png',T1[...,[2,1,0,3]])
    pf=np.array([np.median((3-trace(sc,A,l,np.stack([np.linspace(.3,w-.3,40),np.full(40,y),np.full(40,3.)],-1).astype(np.float32),np.tile([0,0,-1.],(40,1)))[2])) for y in np.arange(.5,H,.5)]); q_=np.flatnonzero(pf>-.8); eave0=.5+.5*q_.max() if len(q_) else H
    # ---- relief meshes from the depth map
    def relief(step,tgt,err,floor=-.4):
        gx=max(2,int(round(w/step)))+1; gy=max(2,int(round(H/step)))+1; X,Y=np.meshgrid(np.linspace(.004,w-.004,gx),np.linspace(0.02,H-.02,gy)); o=np.stack([X.ravel(),Y.ravel(),np.full(gx*gy,3.)],-1); dd=np.zeros_like(o); dd[:,2]=-1; T,B,Dp=trace(sc,A,l,o.astype(np.float32),dd); z=np.where(T>=0,3-Dp,np.nan).reshape(gy,gx); ii=isi[l[np.maximum(T,0)]].reshape(gy,gx); z=np.where(ii,np.maximum(z,floor),z); z=np.where((Y<eave0-1.5)&(z<-.55),-.55,z) # ARCH passages stay shallow
        ok=~np.isnan(z); z=np.where(ok,z,-6.5)
        X[:,0]=0;X[:,-1]=w;Y[0]=-.35;Y[-1]=H; pv=np.column_stack([X.ravel(),Y.ravel(),z.ravel()]); q=np.arange(gx*gy).reshape(gy,gx); a,b,c_,d_=q[:-1,:-1],q[:-1,1:],q[1:,1:],q[1:,:-1]; okq=ok[:-1,:-1]|ok[:-1,1:]|ok[1:,1:]|ok[1:,:-1]; I=np.concatenate([np.stack([a,b,c_],-1)[okq],np.stack([a,c_,d_],-1)[okq]]); uvv=np.column_stack([X.ravel()/w,1-np.clip(Y.ravel(),0,H)/H]); zero=np.zeros((len(pv),1)); I=simp(pv,zero,[0.],I,tgt,err)
        # caps
        def cap(x,col,sgn):
            P=[];J=[]; zs=z[:,col]; ys=np.linspace(-.35,H,gy); 
            for yy,zz in zip(ys,zs): P+= [[x,yy,-6.5],[x,yy,min(max(zz,-6.5),.55)]]
            for r in range(gy-1): a=2*r; J+=[[a,a+1,a+3],[a,a+3,a+2]] if sgn<0 else [[a,a+3,a+1],[a,a+2,a+3]]
            P=np.array(P); J=np.array(J); J=simp(P,np.zeros((len(P),1)),[0.],J,2,err*1.2); return P,J
        Ps=[pv];Us=[uvv];Is=[I];Ns=[np.zeros(len(pv))]; b=len(pv)
        for x,col,s in((0.,0,-1),(w,-1,1)): P,J=cap(x,col,s); Ps.append(P); Us.append(np.tile([.004,.996],(len(P),1))); Is.append(J+b); Ns.append(np.full(len(P),float(s))); b+=len(P)
        pv=np.concatenate(Ps); uvv=np.concatenate(Us); I=np.concatenate(Is); cp=np.concatenate(Ns); u_,inv=np.unique(I,return_inverse=True); I=inv.reshape(-1,3); pv,uvv,cp=pv[u_],uvv[u_],cp[u_]
        gg=np.cross(pv[I[:,1]]-pv[I[:,0]],pv[I[:,2]]-pv[I[:,0]]); nn=np.zeros_like(pv)
        for j in range(3): np.add.at(nn,I[:,j],gg)
        nn/=np.maximum(np.linalg.norm(nn,axis=1,keepdims=True),1e-9); return dict(p=pv,n=nn,uv=uvv,cap=cp,I=I,z=z,cp=None)
    r1=relief(.2,3600,.045); r2=relief(.45,520,.16); r3=relief(1.3,56,.8)
    # caps for lod 0 in plaster
    rr=relief(.25,1,1.); 
    capm=[]
    for x,col,s in((0.,0,-1),(w,-1,1)):
        zs=rr['z'][:,col]; ys=np.linspace(-.35,H,len(zs)); P=np.array([v for y_,z_ in zip(ys,zs) for v in([x,y_,-6.5],[x,y_,min(max(z_,-6.5),.55)])]); J=np.array([t for r in range(len(zs)-1) for t in(([2*r,2*r+1,2*r+3],[2*r,2*r+3,2*r+2]) if s<0 else ([2*r,2*r+3,2*r+1],[2*r,2*r+2,2*r+3]))]); capm.append((P,simp(P,np.zeros((len(P),1)),[0.],J,2,.03),s))
    b=len(p)
    for P,J,s in capm: nv=len(P); p=np.concatenate([p,P]); n=np.concatenate([n,np.tile([s,0,0],(nv,1))]); uv=np.concatenate([uv,np.column_stack([P[:,2]*s/2.4,-P[:,1]/2.4])]); lay=np.r_[lay,np.full(nv,1)]; fl=np.r_[fl,np.zeros(nv)]; ao=np.r_[ao,np.full(nv,.85)]; Tn=np.concatenate([Tn,np.tile([0,0,s],(nv,1))]); hs=np.r_[hs,np.full(nv,-1.)]; I=np.concatenate([I,J+b]); b+=nv
    u_,inv=np.unique(I,return_inverse=True); I=inv.reshape(-1,3); p,n,uv,lay,fl,ao,Tn,hs=[q[u_] for q in(p,n,uv,lay,fl,ao,Tn,hs)]
    # light grid offsets
    gx=int(np.ceil(w/2.2))+1; gy=int(np.ceil(H/2.4))+1; z=rr['z']; zz=cv2.GaussianBlur(cv2.resize(np.maximum(z,-6).astype(np.float32),(gx*6,gy*6),interpolation=cv2.INTER_AREA),(0,0),4); zg=zz[np.linspace(0,gy*6-1,gy).astype(int)][:,np.linspace(0,gx*6-1,gx).astype(int)]; mxz=cv2.dilate(cv2.resize(np.maximum(z,-6).astype(np.float32),(gx*4,gy*4),interpolation=cv2.INTER_LINEAR),np.ones((5,5))); mg=mxz[np.linspace(0,gy*4-1,gy).astype(int)][:,np.linspace(0,gx*4-1,gx).astype(int)]; zg=np.minimum(np.maximum(zg+.6,0.0*zg+np.minimum(mg+.15,.9)),1.3)
    ey=ny*0+0.
    prof=np.array([np.median(z[int(np.clip(y/H*(z.shape[0]-1),0,z.shape[0]-1))]) for y in np.arange(0,H,.5)]); ea=np.flatnonzero(prof>-.8); eave=ea.max()*.5 if len(ea) else H
    print('L1',len(r1['I']),'L2',len(r2['I']),'L3',len(r3['I']),'grid',gx,gy,'eave %.1f'%eave,flush=True)
    return dict(name=k,w=w,H=H,eave=eave,l0=dict(p=p,n=n,uv=uv,lay=lay,fl=fl,ao=ao,t=Tn,hs=hs,I=I,wall=isw[lay]),l1=r1,l2=r2,l3=r3,g=(gx,gy),zg=zg,nw=nl-1)
if __name__=='__main__':
    ks=sys.argv[1:] or list(R); D=pickle.load(open('modl.pkl','rb')) if os.path.exists('modl.pkl') else {}
    for j,k in enumerate(ks): t=time.time(); D[k]=do(k,j); print('   %.0fs'%(time.time()-t),flush=True); pickle.dump(D,open('modl.pkl','wb'))
