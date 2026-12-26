import numpy as np,json,pickle,collections,time,sys; from fr import *; from ray import local,near,cast,tex,samp
MODS={'arc':('arc',19.2,35.2),'bank':('bank',.1,38.15),'bankS':('bank',.1,24.35),'bankW':('bank',.1,13.75),'slim':('slim',-2.7,6.75),'bisS':('bisS',4.7,18.3),'bisW':('bisW',-.75,8.8),'c9':('c9',.1,14.6),'s14':('s14',.1,14.9),'cream':('cream',.2,19.2),'hotelA':('hotelA',.0,15.6),'hotelB':('hotelB',2.4,33.6),'hotelC':('hotelB',17.7,33.6),'rowa':('row',1.0,10.2),'rowb':('row',10.2,15.25),'rowc':('row',15.3,24.75),'row':('row',1.0,24.75),'shopA':('shopA',.9,20.2),'shopB':('shopB',.1,19.3),'villa':('villa',-1.6,12.9),'west2':('west2',.1,14.8)}
ZB=-6.5
def clip(A,ax,val,sgn): # A: T,3,D attributes (pos first) keep sgn*(pos[ax]-val)>=0 ; returns arrays + source index
    d=sgn*(A[...,ax]-val); inn=(d>=0).sum(1); keep=np.where(inn==3)[0]; part=np.where((inn>0)&(inn<3))[0]; out=[A[keep]]; src=[keep]; X=[];Y=[]
    for t in part:
        poly=[]; v=A[t]; dd=d[t]
        for i in range(3):
            j=(i+1)%3
            if dd[i]>=0: poly.append(v[i])
            if (dd[i]>=0)!=(dd[j]>=0): f=dd[i]/(dd[i]-dd[j]); poly.append(v[i]+(v[j]-v[i])*f)
        for i in range(1,len(poly)-1): X.append([poly[0],poly[i],poly[i+1]]); Y.append(t)
    if X: out.append(np.array(X)); src.append(np.array(Y))
    return np.concatenate(out),np.concatenate(src)
def build(k):
    fk,x0,x1=MODS[k]; f=FR[fk]; sel=near(f); q,nr=local(f,sel); u=U[sel]; m=M[sel]; o=O[sel]; g=G[sel]; gn=g[:,:2]@f[2]; cz=q[...,2].mean(1); cx=q[...,0].mean(1)
    # wrong facing objects: vote with front visible hits
    n=1200000; rg=np.random.default_rng(1); r=cast(q,rg.uniform(x0,x1,n),rg.uniform(0,30,n),2.6); h=r['primID']; h=h[h>=0]; tot=np.bincount(o[h],minlength=len(ON)).astype(float); neg=np.bincount(o[h],weights=(gn[h]<-.25),minlength=len(ON)); fz=np.bincount(o[h],weights=cz[h],minlength=len(ON))/np.maximum(tot,1)
    flip=(neg>.45*tot)&(tot>20); bad=flip&(fz>.75); fl=flip&~bad; nr=np.where(fl[o][:,None,None],-nr,nr); ok=~bad[o]
    A=np.concatenate([q,nr,u],-1)[ok]; m=m[ok]; o=o[ok]
    for ax,v,s in((0,x0,1),(0,x1,-1),(2,ZB,1),(2,2.45,-1),(1,-.35,1)): A,si=clip(A,ax,v,s); m=m[si]; o=o[si]
    A[...,0]-=x0; w=x1-x0
    # winding follows the normals
    gg=np.cross(A[:,1,:3]-A[:,0,:3],A[:,2,:3]-A[:,0,:3]); s=(gg*A[...,3:6].mean(1)).sum(1)<0; A[s]=A[s][:,[0,2,1]]; ar=np.linalg.norm(gg,axis=1)/2; e=ar>1e-7; A=A[e]; m=m[e]; o=o[e]; ar=ar[e]
    # visibility from the street
    from embreex import rtcore_scene as rtcs; from embreex.mesh_construction import TriangleMesh
    sc=rtcs.EmbreeScene(); TriangleMesh(sc,A[...,:3].astype(np.float32)); cnt=np.zeros(len(A)); pr=np.sqrt(ar); pr/=pr.sum(); cp=np.cumsum(pr); H=A[...,1].max()
    for it in range(7):
        n=1000000; t=np.minimum(np.searchsorted(cp,rg.random(n)),len(A)-1) if it<6 else rg.integers(0,len(A),n); b=rg.random((n,2)); b=np.where((b.sum(1)>1)[:,None],1-b,b); T=A[t][...,:3]; tg=T[:,0]+(T[:,1]-T[:,0])*b[:,:1]+(T[:,2]-T[:,0])*b[:,1:]
        org=np.stack([rg.uniform(-28,w+28,n),np.where(rg.random(n)<.6,rg.uniform(.5,3.5,n),rg.uniform(.5,H,n)),2.6+rg.random(n)**1.6*30],-1); d=tg-org; h=sc.run(org.astype(np.float32),d.astype(np.float32)); h=h[h>=0]; cnt+=np.bincount(h,minlength=len(A))
    vis=cnt>0
    return dict(A=A[vis].astype(np.float32),m=m[vis],o=o[vis],w=w,h=H,name=k),len(A)
if __name__=='__main__':
    R=pickle.load(open('mods.pkl','rb')) if len(sys.argv)>1 else {}; mc=collections.Counter()
    for k in (sys.argv[1:] or MODS):
        t=time.time(); d,n0=build(k); R[k]=d; a=d['A']; ar=np.linalg.norm(np.cross(a[:,1,:3]-a[:,0,:3],a[:,2,:3]-a[:,0,:3]),axis=1)/2
        for q in np.unique(d['m']): mc[MN[q]]+=ar[d['m']==q].sum()
        print(k,'w %.1f h %.1f'%(d['w'],d['h']),n0,'->',len(a),'%.0fs'%(time.time()-t),flush=True)
    pickle.dump(R,open('mods.pkl','wb')); print(len(mc)); print(mc.most_common())
