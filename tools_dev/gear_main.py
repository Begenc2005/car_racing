exec(open('/home/claude/tools/gear_cars.py').read())
from trimesh.ray.ray_pyembree import RayMeshIntersector as RI
MAKER=dict(kestrel='NORDEN',vulcan='IRONSIDE',sovereign='GOURAMI',toygar='ANKA',meltem='LODOS',nocturne='UMBRA',falcone='SCUDERI',vesper='HELIX',basilisk='ATHERIS',solaris='AETHER',akhal='GARAGUM',samum='MERGEN',alabay='TURAN',gaplan='KOPET',jeren='SAHRA',yildirim='MERIDIAN')
# rim: new design or None (keep); cap: (radius, height) on a kept rim; lock: centre-lock on a kept rim; drop: old parts (material, highest a, largest r); R1: largest disc
SPK=('rim','rim_dark','chrome#lug')
CAR=dict(
 kestrel=dict(rim=rim_y10,drop=[('chrome',9,9),('rim',9,9)],R1=.196,pots=(3,2)),
 vulcan=dict(rim=None,drop=[('rim_dark',9,9),('rim',.030,.222)],cap='auto',R1=.196,pots=(3,2)),
 sovereign=dict(rim=rim_blade,drop=[('rim',9,9),('rim_dark',9,9)],R1=.198,pots=(3,2)),
 toygar=dict(rim=None,drop=[('matte_black',9,9)],cap='auto',R1=.215,pots=(3,2)),
 meltem=dict(rim=rim_mesh,drop=[('rim',9,9),('rim_dark',9,9)],R1=.215,pots=(3,2)),
 nocturne=dict(rim=None,drop=[('rim_dark',9,9)],R1=.232,pots=(3,2)),
 falcone=dict(rim=None,drop=[],lock=.046,R1=.212,pots=(3,2)),
 vesper=dict(rim=None,drop=[],cap='auto',R1=.215,pots=(3,2)),
 basilisk=dict(rim=None,drop=[('rim_dark',.035,.215)],R1=.212,pots=(3,2)),
 solaris=dict(rim=rim_race,drop=[('rim',9,9)],R1=.205,pots=(3,3)),
 akhal=dict(rim=None,drop=[('rim_dark',9,9),('chrome',9,.05)],cap='auto',R1=.222,pots=(3,2)),
 samum=dict(rim=None,drop=[('accent',9,9),('rim_dark',9,9),('chrome',9,9)],R1=.222,pots=(3,3)),
 alabay=dict(rim=None,drop=[],R1=.215,pots=(3,2)),
 gaplan=dict(rim=None,drop=[('rim_dark',9,9)],cap='auto',R1=.195,pots=(3,2)),
 jeren=dict(rim=None,drop=[],R1=.170,pots=(3,2)),
 yildirim=dict(rim=None,drop=[],R1=.165,pots=(3,3)))
rng=np.random.default_rng(5)
def ao(P,N,occ,dist=.16,K=64,bias=6e-4,floor=.0):
    n=len(P); s=np.zeros(n); 
    for k in range(K):
        u=rng.normal(size=(n,3)); u/=np.linalg.norm(u,axis=1)[:,None]; d=u+N*1.0002; d/=np.linalg.norm(d,axis=1)[:,None]+1e-9; o=P+N*bias; loc,ri,_=occ.intersects_location(o,d,multiple_hits=False); h=np.zeros(n); h[ri]=np.clip(1-np.linalg.norm(loc-o[ri],axis=1)/dist,0,1)**.5; s+=1-h
    return np.clip(s/K,floor,1)
def sink(P,N,f,B):      # what lies on the lathe-turned barrel dives under it; only spokes, hub and fillets stay in sight
    r,t,a=polar(P); d=B(r,a); q=1-np.clip((d-.00006)/.0005,0,1); P=P-N*(q*.0014)[:,None]; f=f[~((q[f]>.98).all(1))]; return P,N,f
