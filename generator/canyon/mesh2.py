from mesh import *
for e in ED.values(): ribbon(e)
PATCH={k:patch(k) for k in NE}
def sweep(k,P,R,Yb,prof,s,uvx,uv2=0.,col=(0,0,0,0),close=False):
    """profile points (lateral, height) swept along a line; hard edges between the profile segments"""
    m=len(s); 
    for j in range(len(prof)-1):
        a,b=prof[j],prof[j+1]; a=[np.broadcast_to(np.asarray(q,float),(m,)) for q in a]; b=[np.broadcast_to(np.asarray(q,float),(m,)) for q in b]
        pa=np.column_stack([P[:,0]+R[:,0]*a[0],Yb+a[1],P[:,1]+R[:,1]*a[0]]); pb=np.column_stack([P[:,0]+R[:,0]*b[0],Yb+b[1],P[:,1]+R[:,1]*b[0]]); G=np.stack([pa,pb],1); t=np.gradient(pa,axis=0); w=pb-pa; n=np.cross(w,t); n/=np.maximum(np.linalg.norm(n,axis=1,keepdims=True),1e-9); L=np.hypot(b[0]-a[0],b[1]-a[1]); u0=uvx[j] if uvx is not None else 0
        emit(k,G.reshape(-1,3),np.repeat(n,2,0),np.stack([np.column_stack([s,np.full(m,u0)]),np.column_stack([s,u0+L])],1).reshape(-1,2),np.full((2*m,2),uv2),np.tile(np.array(col,float),(2*m,1)),grid_idx(m,2)[:,::-1])
def box(k,c,t,sx,sy0,sy1,sz,col=(0,0,0,0),top=1.0,uv2=0.):
    """upright block: centre c (x,z), t = direction of sx; tapered by top"""
    r=np.array([-t[1],t[0]]); Q=[]
    for y,q in((sy0,1.),(sy1,top)):
        for a,b in((-1,-1),(1,-1),(1,1),(-1,1)): v=c+t*a*sx/2*q+r*b*sz/2*q; Q.append((v[0],y,v[1]))
    Q=np.array(Q); F=[(0,1,5,4),(1,2,6,5),(2,3,7,6),(3,0,4,7),(4,5,6,7)]
    for f in F:
        p=Q[list(f)]; n=np.cross(p[1]-p[0],p[2]-p[0]); n/=max(np.linalg.norm(n),1e-9); o=p.mean(0)-np.array([c[0],(sy0+sy1)/2,c[1]]); 
        flip=n@o<0; n=-n if flip else n; w=np.linalg.norm(p[1]-p[0]); h=np.linalg.norm(p[2]-p[1]); emit(k,p,np.tile(n,(4,1)),[(0,0),(w,0),(w,h),(0,h)],np.full((4,2),uv2),np.tile(col,(4,1)),[(0,1,2),(0,2,3)] if flip else [(0,2,1),(0,3,2)])
RAILS=[]; COLL=[]; TUN=[]; LAMP=[]; PIER=[]
def runs(m): 
    l,c=label(m); return [np.where(l==i)[0] for i in range(1,c+1)]
def wall_coll(P,R,Y,u,h0,h1,surf='wall'):
    a=np.column_stack([P[:,0]+R[:,0]*np.asarray(u),Y+h0,P[:,1]+R[:,1]*np.asarray(u)]); b=a.copy(); b[:,1]=Y+h1; G=np.stack([a,b],1).reshape(-1,3); COLL.append((G,grid_idx(len(P),2),surf))
