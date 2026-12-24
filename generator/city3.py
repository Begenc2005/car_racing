# ---------- park
def grid_fill(poly,step,yf,layer,colr,cut=None,sink=COLG):
    """regular grid clipped to polygon, both lods + collision"""
    x0,z0,x1,z1=poly.bounds; pp=prepared.prep(poly)
    for x in np.arange(math.floor(x0/step)*step,x1,step):
        for z in np.arange(math.floor(z0/step)*step,z1,step):
            c=sbox(x,z,x+step,z+step)
            if pp.contains(c): gs=[c]
            elif pp.intersects(c): g=poly.intersection(c); gs=[q for q in (g.geoms if hasattr(g,'geoms') else [g]) if q.geom_type=='Polygon' and q.area>.02]
            else: continue
            for g in gs:
                if len(g.interiors): continue
                P=np.array(g.exterior.coords)[:-1]; Y=yf(P)
                for mb in (*amb(x,z),sink): fill(P,Y,mb,layer,colr)
WATER=[]
for b in blocks:
    if b.get('outer') or not b['park']: continue
    cx_,cz_=b['cen']; poly=b['poly']; ys_=ysamp(b)
    from scipy.spatial import cKDTree
    tr_=cKDTree(b['lvl'][0]); iyv=b['lvl'][1]
    lake=affinity.rotate(affinity.scale(Point(0,0).buffer(1,24),62,34),-12); lake=affinity.translate(lake,cx_-20,cz_+18); LY=float(H(cx_-20,cz_+18))-1.0
    def yf(P):
        P=np.asarray(P); d,i=tr_.query(P,k=6); w=1/(d+.01)**2; e_=(iyv[i]*w).sum(1)/w.sum(1); h=H(P[:,0],P[:,1])+.35+.9*np.sin(P[:,0]/23)*np.sin(P[:,1]/19); t=sstep(0,14,np.array([poly.exterior.distance(Point(*q)) for q in P])); y=e_*(1-t)+h*t
        dl=np.array([lake.distance(Point(*q)) if not lake.contains(Point(*q)) else -lake.exterior.distance(Point(*q)) for q in P]); k=sstep(-7,9,dl); return y*k+(LY-1.4)*(1-k)
    # paths
    c=b['cen']; ring=affinity.scale(poly.simplify(4),.78,.72); pth=[LineString(ring.exterior.coords)]
    cs=np.array(b['poly'].minimum_rotated_rectangle.exterior.coords)[:4]
    for i in range(4): m=(cs[i]+cs[(i+1)%4])/2; pth.append(LineString([m,m+(c-m)*.32]))
    PTH=unary_union([p.buffer(2.6) for p in pth]).intersection(poly).difference(lake.buffer(3)); G=poly.difference(PTH)
    for g in(G.geoms if hasattr(G,'geoms') else [G]): grid_fill(g,7,yf,L['grass'],(1,1,1,1))
    for g in(PTH.geoms if hasattr(PTH,'geoms') else [PTH]): grid_fill(g,7,lambda P:yf(P)+.0,L['slab'],(1,1,1,1))
    WATER.append((np.array(lake.buffer(5).exterior.coords)[:-1],LY)); gp=prepared.prep(G.buffer(-2.5).difference(lake.buffer(5)))
    x0,z0,x1,z1=poly.bounds; n=0
    for _ in range(900):
        x,z=rng.uniform(x0,x1),rng.uniform(z0,z1)
        if gp.contains(Point(x,z)) and all((x-q[0])**2+(z-q[1])**2>6.5**2 for q in [(i[1],i[3]) for i in inst[-160:] if i[0].startswith('tree')]):
            add_inst(['treeA','treeB','treeC'][rng.integers(3)],x,yf([[x,z]])[0]-.05,z,rng.uniform(0,6.28),rng.uniform(.85,1.35)); n+=1
            if n>150: break
    for p in pth[:1]:
        for d in np.arange(0,p.length,24):
            q=p.interpolate(d); add_inst('lamp3',q.x+2.9,yf([[q.x+2.9,q.y]])[0],q.y,0); lamps.append((q.x+2.9,LY+5,q.y,.35))