def sub(g,q,f):
    u=np.unique(f); mp=np.zeros(int(u.max())+1,np.int64); mp[u]=np.arange(len(u)); at={}
    for k,i in q['attributes'].items():
        a=g.j['accessors'][i]; x=np.array(g.arr(i))[u]; j=dict(a); j.update(count=len(u))
        if k=='POSITION': j['min']=x.min(0).tolist(); j['max']=x.max(0).tolist()
        g.j['accessors'].append(j); n=len(g.j['accessors'])-1; g.new[n]=(x,34962); at[k]=n
    return dict(q,attributes=at,indices=g.put(mp[f].ravel().astype('<u4'),'SCALAR',tgt=34963))
KIND={'rim':0,'accent':0,'rim_dark':1,'gloss_black':1,'matte_black':1,'chrome':2,'chrome_dark':1}
def spin_profile(L,R):      # what a fast wheel looks like: share of the turn that is metal, where its face lies, what it is made of
    V,F=cat([(np.asarray(P,float),f) for _,P,f in L]); kd=np.concatenate([np.full(len(f),KIND.get(m,1)) for m,_,f in L]); X=RI(trimesh.Trimesh(V,F,process=False)); rs=np.linspace(.012,R,40); th=np.arange(720)*2*PI/720
    rr,tt=[x.ravel() for x in np.meshgrid(rs,th,indexing='ij')]; o=cart(rr,tt,np.full(len(rr),.6)); loc,ri,ti=X.intersects_location(o,np.tile([1.,0,0],(len(o),1)),multiple_hits=False); k=ri//720; cv=np.bincount(k,minlength=40)/720; a=np.bincount(k,-loc[:,0],minlength=40)/np.maximum(np.bincount(k,minlength=40),1); sh=np.stack([np.bincount(k,kd[ti]==i,minlength=40)/np.maximum(np.bincount(k,minlength=40),1) for i in range(3)],1)
    ok=cv>.02; a=np.interp(rs,rs[ok],a[ok]); a=np.convolve(np.pad(a,2,'edge'),[.1,.2,.4,.2,.1],'valid'); return rs,a,cv,sh
def spin_mesh(g,L,R,seg=64):
    rs,a,cv,sh=spin_profile(L,R); t=np.arange(seg+1)*2*PI/seg; n=len(rs); V=np.concatenate([cart(np.full(seg+1,r),t,np.full(seg+1,z)) for r,z in zip(rs,a)]); d=np.gradient(a,rs); l=np.sqrt(1+d*d); N=np.concatenate([np.stack([np.full(seg+1,-1/q),-e/q*np.cos(t),-e/q*np.sin(t)],1) for e,q in zip(d,l)]); f=[]
    for i in range(n-1):
        for k in range(seg): p=i*(seg+1)+k; f+=[[p,p+1,p+seg+2],[p,p+seg+2,p+seg+1]]
    f=np.array(f); fn=np.cross(V[f[0,1]]-V[f[0,0]],V[f[0,2]]-V[f[0,0]]); f=f if fn@N[0]>0 else f[:,::-1]; p=g.prim('rimspin',V.astype(np.float32),N.astype(np.float32),f); C=np.repeat(np.concatenate([sh,cv[:,None]],1),seg+1,0); p['attributes']['COLOR_0']=g.put(np.round(np.clip(C,0,1)*65535).astype('<u2'),'VEC4',norm=True); return p
