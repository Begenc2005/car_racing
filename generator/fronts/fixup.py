import numpy as np,cv2
FOREIGN={('rowa','L'):.55,('row','L'):.55,('slim','L'):.6,('bisS','R'):.6,('arc','L'):.42,('arc','R'):.6}
def quad(x0,x1,y0,y1,z0,z1,uv): # front facing, z0 at the bottom, z1 at the top ; uv=(u0,v0,u1,v1) v0 top
    n=np.array([0,z0-z1,y1-y0]); n=n/np.linalg.norm(n); P=[[x0,y0,z0],[x1,y0,z0],[x1,y1,z1],[x0,y1,z1]]; T=[[uv[0],uv[3]],[uv[2],uv[3]],[uv[2],uv[1]],[uv[0],uv[1]]]
    v=[p+list(n)+t for p,t in zip(P,T)]; return [[v[0],v[1],v[2]],[v[0],v[2],v[3]]]
def foreign(k,A,l,w):
    s=np.zeros(len(A),bool); z=A[...,2].min(1)
    for e in 'LR':
        t=FOREIGN.get((k,e)); 
        if t: s|=((A[...,0].max(1)<.95) if e=='L' else (A[...,0].min(1)>w-.95))&(z>t)
    if k=='bisW': s|=((A[...,0].min(1)<1.3)&(A[...,1].max(1)>25.)&np.isin(l,[5,25,30]))|((A[...,0].min(1)<2.)&(A[...,1].min(1)>28.)&(l!=30))
    if s.any(): print('foreign',k,s.sum(),end=' ')
    return A[~s],l[~s]
def solid(mod,A,l,w,H,q=10):
    """depth of the first surface that is really drawn (front faces, or plain walls that get a second side later)"""
    ny,nx=int(H*q),int(w*q); X,Y=np.meshgrid((np.arange(nx)+.5)/nx*w,(np.arange(ny)+.5)/ny*H); o=np.stack([X.ravel(),Y.ravel(),np.full(nx*ny,3.)],-1); dd=np.zeros_like(o); dd[:,2]=-1
    g=np.cross(A[:,1,:3]-A[:,0,:3],A[:,2,:3]-A[:,0,:3])[:,2]; keep=(g>1e-9)|np.isin(l,[0,1,2,3,7,8]); B=A[keep]; lb=l[keep]; T,_,D=mod.trace(mod.scene(B[...,:3]),B,lb,o,dd); z=np.where(T>=0,3-D,-9.).reshape(ny,nx); return z,ny,nx