def wbeam(P,R,Y,s,u,sg,mat='rail'):
    u=np.broadcast_to(np.asarray(u,float),(len(s),))
    # corrugated steel band 31 cm high on posts
    o=[(.0,.46),(-.055,.50),(-.055,.555),(.0,.60),(-.0,.625),(-.055,.67),(-.055,.725),(.0,.77)]; pr=[(u+sg*x,y) for x,y in o]; sweep('rail',P,R,Y,pr if sg>0 else pr[::-1],s,np.cumsum([0]+[.06]*7),0.); 
    for q in np.arange(s[0]+1,s[-1]-.5,4.0): c=np.array([np.interp(q,s,P[:,0]),np.interp(q,s,P[:,1])]); rr=np.array([np.interp(q,s,R[:,0]),np.interp(q,s,R[:,1])]); y=np.interp(q,s,Y); box('rail',c+rr*(np.interp(q,s,u)+sg*.12),np.array([-rr[1],rr[0]]),.09,y-.9,y+.72,.13,uv2=1.)
def stonewall(P,R,Y,s,u,sg):
    w=.42; o=[(0,-1.0),(0,.62),(-.03,.62),(-.03,.76),(w+.03,.76),(w+.03,.62),(w,.62),(w,-1.4)]; pr=[(u+sg*x,y) for x,y in o]; sweep('stone',P,R,Y,pr if sg>0 else pr[::-1],s,[0,1.6,1.65,1.8,2.3,2.45,2.5])
def bridge(e,i):
    s=e.rs[i]; P,R,Z,B,HW_=e.rp[i],e.rr[i],e.rz[i],e.rb[i],e.rh[i]; m=len(s); L=s[-1]-s[0]; big=e.c in 'HB'; dep=2.3 if big else 1.5; hw=HW_
    for sg in(-1,1):
        ye=Z-B*sg*hw-e.rcf[i]*hw; pr=[(sg*hw,0.),(sg*hw,.17),(sg*(hw+.95),.17),(sg*(hw+.95),.42),(sg*(hw+1.2),.42),(sg*(hw+1.2),-.42),(sg*(hw*.62),-.70),(sg*hw*.50,-dep)]; sweep('conc',P,R,ye,pr if sg<0 else pr[::-1],s,np.r_[0,np.cumsum([.17,.95,.25,.25,.84,3.,1.5])]); 
        # railing: posts and three tubes
        for h in(.62,.88,1.14): q=.035 if h<1 else .05; c0=sg*(hw+1.07); sweep('rail',P,R,ye,[(c0-q,h-q),(c0+q,h-q),(c0+q,h+q),(c0-q,h+q),(c0-q,h-q)][::-1],s,[0,.1,.2,.3],2.)
        for q in np.arange(s[0]+1,s[-1],2.0): c=np.array([np.interp(q,s,P[:,0]),np.interp(q,s,P[:,1])]); rr=np.array([np.interp(q,s,R[:,0]),np.interp(q,s,R[:,1])]); y=np.interp(q,s,ye); box('rail',c+rr*sg*(hw[0]+1.07),np.array([-rr[1],rr[0]]),.10,y+.40,y+1.18,.07,uv2=2.)
        wall_coll(P,R,ye,sg*(hw[0]+.98),-.6,1.7)
        if big: wbeam(P,R,ye+.17,s,sg*(hw[0]+.45),sg)
    ye=Z; sweep('conc',P,R,ye,[(-hw*.50,-dep-B*0),(hw*.50,-dep)],s,[0])
    ty=ter(P)
    # piers
    sp=46. if big else 30.; k=max(int(round(L/sp)),1); 
    if e.n=='b1': return
    for q in np.linspace(s[0],s[-1],k+1)[1:-1] if k>1 else []:
        c=np.array([np.interp(q,s,P[:,0]),np.interp(q,s,P[:,1])]); rr=np.array([np.interp(q,s,R[:,0]),np.interp(q,s,R[:,1])]); y=np.interp(q,s,Z)-dep; g=float(ter(c)[0]); t=np.array([rr[1],-rr[0]])
        if y-g<2: continue
        clash=min([np.hypot(*(ED[o].p-c).T).min()-ED[o].hw[0]-2.2 for o in ED if o!=e.n and abs(ED[o].z[np.hypot(*(ED[o].p-c).T).argmin()]-y)>2] or [9]); 
        if clash<0: continue
        box('conc',c,rr,hw[0]*1.05,y-1.3,y+.05,1.7 if big else 1.3,top=1.0); box('conc',c,rr,hw[0]*.78,min(g,0 if g<0 else g)-3.,y-1.25,1.5 if big else 1.1,top=.86); PIER.append([*c.tolist(),g,y])