# ---------- expressway: barriers, deck, pylons, tunnel
def exbox(e,s,u0,u1,y0,y1,layer,colr,faces='LRTB',lods=(0,1),sink=True):
    """extruded box following the expressway"""
    Pq=lambda u,dy:(lambda p:np.stack([p[:,0],p[:,1]+dy,p[:,2]],-1))(epos(e,s,np.full(len(s),u))); v=s
    q={'T':((u1,y1),(u0,y1)),'B':((u0,y0),(u1,y0)),'L':((u1,y0),(u1,y1)),'R':((u0,y1),(u0,y0))}
    for f in faces:
        (a,ya),(b_,yb)=q[f]; P=np.stack([Pq(a,ya),Pq(b_,yb)],1); w=abs(a-b_)+abs(ya-yb); UV=np.stack([np.stack([v,0*v],-1),np.stack([v,0*v+w],-1)],1)
        lf=left(e.P.tan(s)); nn={'T':(0,1),'B':(0,-1),'L':(1,0),'R':(-1,0)}[f]; n_=np.stack([lf[:,0]*nn[0],np.full(len(s),nn[1]),lf[:,1]*nn[0]],-1)
        fl=np.dot(np.cross(P[0,1]-P[0,0],P[1,0]-P[0,0]),n_[0])<0
        class Sk:
            def __init__(k,x,z): k.a=amb(x,z)
            def quads(k,*r):
                for i in lods: k.a[i].quads(*r)
                if sink: COLB.quads(*r)
        strip(lambda x,z:Sk(x,z),P,UV,[layer,0],colr,flip=fl,N_=np.stack([n_,n_],1))