def fix(mod,k,A,l,w,H,rng):
    q=10; add=[]; al=[]; af=[]
    PL=1; RI=mod.LAY.index('MASTER_Room_Interior')
    z,ny,nx=solid(mod,A,l,w,H); yy=(np.arange(ny)+.5)/q
    med=np.array([np.median(r) for r in z]); e=np.flatnonzero(med>-.8); eave=(e.max()+1)/q if len(e) else H
    # 1. the plain wall of the row between the ground floor windows
    if k in('rowa','row','rowb'):
        z0=float(np.median(z[(yy>8)&(yy<14)][z[(yy>8)&(yy<14)]>-1])); Q=20; zz,n2,m2=solid(mod,A,l,w,H,Q); y2=(np.arange(n2)+.5)/Q; M=((zz<-1.6)&(y2[:,None]>1.5)&(y2[:,None]<6.8)).astype(np.uint8); M=cv2.dilate(M,np.ones((5,5),np.uint8))
        while M.any():
            r0,c0=np.argwhere(M)[0]; c1=c0
            while c1<m2 and M[r0,c1]: c1+=1
            r1=r0
            while r1<n2 and M[r1,c0:c1].all(): r1+=1
            M[r0:r1,c0:c1]=0; x0,x1,y0,y1=c0/m2*w,c1/m2*w,r0/n2*H,r1/n2*H; add+=quad(x0,x1,y0,y1,z0,z0,(x0*.42,-y1*.42,x1*.42,-y0*.42)); al+=[PL]*2; af+=[0]*2
        z,ny,nx=solid(mod,np.concatenate([A,np.array(add)]),np.r_[l,al],w,H) if add else(z,ny,nx)
    # 2. rooms behind panes that have nothing behind them
    h=((z<-1.25)&(yy[:,None]<H-.3)).astype(np.uint8); h[:, :3]=0; h[:,-3:]=0
    for r in range(ny): 
        if (z[r]<-1.25).mean()>.8: h[r]=0
    h=cv2.morphologyEx(h,cv2.MORPH_CLOSE,np.ones((3,3),np.uint8)); n,L,S,_=cv2.connectedComponentsWithStats(h,connectivity=4); c=0
    for i in range(1,n):
        x,y,ww,hh,a=S[i]
        if a<8 or ww<2 or hh<3 or (k=='arc' and hh>40): continue
        if (y+hh)/q>eave-.4 and (ww>24 or hh<.7*ww or hh<6 or y+hh+3>=ny or np.median(z[y+hh+2,x:x+ww])<-6.4): continue
        m=(L==i).astype(np.uint8); ring=(cv2.dilate(m,np.ones((7,7),np.uint8))>0)&(z>-1.25); zr=np.percentile(z[ring],30) if ring.any() else -.4; y0,y1=(y-1)/q,(y+hh+1)/q; x0,x1=(x-1.5)/nx*w,(x+ww+1.5)/nx*w; zq=zr-(.30 if y0>5 else .55)
        if y1>eave: # dormer: the ring is mostly roof
            zf=z[ring]; zq=np.percentile(zf,85)-.35
        rm=max(1,int(round((x1-x0)/3.2)))
        for j in range(rm): a0,a1=x0+(x1-x0)*j/rm,x0+(x1-x0)*(j+1)/rm; u=rng.uniform(0,.25); add+=quad(a0,a1,y0,y1,zq,zq,(u,.08,u+.72,.97)); al+=[RI]*2; af+=[1+rng.random()*.98+.01]*2; c+=1
    # 3. both ends: the wall and the roof run on to the very corner, a hand's breadth behind the real surface
    for e in(0,1):
        cols=z[:,:8] if e==0 else z[:,-8:]; zp=np.array([np.percentile(r[r>-6.4],70) if (r>-6.4).any() else -9. for r in cols]); lo=yy<eave-.3; wall=np.median(zp[lo&(zp>-.8)]) if (lo&(zp>-.8)).any() else -.1
        zp=np.where(lo,wall,np.minimum(zp,wall)); zp=np.where((~lo)&(zp<-6.3),-9,zp)
        up=np.flatnonzero(~lo); 
        for t in range(1,len(up)): zp[up[t]]=min(zp[up[t]],zp[up[t-1]]) if zp[up[t]]>-8.9 else -9.
        seg=[0]; rows=np.flatnonzero(zp>-8.9); 
        if len(rows)==0: continue
        top=rows.max(); pts=np.column_stack([yy[:top+1],zp[:top+1]-.07]).astype(np.float32); ap=cv2.approxPolyDP(pts.reshape(-1,1,2),.06,False).reshape(-1,2); ap[0,0]=-.35
        x0,x1=(0.,.55) if e==0 else (w-.55,w)
        for (ya,za),(yb,zb) in zip(ap[:-1],ap[1:]):
            if yb-ya<1e-3: continue
            zb=max(zb,-6.5); za=max(za,-6.5); add+=quad(x0,x1,ya,yb,za,zb,(x0*.42,-yb*.42,x1*.42,-ya*.42)); al+=[PL if yb<eave+.2 else 9]*2; af+=[0]*2
    print('fix',k,'eave %.1f rooms %d quads %d'%(eave,c,len(add)//2),end=' ')
    return np.concatenate([A,np.array(add)]),np.r_[l,np.array(al,l.dtype)],np.r_[np.zeros(len(A)),af]