def tunnel(e,i):
    s=e.rs[i]; P,R,Z,B,hw=e.rp[i],e.rr[i],e.rz[i],e.rb[i],e.rh[i]; w=hw[0]+1.15; H_=5.9 if e.c!='H' else 6.8; Rr=w; a=np.linspace(0,np.pi,15); arch=[(w*math.cos(t),2.6+(H_-2.6)*math.sin(t)) for t in a]; ye=Z
    pr=[(hw[0],-.25),(hw[0],.16),(w,.16)]+arch+[(-w,.16),(-hw[0],.16),(-hw[0],-.25)]; L=np.r_[0,np.cumsum([math.hypot(pr[j+1][0]-pr[j][0],pr[j+1][1]-pr[j][1]) for j in range(len(pr)-1)])]; sweep('conc',P,R,ye,pr[::-1],s,(L[-1]-L[::-1])[:-1],1.,(0,1,0,0))
    for sg in(-1,1): wall_coll(P,R,ye,sg*(w-.02),-.5,5.)
    for q in np.arange(s[0]+4,s[-1]-2,9.0):
        for lx in(-w*.42,w*.42):
            j=[np.interp(q+dq,s,Z) for dq in(-.9,.9)]; c=[np.array([np.interp(q+dq,s,P[:,0]),np.interp(q+dq,s,P[:,1])]) for dq in(-.9,.9)]; rr=np.array([np.interp(q,s,R[:,0]),np.interp(q,s,R[:,1])]); hy=2.6+(H_-2.6)*math.sin(math.acos(.42))-.10; p=[(c[0]+rr*(lx-.16),j[0]),(c[0]+rr*(lx+.16),j[0]),(c[1]+rr*(lx+.16),j[1]),(c[1]+rr*(lx-.16),j[1])]; emit('lamp',[(v[0],y+hy,v[1]) for v,y in p],np.tile([0,-1.,0],(4,1)),[(0,0),(1,0),(1,1),(0,1)],np.zeros((4,2)),np.ones((4,4)),[(0,2,1),(0,3,2)]); emit('lamp',[(v[0],y+hy,v[1]) for v,y in p],np.tile([0,-1.,0],(4,1)),[(0,0),(1,0),(1,1),(0,1)],np.zeros((4,2)),np.ones((4,4)),[(0,1,2),(0,2,3)])
    # portals: a wall with the opening cut out, wings, a cornice
    for end,out in((0,-1),(-1,1)):
        c=P[end]; r=R[end]; t=np.array([r[1],-r[0]])*out; y=Z[end]; WW=w+4.6; HH=H_+2.7; n3=np.array([t[0],0,t[1]]); ar=[(w,-1.2)]+arch+[(-w,-1.2)]; ou=[(WW,-1.2)]
        for (ax,ay) in arch: 
            f=1e9
            if abs(ax)>1e-6: f=min(f,WW/abs(ax))
            f=min(f,(HH-0)/max(ay,1e-6)); ou.append((ax*f,min(ay*f,HH)))
        ou.append((-WW,-1.2)); f0=t*.35
        A=np.array([[c[0]+r[0]*u+f0[0],y+v,c[1]+r[1]*u+f0[1]] for u,v in ar]); O=np.array([[c[0]+r[0]*u+f0[0],y+v,c[1]+r[1]*u+f0[1]] for u,v in ou]); G=np.stack([A,O],1).reshape(-1,3); uv=np.stack([np.array(ar),np.array(ou)],1).reshape(-1,2); ix=grid_idx(len(ar),2); nn=np.cross(G[ix[:,1]]-G[ix[:,0]],G[ix[:,2]]-G[ix[:,0]]).sum(0)@n3
        emit('stone',G,np.tile(n3,(len(G),1)),uv,np.full((len(G),2),1.),np.zeros((len(G),4)),ix if nn<0 else ix[:,::-1])
        for ring,rw in((ar,0.),):  # reveal of the arch
            A2=A-np.array([f0[0],0,f0[1]])*2.4; G=np.stack([A,A2],1).reshape(-1,3); mid=A.mean(0); ix=grid_idx(len(ar),2); nr=np.gradient(A,axis=0); nr=np.cross(nr,n3); nr/=np.maximum(np.linalg.norm(nr,axis=1,keepdims=True),1e-9); nr=np.where(((mid-A)*nr).sum(1,keepdims=True)<0,-nr,nr); emit('conc',G,np.repeat(nr,2,0),np.repeat(np.array(ar),2,0),np.zeros((len(G),2)),np.zeros((len(G),4)),np.r_[ix,ix[:,::-1]])
        cc=c+t*.18; box('stone',cc,r,2*WW+.8,y+HH,y+HH+.55,1.5,uv2=1.); box('stone',cc-t*.7,r,2*WW,y+HH-3.,y+HH,1.0,uv2=1.) 
        for sg in(-1,1):
            q=c+r*sg*(WW-.35)+t*3.2; box('stone',q,t,7.0,y-1.6,y+HH*.62,.7,uv2=1.)
        TUN.append([float(c[0]),float(y),float(c[1]),float(t[0]),float(t[1]),float(w),float(H_),e.n])