TUN=[]
for e in N.edges:
    if e.t!='EX': continue
    s0=e.trA+1; s1=e.L-e.trB-1; s=np.arange(s0,s1,5.0); s[-1]=s1; hw=T['EX']['hw']; wc=(.72,.71,.69,1)
    # median + side barriers (new-jersey like stack)
    exbox(e,s,-.28,.28,0,.85,L['concrete'],wc,'LRT'); exbox(e,s,-.16,.16,.85,1.05,L['concrete'],wc,'LRT',(0,),False)
    for sg in(1,-1):
        a,b_=sorted((sg*hw,sg*(hw+.45))); exbox(e,s,a,b_,-.6,.9,L['concrete'],wc,'LRT'); a,b_=sorted((sg*(hw+.12),sg*(hw+.24)))
        _w=np.stack([epos(e,s,np.full(len(s),sg*(hw+.05)))+[0,.7,0],epos(e,s,np.full(len(s),sg*(hw+.05)))+[0,7.,0]],1); strip(lambda x,z:COLB,_w,_w[...,[0,2]],[0,0],(1,1,1,1))
        if e.kind=='bridge': exbox(e,s,a,b_,1.25,1.37,L['metal'],(.55,.57,.6,1),'LRTB',(0,),False)
    if e.kind=='bridge':
        sb=s[(s>58)&(s<e.L-58)]; exbox(e,sb,-hw-.9,hw+.9,-1.5,-.32,L['concrete'],(.62,.62,.62,1),'LRB'); exbox(e,sb,-6.5,6.5,-3.6,-1.5,L['concrete'],(.6,.6,.6,1),'LRB',(0,1),False)
        py=[.335*e.L,.665*e.L]; 
        def orient(q): p=epos(e,np.array(q),np.array(0.)); v=e.P.tan(np.array(q)); return p,v
        cx=None
        for q in np.arange(90,e.L-85,58):
            if min(abs(q-k) for k in py)<40: continue
            p,v=orient(q); S=np.array([-v[1],0,v[0]]); 
            for o in(-5.2,5.2):
                c=p+S*o; fr=Fr([c[0]-S[0]*1.3,-9,c[2]-S[2]*1.3],S); cx=chunks[key(c[0],c[2])]
                for lod in(0,1): box(cx.arch[lod],fr,0,2.6,0,p[1]-3.4+9,-1.0,1.0,L['concrete'],(.6,.6,.6,1),'FKLR')
            fr=Fr([p[0]-S[0]*9,p[1]-5.2,p[2]-S[2]*9],S); [box(cx.arch[k],fr,0,18,0,1.7,-1.2,1.2,L['concrete'],(.6,.6,.6,1),'FKLRTB') for k in(0,1)]
        for q in py:   # A-shaped pylons with cable fans
            p,v=orient(q); S=np.array([-v[1],0,v[0]]); V=np.array([v[0],0,v[1]]); cx=chunks[key(p[0],p[2])]; topy=p[1]+74
            for sg in(1,-1):
                b0=p+S*sg*(hw+3.2); b0[1]=-9; b1=p+S*sg*(hw+3.0); b1[1]=p[1]+2; b2=p+S*sg*4.0; b2[1]=topy
                for A_,B_,w_ in((b0,b1,2.4),(b1,b2,1.9)):
                    n=8; prev=None
                    for lod in(0,1):
                        for i in range(n):
                            a=A_+(B_-A_)*i/n; b_=A_+(B_-A_)*(i+1)/n; ring=lambda c,w:[c+S*w*.5*x+V*w*.8*y for x,y in((-1,-1),(1,-1),(1,1),(-1,1))]
                            r0,r1=ring(a,w_),ring(b_,w_)
                            for k in range(4):
                                Q=np.array([[r0[k],r0[(k+1)%4],r1[(k+1)%4],r1[k]]]); nn=np.cross(Q[0,1]-Q[0,0],Q[0,3]-Q[0,0]); nn/=np.linalg.norm(nn); mid=Q[0].mean(0)-(a+b_)/2
                                if np.dot(nn,mid)<0: Q=Q[:,::-1]; nn=-nn
                                cx.arch[lod].quads(Q,nn,np.array([[[0,a[1]],[w_,a[1]],[w_,b_[1]],[0,b_[1]]]]),[L['concrete'],0],(.78,.78,.77,1)); 
                                if lod==0: cx.shadow.quads(Q,nn,np.zeros((1,4,2)),[0,0],W)
            for yb in(p[1]+30,p[1]+58,topy-1): 
                f_=(yb-p[1]-2)/(72); wd=(hw+3)*(1-f_)+4*f_; fr=Fr([p[0]-S[0]*wd,yb-1.1,p[2]-S[2]*wd],S); [box(cx.arch[k],fr,0,2*wd,0,2.2,-1.1,1.1,L['concrete'],(.78,.78,.77,1),'FKTB') for k in(0,1)]
            for sg in(1,-1):
                for i in range(1,15):
                    for dr in(1,-1):
                        sq=q+dr*(12+i*12.5); 
                        if sq<70 or sq>e.L-70: continue
                        a=epos(e,np.array(sq),np.array(-sg*(hw+.6))); a=a if np.dot(a-p,S)*sg>0 else epos(e,np.array(sq),np.array(sg*(hw+.6))); a[1]+=.8; f_=.55+.43*i/15; b_=(p+S*sg*(hw+3))*(1-f_)+(p+S*sg*4)*f_; b_[1]=p[1]+2+72*f_
                        add_inst('cable',*a,0,0); inst[-1]=('cable',*[float(x) for x in a],*[float(x) for x in b_])
        k=0
        for q in np.arange(75,e.L-70,38): p=epos(e,np.array(q),np.array(0.)); v_=e.P.tan(np.array(q)); add_inst('lamp2',p[0],p[1]+.9,p[2],math.atan2(-v_[0],-v_[1]),1.15); lamps+= [(p[0]+left(v_)[0]*g*3,p[1]+10,p[2]+left(v_)[1]*g*3,1.) for g in(1,-1)]
    else:
        t0,t1=.36*e.L,.64*e.L; TUN.append((e,t0,t1)); st=np.arange(t0,t1+.1,5.0); st[-1]=t1; wd=hw+2.2; hh=7.6
        # interior shell, faces inward
        prof=[(wd,-.4),(wd,4.6),(wd-2.4,hh),(-wd+2.4,hh),(-wd,4.6),(-wd,-.4)]; lf=left(e.P.tan(st)); base=epos(e,st,0*st)
        for i in range(5):
            (ua,ya),(ub,yb)=prof[i],prof[i+1]; mk=lambda u,y:np.stack([epos(e,st,np.full(len(st),float(u)))[:,0],base[:,1]+y,epos(e,st,np.full(len(st),float(u)))[:,2]],-1)
            P=np.stack([mk(ua,ya),mk(ub,yb)],1); l_=math.hypot(ua-ub,ya-yb); UV=np.stack([np.stack([st,0*st],-1),np.stack([st,0*st+l_],-1)],1); d=np.array([ub-ua,yb-ya])/l_; nn=np.stack([lf[:,0]*-d[1],np.full(len(st),d[0]),lf[:,1]*-d[1]],-1); inw=np.array([0-(ua+ub)/2,3-(ya+yb)/2]); 
            if -d[1]*inw[0]+d[0]*inw[1]<0: nn=-nn
            fl=np.dot(np.cross(P[0,1]-P[0,0],P[1,0]-P[0,0]),nn[0])<0; ly,cl=(L['clad_ribbed'],(.8,.8,.78,1)) if i in(0,4) else (L['concrete'],(.4,.4,.4,1))
            class S2:
                def __init__(k,x,z): k.a=amb(x,z)
                def quads(k,*r): k.a[0].quads(*r); k.a[1].quads(*r); COLB.quads(*r)
            strip(S2,P,UV,[ly,0],cl,flip=fl,N_=np.stack([nn,nn],1))
        for sg in(1,-1): exbox(e,st,*sorted((sg*(hw+.45),sg*wd)),-.4,.35,L['concrete'],(.55,.55,.55,1),'LRT',(0,1),True)
        for q in np.arange(t0+4,t1-4,9.0):
            for u in(-6.,6.):
                P=epos(e,np.array([q,q,q+3.4,q+3.4]),np.array([u-.22,u+.22,u+.22,u-.22])); P[:,1]=np.interp([q,q,q+3.4,q+3.4],st,base[:,1])+hh-.06; Q=P[None]; 
                if np.cross(Q[0,1]-Q[0,0],Q[0,3]-Q[0,0])[1]>0: Q=Q[:,::-1]
                for lod in(0,1): amb(P[0,0],P[0,2])[lod].quads(Q,[0,-1,0],np.zeros((1,4,2)),[28,0],(1.,.86,.62,1))
        for q in np.arange(t0+8,t1-4,27.0): p=epos(e,np.array(q),np.array(0.)); lamps.append((p[0],p[1]+7,p[2],.9))
        # portals
        for q,dr in((t0,-1),(t1,1)):
            p=epos(e,np.array(q),np.array(0.)); v=e.P.tan(np.array(q)); O=np.array([v[0],0,v[1]])*dr; S=np.cross([0,1,0],O); cx=chunks[key(p[0],p[2])]; fr=Fr([p[0],p[1],p[2]]-S*40,S)
            for lod in(0,1):
                a=cx.arch[lod]; c=40; q_=(.68,.67,.65,1)
                box(a,fr,-9,c-wd,-3,24,-1,.8,L['concrete'],q_,'FTLR'); box(a,fr,c+wd,89,-3,24,-1,.8,L['concrete'],q_,'FTLR'); box(a,fr,c-wd,c+wd,hh,24,-1,.8,L['concrete'],q_,'FTB')
                box(a,fr,c-wd-1.2,c-wd,-1,hh+1.2,.8,1.6,L['granite'],(.5,.5,.5,1),'FTLR'); box(a,fr,c+wd,c+wd+1.2,-1,hh+1.2,.8,1.6,L['granite'],(.5,.5,.5,1),'FTLR'); box(a,fr,c-wd-1.2,c+wd+1.2,hh,hh+1.2,.8,1.6,L['granite'],(.5,.5,.5,1),'FTB'); box(a,fr,-9.5,89.5,24,24.8,-1.5,1.5,L['concrete'],(.6,.6,.6,1),'FTB')
            box(COLB,fr,-9,c-wd,-3,24,-1,.8,0,W,'FLR'); box(COLB,fr,c+wd,89,-3,24,-1,.8,0,W,'FLR')
        for q in np.r_[np.arange(75,t0-20,38),np.arange(t1+20,e.L-70,38)]: p=epos(e,np.array(q),np.array(0.)); v_=e.P.tan(np.array(q)); add_inst('lamp2',p[0],p[1]+.9,p[2],math.atan2(-v_[0],-v_[1]),1.1); lamps+= [(p[0]+left(v_)[0]*g*3,p[1]+10,p[2]+left(v_)[1]*g*3,1.) for g in(1,-1)]