def build(cid):
    C=CAR[cid]; src=SRC+cid+'.glb'; g=Glb(src if os.path.exists(src) else G+cid+'.glb'); 
    if not os.path.exists(SRC+'orig_'+cid+'.glb') : open(SRC+'orig_'+cid+'.glb','wb').write(open(G+cid+'.glb' if not os.path.exists(src) else src,'rb').read())
    g=Glb(SRC+'orig_'+cid+'.glb'); meta=json.load(open(META+cid+'.json')); meta['cth']=[0,0]; base=lambda q: re.sub(r'\.\d+$','',g.j['materials'][q['material']]['name'])
    for m in g.j['materials']: m['name']=re.sub(r'\.\d+$','',m['name'])
    two=g.node('wheel_f') is not None; out=[]
    for ax,(wn,cn) in enumerate((('wheel_f','cal_f'),('wheel_r','cal_r'))):
        i=g.node(wn); i=g.node('wheel_r') if i is None else i; prims=g.j['meshes'][g.j['nodes'][i]['mesh']]['primitives'] if two or ax==0 else keep0; rad=meta['rf' if ax==0 else 'rr']
        if ax==0 and not two: keep0=prims
        keep=[];kv=[];ty=None
        for q in prims:
            m=base(q); P=np.array(g.arr(q['attributes']['POSITION'])); f=np.array(g.arr(q['indices'])).reshape(-1,3); 
            if m.startswith('tyre'): ty=P if ty is None or m!='tyretread' else ty; keep.append(dict(q,attributes=dict(q['attributes']))); kv.append((m,P,f)); continue
            if m=='disc': continue
            r,t,a=polar(P[f].mean(1)); kill=np.zeros(len(f),bool); rm=np.hypot(P[f][...,1],P[f][...,2]).max(1)
            for dm,amax,rmax in C['drop']:
                if dm!=m: continue
                if amax<9:    # whole separate pieces that lie behind the spokes
                    T=trimesh.Trimesh(P,f,process=False); T.merge_vertices(merge_tex=True,merge_norm=True,digits_vertex=5); cc=trimesh.graph.connected_component_labels(T.face_adjacency,node_count=len(f)); ma=np.full(cc.max()+1,-9.); np.maximum.at(ma,cc,polar(P[f])[2].max(1)); mr=np.zeros(cc.max()+1); np.maximum.at(mr,cc,rm); kill|=(ma[cc]<amax)&(mr[cc]<rmax); print('drop',m,int(kill.sum()),'of',len(f))
                else: kill|=(a<amax)&(rm<rmax)
            if kill.all(): continue
            f=f[~kill]; kv.append((m,P,f)); q=dict(q); q['attributes']=dict(q['attributes'])
            if kill.any(): q['indices']=g.put(f.ravel().astype('<u4'),'SCALAR',tgt=34963)
            keep.append(q)
        r,t,a=polar(ty); R=float(r.min()); 
        def side(x,s): k=np.abs(r-x)<.012; return float((a[k]*s).max()*s) if k.any() else float((a*s).max()*s)
        Af=side(R+.013,1)+.0035; Ab=side(R+.013,-1)-.002; new=[]; D=None
        if C['rim']:
            D=C['rim'](R,Af,Ab); B0=barrel(R,Af,Ab); P,f=mesh(D['F'],(D['r0'],R+.0215),None,(Ab-.004,Af+.006),h=float(os.environ.get('H','.0010')),n=D['n'],target=D['tris']); new.append(('rim#barrel',*barrel_mesh(R,Af,Ab),40))
            if D['split']:
                g_=lambda P:D['split'](*polar(P)); fn=np.cross(P[f[:,1]]-P[f[:,0]],P[f[:,2]]-P[f[:,0]]); P2,fa,fb=split(P,f,g_(P)); new+=[('rim',P2,fa,30,D['F'],B0),('rim_dark',P2,fb,38,D['F'],B0)]
            else: new.append(('rim',P,f,38,D['F'],B0))
            sp=np.concatenate([P[f].mean(1),P]); hub=D['hub']; lk=D.get('lock')
            if D['lug']:
                n,rl,al,off=D['lug']; B=[cyl(cart(np.array(rl),np.array(off+2*PI*k/n),np.array(al-.004)),[-1,0,0],.0088,.0185,hexa=True,bev=.0016) for k in range(n)]+[cyl(cart(np.array(rl),np.array(off+2*PI*k/n),np.array(al-.004)),[-1,0,0],.0112,.0095,16) for k in range(n)]; new.append(('chrome#lug',*cat(B),30))
        else:
            sp=np.concatenate([np.concatenate([P[f].mean(1),P[f].reshape(-1,3)]) for m,P,f in kv if not m.startswith('tyre')]); hub=lk=None; rr,_,aa=polar(sp)
            if C.get('cap'): fr=aa[(rr>.030)&(rr<.042)].max(); top=aa[rr<.034].max(); hub=(.0330,max(fr,top-.004)); print('cap',cid,wn,'front %.3f top %.3f'%(fr,top))
            if C.get('lock'): fr=aa[(rr>.040)&(rr<.055)].max(); lk=(C['lock'],fr-.020); print('lock',cid,wn,'front %.3f'%fr)
        rr,_,aa=polar(sp); R1=min(C['R1']*(1 if ax==0 else .965),R-.046); z=(rr>.115)&(rr<R1+.016); back=float(aa[z].min()); inner=float(rr[(aa<back-.02)&(rr>.13)].min()) if ((aa<back-.02)&(rr>.13)).any() else R-.027
        R1=min(R1,inner-.021); ao_=min(back-.004,Af-.030); th=.034 if ax==0 else .030; dep=.052 if ax==0 else .048; ac=ao_-dep; R0=R1-.070 if ax==0 else R1-.062; ho=float(aa[(rr>.05)&(rr<.085)].min()) if ((rr>.05)&(rr<.085)).any() else ac+.06; ht=float(np.clip(ho+.002,ac+th/2+.018,ac+th/2+.070))
        print(cid,wn,'R %.3f flange %.3f..%.3f back %.3f barrel %.3f -> disc r %.3f a %.3f caliper face %.3f hat %.3f'%(R,Ab,Af,back,inner,R1,ac,ao_,ht))
        ro=rotor(R0,R1,ac,th); bl,bo=bell(R0,ac,th,ht); new+=[('disc_bell',*bl,30),('chrome_dark',*bo,30),('matte_black',*shield(R1,ac-th/2-.016),30)]
        if hub:
            h=.0065; new+=[(m,*x,40) for m,x in cap(hub[0],hub[1])]; em=emblem(MAKER[cid],hub[0]*.66); P,f=flat(em,0.); q=np.hypot(P[:,1],P[:,2])/(hub[0]*.86); P[:,0]=-(hub[1]+.006*.55+.006*.45*np.sqrt(np.clip(1-q*q,0,1))+.0005); new.append(('chrome',P,f,40))
        if lk: new+=[(m,x[0],x[1],34)+tuple(x[2:]) for m,x in lock(*lk)]
        # merge by material, crease normals, occlusion
        occ=[(ro[0],ro[3])]+[(P,f) for _,P,f in kv]+[(x[1],x[2]) for x in new]; O=RI(trimesh.Trimesh(*cat([(np.asarray(v,float),f) for v,f in occ]),process=False)); pr=[]
        for m in dict.fromkeys(x[0] for x in new):
            Ps=[];Ns=[];Fs=[];n=0
            for x in new:
                if x[0]==m: v,nn,f=corner(x[1],x[2],x[3],x[4] if len(x)>4 else None); v,nn,f=sink(v,nn,f,x[5]) if len(x)>5 else (v,nn,f); Ps.append(v);Ns.append(nn);Fs.append(f+n);n+=len(v)
            P,N,f=map(np.concatenate,(Ps,Ns,Fs)); pr.append(g.prim(m,P,N,f,col=ao(P,N,O))); print('  +',m,len(f))
        # spokes turn into their own part, so that a fast wheel can swap them for the smeared surface
        bi=float(rr[(aa<back-.02)&(rr>.13)].min())-.004 if not C['rim'] and ((aa<back-.02)&(rr>.13)).any() else 9.; spk=[]; whl=[]; prof=[]
        for q,(m,P,f) in zip(keep,kv):
            if m.startswith('tyre'): whl.append(q); continue
            s=np.ones(len(f),bool); 
            if s.any(): spk.append(sub(g,q,f[s])); prof.append((m,P,f[s]))
            if (~s).any(): whl.append(sub(g,q,f[~s]))
        for x,m in zip(pr,dict.fromkeys(x[0] for x in new)): (spk if m in SPK else whl).append(x)
        for x in new:
            if x[0] in SPK or x[0]=='chrome#lug': prof.append((x[0].split('#')[0],x[1],x[2]))
        for x in spk+whl:
            mt=g.j['materials'][x['material']]['name']
            if '#' in mt: x['material']=g.mat(mt.split('#')[0])
        if C['rim']: blr=[spin_mesh(g,prof,R-.022)]; brl=None
        else:
            top=max(float(np.hypot(P[np.unique(f)][:,1],P[np.unique(f)][:,2]).max()) for _,P,f in prof); lip=max(float(-P[np.unique(f)][:,0].max()*-1) for _,P,f in prof); blr=[spin_mesh(g,prof,top-.0008)]; bv,bn,bf=corner(*barrel_mesh(R,Af,Ab),40); bv[:,0]+=.003; brl=[g.prim('rim',bv,bn,bf,col=ao(bv,bn,O))]
        keep=whl; pr=[]
        pr.append(g.prim('disc',ro[0].astype(np.float32),ro[1].astype(np.float32),ro[3],uv=ro[2],col=np.maximum(ao(ro[0],ro[1],O),.25)))
        # caliper: front ones behind the axle, rear ones in front of it
        t0=math.radians(84 if ax==0 else -84); pts,rm,_=caliper(R1,ac,th,ao_,MAKER[cid],pots=C['pots'][ax],L=.265 if ax==0 else .215); ca,sa=math.cos(t0),math.sin(t0); rot=lambda P: np.stack([P[:,0],P[:,1]*ca-P[:,2]*sa,P[:,1]*sa+P[:,2]*ca],1)
        bar_=rev([(R-.027,Ab),(R-.027,Af-.01)],48,close=False); O2=RI(trimesh.Trimesh(*cat([(ro[0],ro[3]),bar_]+[(rot(x[1]),x[2]) for x in pts]),process=False)); cp=[]
        for x in pts:
            m,P,f=x[:3]; v,nn,f=corner(P,f,36,x[3] if len(x)>3 else None); v=rot(v).astype(np.float32); nn=rot(nn).astype(np.float32); cp.append(g.prim(m,v,nn,f,col=ao(v,nn,O2)*.9+.05)); print('  cal',m,len(f))
        L=.265 if ax==0 else .215; top=lambda rr,dt: ao_-.0095*np.clip(np.abs(dt*rm)/(L/2),0,1.2)**4-.10*np.maximum(R1-.040-rr,0)+.0032
        P,f=place_text(MAKER[cid],R1-.026,t0,top,.0150,L*.62,1); v,nn,f=corner(P,f,40); nn[:]=[-1,0,0]; tx=[g.prim('caltext',v,nn,f)]; meta['cth'][ax]=t0
        out.append((wn,keep+pr,cp,tx,cn,'ctx_'+wn[-1],spk,blr,brl))
    use=[0,1] # both axles get their own wheel, the discs differ
    for k in use: wn,p,cp,tx,cn,tn,spk,blr,brl=out[k]; brl and g.addnode('brl_'+wn[-1],brl); g.addnode('spk_'+wn[-1],spk); g.addnode('blr_'+wn[-1],blr); g.addnode(wn,p); g.addnode(cn,cp); g.addnode(tn,tx)
    g.save(G+cid+'.glb'); json.dump(meta,open(META+cid+'.json','w'),indent=1); print('SAVED',cid,os.path.getsize(G+cid+'.glb'))
import re
for c in sys.argv[1:]: build(c)