def barriers(e):
    s,P,R,Z,B,hw=e.rs,e.rp,e.rr,e.rz,e.rb,e.rh; free=(e.rst==0)
    for sg in(-1,1):
        q=P+R*(sg*(hw+7.5))[:,None]; q2=P+R*(sg*(hw+14))[:,None]; ye=Z-B*sg*hw; drop=np.maximum(ye-ter(q)-1.2,(ye-ter(q2)-2.2)*.8); curveout=np.clip(-sg*e.rk*18,0,1) if hasattr(e,'rk') else 0; need=(drop>(1.3 if e.c in 'HBK' else 1.7))&free
        if e.c in 'TSR': continue
        g=int(14/(s[1]-s[0]+1e-9)) if len(s)>1 else 4; need=np.convolve(need,np.ones(2*g+1),'same')>0; need&=free
        # no barrier into another road
        for o in ED.values():
            if o is e: continue
            dd,_=cKDTree(o.p).query(P+R*(sg*(hw+1.2))[:,None]); need&=(dd>o.hw[0]+1.0)|(np.abs(o.z[cKDTree(o.p).query(P)[1]]-Z)>5)
        for i in runs(need):
            if s[i[-1]]-s[i[0]]<18: continue
            i=np.r_[max(i[0]-1,0) if e.rst[max(i[0]-1,0)]==2 else i[0],i[1:]]; u=sg*(hw[i]+.75); Y=(Z-B*sg*hw-e.rcf*hw)[i]-.05
            if e.c in 'M' : stonewall(P[i],R[i],Y,s[i],u,sg); wall_coll(P[i],R[i],Y,u,-.4,1.3)
            elif e.c=='G': RAILS.append((P[i],R[i],Y,s[i],u,sg)); wall_coll(P[i],R[i],Y,u,-.4,1.1)
            else: wbeam(P[i],R[i],Y,s[i],u,sg); wall_coll(P[i],R[i],Y,u,-.4,1.2)