print('ex done',time.process_time())
# ---------- terrain
from scipy.spatial import cKDTree
def noise2(x,z,seed=0):
    r=np.random.default_rng(seed); v=0
    for o in range(5):
        for _ in range(3):
            a=r.uniform(0,6.28); f=(2**o)/520.; ph=r.uniform(0,6.28); v=v+np.sin((x*math.cos(a)+z*math.sin(a))*f*6.28+ph)*.55**o/3
    return v
coastC=np.vstack([b['curb'] for b in blocks if b.get('outer') and b['coast']]); coastC=coastC[np.argsort(coastC[:,0])]
def shore(x): z=np.interp(x,coastC[:,0],coastC[:,1])+17.5; return z-np.maximum(np.abs(x)-660,0)*.55
def Mh(x,z):
    r=sstep(-560,-1080,z); n=.62+.55*noise2(x,z,3); m=165*r*np.clip(n,.25,1.3)*(1-.45*np.exp(-((x-60)/900)**2)*0); side=sstep(760,1500,np.abs(x))*sstep(500,-300,z)*70*np.clip(.7+.6*noise2(x,z,8),.1,1.4)
    land=H(np.clip(x,-700,700),np.clip(z,-560,360))-.05+m+side
    d=shore(x)-z; return np.where(d>0,land*sstep(-2,26,d)*1+(1-sstep(-2,26,d))*1.6,1.6-np.clip(-d/2.2,0,1)*7)
