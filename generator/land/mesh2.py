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
    if e.n=='h3': return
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
for e in ED.values():
    for i in runs(e.rst==2): bridge(e,np.arange(max(i[0]-1,0),min(i[-1]+2,len(e.rs))))
    for i in runs(e.rst==1): tunnel(e,np.arange(max(i[0]-1,0),min(i[-1]+2,len(e.rs))))
    if e.c!='B': barriers(e)
if __name__=='__main__':
    for k,v in V.items(): print(k,'verts',v['nv'],'tris',sum(len(i) for i in v['i']))
    print('coll',len(COLL),'tunnel portals',len(TUN),'trim',{k:round(v) for k,v in TRIM.items() if v>40})
    pickle.dump(dict(V={k:{q:(np.concatenate(v[q]) if v[q] else np.zeros((0,3))) for q in('p','n','uv','uv2','c','i')} for k,v in V.items()},COLL=COLL,TUN=TUN,PIER=PIER,TRIM=TRIM,CON=CON,RAILS=RAILS),open('out/mesh.pkl','wb'))