from scipy.ndimage import gaussian_filter as _gf
CAVE=('x1a',610.,800.)     # the hall in the mountain: from, to (metres along the old mine road)
def rocktunnel(e,i):
    """driven by hand: no two metres alike. The mine has timber near its mouths and opens into a hall"""
    s=e.rs[i]; P,R,Z,hw=e.rp[i],e.rr[i],e.rz[i],e.rh[i]; rng=np.random.default_rng(sum(map(ord,e.n))+int(s[0])); S=np.arange(s[0],s[-1]+.01,1.5); I=lambda q:np.interp(S,s,q); p=np.column_stack([I(P[:,0]),I(P[:,1])]); r=np.column_stack([I(R[:,0]),I(R[:,1])]); r/=np.hypot(*r.T)[:,None]; z=I(Z); m=len(S); na=34; a=np.linspace(-.12,np.pi+.12,na)
    b=np.zeros(m)
    if e.n==CAVE[0]: u=np.clip((S-CAVE[1])/(CAVE[2]-CAVE[1]),0,1); b=np.sin(np.pi*u)**.55
    n1=_gf(rng.standard_normal((m,na)),(2.2,1.6))*3.2; n2=_gf(rng.standard_normal((m,na)),(.7,.7))*1.1; n3=_gf(rng.standard_normal((m,na)),(9,4))*9.
    w=hw[0]+1.25+b*21.; H_=5.0+b*14.; x=np.cos(a)[None]*w[:,None]; x=x+b[:,None]*6.*np.sign(1)*0; y=.35+np.maximum(np.sin(a),-.2)[None]**1*(H_[:,None]-.35); dsp=(n1*.34+n2*.16+n3*.10*(1+4*b[:,None]))*np.clip((a+.12)/.5,0,1)*np.clip((np.pi+.12-a)/.5,0,1); x=x*(1+dsp/w[:,None]*.9); y=y*(1+dsp/H_[:,None]*.9); y[:,0]=-.8-b*20.; y[:,-1]=-.8; gd=(np.abs(x)<hw[0]+.5)&(y<4.4); y=np.where(gd,np.maximum(y,4.4),y)
    G=np.stack([p[:,None,0]+r[:,None,0]*x,z[:,None]+y,p[:,None,1]+r[:,None,1]*x],-1); n=grid_nrm(G); cen=np.column_stack([p[:,0],z+2.,p[:,1]])[:,None]; n=np.where(((cen-G)*n).sum(-1,keepdims=True)<0,-n,n); ix=grid_idx(m,na); q=G.reshape(-1,3); fn=np.cross(q[ix[0,1]]-q[ix[0,0]],q[ix[0,2]]-q[ix[0,0]]); ix=ix if fn@n.reshape(-1,3)[ix[0,0]]<0 else ix[:,::-1]
    emit('rock',q,n.reshape(-1,3),np.stack([np.repeat(S[:,None],na,1),y],-1).reshape(-1,2),np.stack([np.repeat(b[:,None],na,1),np.ones((m,na))],-1).reshape(-1,2),np.tile([0,1.,0,0],(m*na,1)),ix); COLL.append((q.copy(),ix.copy(),'wall'))
    for sg in(-1,1):     # floor between the road and the wall
        k=9; t=np.linspace(0,1,k)[None]; u=sg*(hw[0]-.10+(w+.6-hw[0]+.10)[:,None]*t); f=_gf(rng.standard_normal((m,k)),(1.5,1.))*.35; pool=(sg>0)*b[:,None]*np.clip((t-.18)/.25,0,1)*2.4; deep=(sg>0)*b[:,None]*np.clip((t-.22)/.12,0,1)*17.; yy=-.10-pool+np.abs(f)*np.minimum(t*3,1)*(.5+b[:,None])*(t>.01); C_=np.stack([p[:,None,0]+r[:,None,0]*u,z[:,None]+yy,p[:,None,1]+r[:,None,1]*u],-1).reshape(-1,3); G=np.stack([p[:,None,0]+r[:,None,0]*u,z[:,None]+yy-deep,p[:,None,1]+r[:,None,1]*u],-1); n=grid_nrm(G); n=np.where(n[...,1:2]<0,-n,n); ix=grid_idx(m,k); q=G.reshape(-1,3); fn=np.cross(q[ix[0,1]]-q[ix[0,0]],q[ix[0,2]]-q[ix[0,0]]); ix=ix if fn[1]<0 else ix[:,::-1]; emit('rock',q,n.reshape(-1,3),np.stack([np.repeat(S[:,None],k,1),u],-1).reshape(-1,2),np.stack([np.repeat(b[:,None],k,1),np.zeros((m,k))],-1).reshape(-1,2),np.tile([0,1.,0,0],(m*k,1)),ix); COLL.append((C_,ix.copy(),'ground'))
    for end,out in((0,-1),(-1,1)):    # mouth: the last ring turned outwards, so that it sits in the slope like a collar of rock
        t=np.array([r[end][1],-r[end][0]])*out; rg=np.column_stack([p[end][0]+r[end][0]*x[end],z[end]+y[end],p[end][1]+r[end][1]*x[end]]); L=[rg]
        for k,(f,o) in enumerate(((1.06,.55),(1.28,.62),(1.55,.30),(1.95,-3.2))): j=rng.normal(0,.16*(k+1),na); q=np.column_stack([p[end][0]+r[end][0]*x[end]*(f+j*.3),z[end]+np.maximum(y[end],-.8)*(1+(f-1)*.85)+np.where(y[end]>0,j,0)-.0*k,p[end][1]+r[end][1]*x[end]*(f+j*.3)]); q[:,0]+=t[0]*(o+j*.5); q[:,2]+=t[1]*(o+j*.5); L.append(q)
        G=np.array(L); n=grid_nrm(G); d=np.array([t[0],.35,t[1]]); n=np.where((n@d)[...,None]<0,-n,n); ix=grid_idx(5,na); q=G.reshape(-1,3); fn=np.cross(q[ix[:,1]]-q[ix[:,0]],q[ix[:,2]]-q[ix[:,0]]).sum(0); ix=ix if fn@d<0 else ix[:,::-1]; emit('rock',q,n.reshape(-1,3),np.zeros((len(q),2)),np.zeros((len(q),2))+[0,2.],np.zeros((len(q),4)),ix)
        TUN.append([float(p[end][0]),float(z[end]),float(p[end][1]),float(t[0]),float(t[1]),float(w[end]),4.6,e.n])
    if e.n[0]=='x':       # timber sets
        L=S[-1]-S[0]
        for q in np.r_[np.arange(2.,min(130.,L/3),5.5),L-np.arange(2.,min(130.,L/3),5.5)]:
            j=int(round(q/1.5)); 
            if b[min(j,m-1)]>.02: continue
            c,rr,y0=p[j],r[j],z[j]; t=np.array([rr[1],-rr[0]]); tilt=rng.normal(0,.05)
            for sg in(-1,1): box('wood',c+rr*sg*(hw[0]+.62)+t*tilt,rr,.26,y0-.5,y0+4.25,.26,uv2=float(rng.random()))
            box('wood',c,rr,2*hw[0]+2.1,y0+4.2,y0+4.50,.30,uv2=float(rng.random())); WOOD.append([float(c[0]),float(y0),float(c[1])])
WOOD=[]
for e in ED.values():
    for i in runs(e.rst==2): bridge(e,np.arange(max(i[0]-1,0),min(i[-1]+2,len(e.rs))))
    for i in runs(e.rst==1): (rocktunnel if e.c in 'STG' else tunnel)(e,np.arange(max(i[0]-1,0),min(i[-1]+2,len(e.rs))))
    if e.c!='B': barriers(e)
if __name__=='__main__':
    for k,v in V.items(): print(k,'verts',v['nv'],'tris',sum(len(i) for i in v['i']))
    print('coll',len(COLL),'tunnel portals',len(TUN),'trim',{k:round(v) for k,v in TRIM.items() if v>40})
    pickle.dump(dict(WOOD=WOOD,V={k:{q:(np.concatenate(v[q]) if v[q] else np.zeros((0,3))) for q in('p','n','uv','uv2','c','i')} for k,v in V.items()},COLL=COLL,TUN=TUN,PIER=PIER,TRIM=TRIM,CON=CON,RAILS=RAILS),open('out/mesh.pkl','wb'))