cityP=unary_union([Polygon(b['curb']).buffer(0) for b in blocks if not b.get('outer')]+[Polygon(np.vstack([border(e,True,1,e.S),border(e,True,-1,e.S)[::-1]])).buffer(.5) for e in N.edges if e.t!='EX']).buffer(12).buffer(-12+3.0); cityP=max(cityP.geoms,key=lambda g:g.area) if hasattr(cityP,'geoms') else cityP; cityP=Polygon(cityP.exterior)
EXS=[]
for e in N.edges:
    if e.t=='EX' and e.kind=='hill': q=np.arange(0,e.L,4.); p=epos(e,q,0*q); EXS.append((e,q,p))
eh,qh,ph_=EXS[0]; kd=cKDTree(ph_[:,[0,2]]); _,tu0,tu1=TUN[0]
def terr(P):
    x,z=P[:,0],P[:,1]; y=Mh(x,z); d,i=kd.query(P); intun=(qh[i]>tu0)&(qh[i]<tu1); w=(1-sstep(17,58,d))*(~intun); y=np.where(d<58,y*(1-w)+(ph_[i,1]-.75)*w,y)
    qb=np.minimum(qh[i]-tu0,tu1-qh[i]); t_=1-sstep(37,50,d); cap_=(ph_[i,1]-.75)*(1-t_)+(ph_[i,1]+23.4)*t_+1.15*np.maximum(qb,0); w2=1-sstep(17,58,d); m0=Mh(x,z); yi=m0*(1-w2)+np.minimum(m0,cap_)*w2; yi=np.where(d<24,np.maximum(yi,ph_[i,1]+10.5),yi)
    y=np.where(intun,yi,y); return y,d,i,intun
g=np.concatenate([np.arange(-2600,-1000,60),np.arange(-1000,1000,11.),np.arange(1000,2601,60)]); gz=np.concatenate([np.arange(-2600,-1300,60),np.arange(-1300,560,11.),np.arange(560,1400,60)])
GX,GZ=np.meshgrid(g,gz,indexing='xy'); P2=np.column_stack([GX.ravel(),GZ.ravel()]); Y,dd,ii,intun=terr(P2); prep=prepared.prep(cityP.buffer(-1.0)); prep0=prepared.prep(cityP); inside=np.array([prep.contains(Point(*p)) if abs(p[0])<760 and -640<p[1]<520 else False for p in P2])
near=np.array([prep0.exterior.distance(Point(*p)) if False else 0 for p in P2[:0]])
Y=np.where(inside,H(P2[:,0],P2[:,1])-1.6,Y)
# near city edge follow H exactly
ce=cityP.exterior; m_=(np.abs(P2[:,0])<800)&(P2[:,1]>-700)&(P2[:,1]<560)&~inside; dist=np.full(len(P2),999.); dist[m_]=[ce.distance(Point(*p)) for p in P2[m_]]
ch=cityP.exterior.coords; k_=1-sstep(8,60,dist); hs=H(P2[:,0],P2[:,1])-.25; land=(shore(P2[:,0])-P2[:,1])>0; Y=np.where((dist<60)&(land|(dist<14))&~((dd<40)&(P2[:,1]<-480)),Y*(1-k_)+hs*k_,Y)
nx,nz=len(g),len(gz); Yg=Y.reshape(nz,nx).copy()
# keep every terrain vertex below all road surface samples of its neighbouring cells
_cap=np.full((nz,nx),1e9)
for e in N.edges:
    _q=np.arange(0,e.L,2.0); _hw=T[e.t]['hw']+1.2
    for _o in np.arange(-_hw,_hw+.1,2.0):
        _p=epos(e,_q,np.full(len(_q),_o)); 
        if e.t=='EX' and e.kind=='hill': _k=(_q<tu0-4)|(_q>tu1+4); _p=_p[_k]
        if not len(_p): continue
        _i=np.searchsorted(gz,_p[:,2])-1; _j=np.searchsorted(g,_p[:,0])-1; _m=(_i>=0)&(_i<nz-1)&(_j>=0)&(_j<nx-1)
        for _a in(0,1):
            for _b in(0,1): np.minimum.at(_cap,(_i[_m]+_a,_j[_m]+_b),_p[_m,1]-.32)
_cap[intun.reshape(nz,nx)]=1e9; print('terrain lowered',(Yg>_cap).sum()); Yg=np.minimum(Yg,_cap); GX,GZ=np.meshgrid(g,gz,indexing='xy')
XG=np.stack([GX,Yg,GZ],-1); gzv,gxv=np.gradient(Yg,gz,g); NG=np.stack([-gxv,np.ones_like(gxv),-gzv],-1); NG/=np.linalg.norm(NG,axis=-1,keepdims=True)
ins=inside.reshape(nz,nx); tun=intun.reshape(nz,nx); DD=dd.reshape(nz,nx); QQ=qh[ii].reshape(nz,nx)
terrM=defaultdict(MB)
i,j=np.meshgrid(np.arange(nz-1),np.arange(nx-1),indexing='ij'); i=i.ravel(); j=j.ravel()
allin=ins[i,j]&ins[i+1,j]&ins[i,j+1]&ins[i+1,j+1]; deep=np.maximum.reduce([Yg[i,j],Yg[i+1,j],Yg[i,j+1],Yg[i+1,j+1]])<-4.8
tm=np.stack([tun[i,j],tun[i+1,j],tun[i,j+1],tun[i+1,j+1]]); nearp=(np.minimum(np.abs(QQ[i,j]-tu0),np.abs(QQ[i,j]-tu1))<30)&(DD[i,j]<30); cut=tm.any(0)&~tm.all(0)&nearp
cut=tm.any(0)&~tm.all(0)&(np.minimum.reduce([DD[i,j],DD[i+1,j],DD[i,j+1],DD[i+1,j+1]])<43); ci_,cj_=i[cut],j[cut]
ok=~allin&~deep&~cut; i=i[ok]; j=j[ok]
Q=np.stack([XG[i,j],XG[i+1,j],XG[i+1,j+1],XG[i,j+1]],1); QN=np.stack([NG[i,j],NG[i+1,j],NG[i+1,j+1],NG[i,j+1]],1)
# close the portal planes: split every straddling cell into a lower (outside) and an upper (above the tunnel) part
_EQ=[];_EN=[]
for a_,b_ in zip(ci_,cj_):
    vs=[(a_,b_),(a_+1,b_),(a_+1,b_+1),(a_,b_+1)]; V_=np.array([XG[v] for v in vs]); Nn=np.array([NG[v] for v in vs]); T_=np.array([tun[v] for v in vs]); q0=np.mean([QQ[v] for v in vs]); tq=tu0 if abs(q0-tu0)<abs(q0-tu1) else tu1
    P0=epos(eh,np.array(tq),np.array(0.)); tv=eh.P.tan(np.array(tq)); sv=np.array([-tv[1],tv[0]]); lat=(V_[:,[0,2]]-P0[[0,2]])@sv; PX=P0[[0,2]][None]+lat[:,None]*sv[None]
    lo=V_.copy(); yl=V_[~T_,1].mean(); lo[T_,0]=PX[T_,0]; lo[T_,2]=PX[T_,1]; lo[T_,1]=np.minimum(yl,P0[1]-.4) if abs(lat).min()<18 else yl
    up_=V_.copy(); yu=V_[T_,1].mean()-3; up_[~T_,0]=PX[~T_,0]; up_[~T_,2]=PX[~T_,1]; up_[~T_,1]=np.where(np.abs(lat[~T_])<41,P0[1]+23.6,yu); _EQ+=[lo,up_]; _EN+=[Nn,Nn]
if _EQ: Q=np.concatenate([Q,np.array(_EQ)]); QN=np.concatenate([QN,np.array(_EN)]); i=np.concatenate([i,np.repeat(ci_,2)]); j=np.concatenate([j,np.repeat(cj_,2)]); print('portal cells split',len(ci_))
slope=QN[...,1]; yy=Q[...,1]; ks=np.stack([(Q[:,0,0]//500).astype(int),(Q[:,0,2]//500).astype(int)],1)
for kk in np.unique(ks,axis=0):
    m=(ks==kk).all(1); C_=np.stack([np.clip((1-slope[m])*3.2,0,1),np.clip((6-yy[m])/5,0,1),np.zeros_like(slope[m]),np.ones_like(slope[m])],-1)
    terrM[tuple(kk)].quads(Q[m],QN[m],Q[m][...,[0,2]],[0,0],C_)
nr=(np.abs(Q[:,0,0])<1000)&(DD[i,j]<70)|((np.abs(Q[:,0,0])<900)&(Q[:,0,2]>-700)); COLG.quads(Q[nr],[0,1,0],np.zeros((nr.sum(),4,2)),[0,0],W)
# hillside trees
rt=np.random.default_rng(9); n=0
for _ in range(9000):
    x,z=rt.uniform(-1000,1000),rt.uniform(-1250,480); 
    if cityP.distance(Point(x,z))<14 or (z>330): continue
    P_=np.array([[x,z]]); y,d,i_,it=terr(P_); 
    if d[0]<24 or y[0]<3 or (shore(x)-z)<20: continue
    if rt.random()<.35+.3*noise2(x,z,5): add_inst('pine' if rt.random()<.7 and z<-560 else ['treeA','treeB','treeC'][rt.integers(3)],x,y[0]-.2,z,rt.uniform(0,6.28),rt.uniform(.8,1.5)); n+=1
    if n>2600: break
# seawall
s_=np.linspace(-1000,1000,200); zz=shore(s_); P=np.stack([np.stack([s_,np.full_like(s_,3.2),zz+.6],-1),np.stack([s_,np.full_like(s_,-3.),zz+2.4],-1)],1); 
strip(gmb,P,np.stack([np.stack([s_,0*s_],-1),np.stack([s_,0*s_+6.5],-1)],1),[L['concrete'],0],(.6,.6,.58,1),N_=np.stack([np.stack([0*s_,0*s_+.25,0*s_+.97],-1)]*2,1),flip=True)
# sea railing + invisible guard on the promenade edge
_x=np.arange(-690,690.1,5.0); _z=shore(_x)-.7; _y=terr(np.column_stack([_x,_z]))[0]; _y=np.maximum(_y,3.1)
from mesh import box as _bx
from bld import rail as _rl
import json as _js
_tc=np.vstack([np.array(v['c']).reshape(-1,3)[:,[0,2]] for v in _js.load(open('/home/claude/game/data/tracks.json')).values()]); from scipy.spatial import cKDTree as _KD
_dd=np.minimum(terr(np.column_stack([_x,_z]))[1],_KD(_tc).query(np.column_stack([_x,_z]))[0]+8); print('rail gaps at',_x[_dd<26])
for _i in range(len(_x)-1):
    if min(_dd[_i],_dd[_i+1])<26: continue
    _a=np.array([_x[_i],_y[_i],_z[_i]]); _b=np.array([_x[_i+1],_y[_i+1],_z[_i+1]]); _d=_b-_a; _l=np.hypot(_d[0],_d[2]); cx=chunks[key((_a[0]+_b[0])/2,(_a[2]+_b[2])/2-12)]; fr=Fr([_a[0],min(_a[1],_b[1])-.05,_a[2]],[_d[0],0,_d[2]])
    for _lod in(0,1):
        m_=cx.arch[_lod]; _bx(m_,fr,0,.10,0,1.12,-.05,.05,L['metal'],(.10,.105,.115,1),'FKTLR'); _bx(m_,fr,0,_l,1.08,1.16,-.05,.05,L['metal'],(.30,.31,.33,1),'FKTB' if _lod==0 else 'FKT')
        if _lod==0: _bx(m_,fr,_l/2-.03,_l/2+.03,0,1.08,-.03,.03,L['metal'],(.10,.105,.115,1),'FKLR')
    for _t in(.22,.44,.66,.88): _bx(cx.arch[0],fr,0,_l,_t,_t+.022,-.011,.011,L['metal'],(.42,.43,.45,1),'FKT')
for _g in np.split(np.arange(len(_x)),np.where(np.diff((_dd>=26).astype(int))!=0)[0]+1):
    if _dd[_g[0]]<26 or len(_g)<2: continue
    _w=np.stack([np.column_stack([_x,_y-.5,_z])[_g],np.column_stack([_x,_y+7,_z])[_g]],1); strip(lambda x,z:COLB,_w,_w[...,[0,2]],[0,0],(1,1,1,1))
# promenade between kerb strip and seawall handled by terrain (paver tint)
# grass field: height of visible gentle terrain, -1000 elsewhere (1.25 m texels)
_GS=1.25; _G0=-1050.; _GN=1680; _gh=np.full((_GN,_GN),-1000.,np.float32)
import shapely as _sh
_tq=Q[(np.abs(Q[:,0,0])<1010)&(np.abs(Q[:,0,2]-0)<1010)]; _tn=QN[(np.abs(Q[:,0,0])<1010)&(np.abs(Q[:,0,2]-0)<1010)]
for _q,_n in zip(_tq,_tn):
    if _n[:,1].mean()<.80 or _q[:,1].min()<3.4: continue
    for tri in((0,1,2),(0,2,3)):
        a_,b_,c_=_q[tri[0]],_q[tri[1]],_q[tri[2]]; x0,x1=min(a_[0],b_[0],c_[0]),max(a_[0],b_[0],c_[0]); z0,z1=min(a_[2],b_[2],c_[2]),max(a_[2],b_[2],c_[2])
        ix=np.arange(int(np.ceil((x0-_G0)/_GS)),int(np.floor((x1-_G0)/_GS))+1); iz=np.arange(int(np.ceil((z0-_G0)/_GS)),int(np.floor((z1-_G0)/_GS))+1); ix=ix[(ix>=0)&(ix<_GN)]; iz=iz[(iz>=0)&(iz<_GN)]
        if not len(ix) or not len(iz): continue
        X_,Z_=np.meshgrid(_G0+ix*_GS,_G0+iz*_GS); d_=(b_[2]-c_[2])*(a_[0]-c_[0])+(c_[0]-b_[0])*(a_[2]-c_[2])
        if abs(d_)<1e-9: continue
        u_=((b_[2]-c_[2])*(X_-c_[0])+(c_[0]-b_[0])*(Z_-c_[2]))/d_; v_=((c_[2]-a_[2])*(X_-c_[0])+(a_[0]-c_[0])*(Z_-c_[2]))/d_; m_=(u_>=-1e-6)&(v_>=-1e-6)&(u_+v_<=1+1e-6); y_=u_*a_[1]+v_*b_[1]+(1-u_-v_)*c_[1]; sub=_gh[np.ix_(iz,ix)]; sub[m_]=y_[m_]; _gh[np.ix_(iz,ix)]=sub
_XX,_ZZ=np.meshgrid(_G0+np.arange(_GN)*_GS,_G0+np.arange(_GN)*_GS); _prep=cityP.buffer(1.0); _sh.prepare(_prep); _in=_sh.contains_xy(_prep,_XX.ravel(),_ZZ.ravel()).reshape(_XX.shape); _gh[_in]=-1000
for e in N.edges:
    _q=np.arange(0,e.L,1.0); _hw=T[e.t]['hw']+1.0
    for _o in np.arange(-_hw,_hw+.1,1.0):
        _p=epos(e,_q,np.full(len(_q),_o))
        _i=np.round((_p[:,2]-_G0)/_GS).astype(int); _j=np.round((_p[:,0]-_G0)/_GS).astype(int); _m=(_i>=0)&(_i<_GN)&(_j>=0)&(_j<_GN); _i,_j,_yy=_i[_m],_j[_m],_p[_m,1]; _k=np.abs(_gh[_i,_j]-_yy)<5; _gh[_i[_k],_j[_k]]=-1000
_gh[shore(_XX)-_ZZ<24]=-1000
_gh.astype('<f4').tofile('/home/claude/game/build_src/grass.bin'); print('grass texels',(_gh>-900).sum())
print('terrain',time.process_time(),'inst',len(inst),'cars',len(park_cars))
exec(open('/home/claude/city/city4.py').read())
