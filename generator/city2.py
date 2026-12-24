# ---------- block contents
def fillg(P,Y,layer,colr,x,z,grid=None,colsink=None):
    """fill polygon with height sampled, optional fine grid"""
    poly=Polygon(P); 
    for mb in amb(x,z): fill(P,Y,mb,layer,colr)
    (colsink or COLW) and fill(P,Y,colsink or COLW,layer,colr)
exec(open('/home/claude/city/bis.py').read())
bldn=0; BH=[]
def lot_edges(P,ring,others):
    st=set(); 
    for i in range(len(P)):
        m=(P[i]+P[(i+1)%len(P)])/2
        if ring.distance(Point(m))<1.4: st.add(i)
    return st
ysamp=lambda b:(lambda p:float(b['lvl'][1][np.argmin(((b['lvl'][0]-p)**2).sum(1))]))
for b in blocks:
    if b.get('outer'): continue
    P=simp(b['poly'],.12); ring=b['poly'].exterior; ys_=ysamp(b); cx=chunks[key(*b['cen'])]; z=b['zone']; Y=np.array([ys_(p) for p in P])-.0
    if b['park']:
        b['P']=P; continue
    lay=L['asphalt'] if z in('mid','old') and rng.random()<.5 else L['slab']
    fillg(P,Y,lay,(.8,.8,.8,1),*b['cen'])
    lots=[]; tgt,mw={'core':(2300,30),'marina':(1500,24),'old':(430,14),'mid':(620,17)}[z]; split(Polygon(P),tgt,mw,lots)
    L2=[]
    for q in lots:
        p=ccw(simp(q,.9)); 
        if len(p)<3 or Polygon(p).area<130: continue
        st=lot_edges(p,ring,None)
        if not st: continue
        L2.append([p,st])
    # heights
    for q in L2:
        c=np.array(Polygon(q[0]).centroid.coords[0]); A_=Polygon(q[0]).area
        if z=='core':
            d=math.hypot((c[0]-10)/300,(c[1]+10)/230); h=rng.uniform(55,95)+max(0,1-d)*rng.uniform(40,150); q+=['tower',h]
        elif z=='marina':
            q+=['tower',rng.uniform(34,80)] if rng.random()<.45 else ['modern',int(rng.integers(6,14))]
        elif z=='old': q+=['classic',int(rng.integers(3,6))]
        else: q+=['classic',int(rng.integers(4,8))] if rng.random()<.82 else ['modern',int(rng.integers(5,10))]
    polys=[Polygon(q[0]).buffer(-.05) for q in L2]
    for k,q in enumerate(L2):
        p,st,kind,h=q; lv=[]; 
        for i in st: lv+= [ys_(p[i]),ys_(p[(i+1)%len(p)])]
        lvl=max(lv)+.02; yb=min(ys_(v) for v in p)-.8
        if kind=='tower':
            tower(cx,p,st,rng,lvl,yb,h); footprints.append((p,yb,lvl+h)); 
        elif kind=='modern' and z=='marina':
            pp=np.array(Polygon(p).buffer(-2.5,join_style=2).exterior.coords)[:-1] if Polygon(p).buffer(-2.5,join_style=2).geom_type=='Polygon' and Polygon(p).buffer(-2.5,join_style=2).area>150 else p
            pp=ccw(simp(Polygon(pp),.5)); top=midrise(cx,pp,set(range(len(pp))),{},rng,lvl,yb,h,style_modern(rng)); footprints.append((pp,yb,top))
        else:
            party={}
            for i in range(len(p)):
                if i in st: continue
                m=(p[i]+p[(i+1)%len(p)])/2; e_=p[(i+1)%len(p)]-p[i]; n_=np.array([e_[1],-e_[0]])/max(np.hypot(*e_),1e-6)
                for sg in(1,-1):
                    t=Point(*(m+n_*sg*.6))
                    if polys[k].contains(t): continue
                    for k2,q2 in enumerate(L2):
                        if k2!=k and polys[k2].contains(t): party[i]=(lvl+17. if q2[2]=='classic' else lvl+4.0+q2[3]*3.2) if q2[2]!='tower' else lvl+10
            if kind=='classic':
                top=terrace(cx,p,st,party,rng,lvl,yb,ys_)
                if top is not None: footprints.append((p,yb,top)); bldn+=1; continue
            stl=style_classic(rng) if kind=='classic' else style_modern(rng)
            if kind=='classic': stl['fh']=3.4
            top=midrise(cx,p,st,party,rng,lvl,yb,h,stl); footprints.append((p,yb,top))
        bldn+=1
print('buildings',bldn,time.process_time())
FPU=unary_union([Polygon(p).buffer(.01) for p,_,_ in footprints]); FPP=prepared.prep(FPU.buffer(.6))
# ---------- medians, street furniture
NOSE=3.0
def onroad(e,s): return e.trA+NOSE<s<e.L-e.trB-NOSE
def pyaw(e,s,side):  # yaw so that local -Z faces away from curb to road
    v=e.P.tan(np.array(s)); l=left(v)*side; return math.atan2(l[0],l[1])   # -Z towards road (−l)
TREES={'core':['treeA','treeB'],'old':['treeB','treeA'],'marina':['palm','treeA'],'mid':['treeA','treeB']}
CARS=['sedan10','hatch','suv','compact95','sedan80','sedan83','pickup','sedan10','hatch','suv']
park_cars=[]
for e in N.edges:
    if e.t=='EX': continue
    t=T[e.t]; a=e.trA; b=e.L-e.trB; z=zone(e.P.at(np.array(e.L/2))); hw=t['hw']; tl=TREES[z]
    if e.t=='CO': tl=['palm']
    if t['med']:
        s=np.arange(a+NOSE+1.5,b-NOSE-1.5,4.0); s=np.r_[s,b-NOSE-1.5]; w=1.45
        cap=np.linspace(-90,90,7)*math.pi/180
        ring=[(q,w) for q in s]+[(b-NOSE-1.5+w*math.cos(x)*1.0,w*math.sin(x)) for x in cap[::-1][1:-1]]+[(q,-w) for q in s[::-1]]+[(a+NOSE+1.5-w*math.cos(x),w*math.sin(x)) for x in cap[1:-1]]
        ring=np.array(ring); p=epos(e,ring[:,0],ring[:,1]); C=p[:,[0,2]]; 
        nn=np.roll(C,-1,0)-np.roll(C,1,0); nn/=np.hypot(*nn.T)[:,None]; o=left(nn); cen_=np.mean(C,0)
        # outward?
        m_=len(s)//2; ctr=e.P.at(s[m_]); 
        if np.dot(o[m_],C[m_]-ctr)<0: o=-o
        cc=np.vstack([C,C[:1]]); oo=np.vstack([o,o[:1]]); yy=np.r_[p[:,1],p[0,1]]; v=np.r_[0,np.cumsum(np.hypot(*np.diff(cc,axis=0).T))]
        def ln(off,dy): q=cc-oo*off; return np.stack([q[:,0],yy+dy,q[:,1]],-1)
        G=np.stack([ln(0,-.02),ln(.02,.15),ln(.05,.18),ln(.25,.18)],1); UV=np.stack([np.stack([v,np.full_like(v,k)],-1) for k in(0,.17,.2,.4)],1)
        NN=np.stack([np.stack([oo[:,0]*h_,np.full(len(oo),g_),oo[:,1]*h_],-1) for h_,g_ in((1,0),(.8,.6),(.3,.95),(0,1))],1); fl=np.cross(G[1,0]-G[0,0],G[0,1]-G[0,0]) @ NN[0,0]
        strip(vmb,G,UV,[L['granite'],0],(.62,.61,.6,1),flip=(fl<0),N_=NN); Gc=np.stack([ln(-.30,-.03),ln(.02,.10),ln(.30,.18)],1); strip(lambda x,z:COLW,Gc,Gc[...,[0,2]],[0,0],(1,1,1,1))
        # planted top
        S2=np.r_[a+NOSE+.7,s,b-NOSE-.7]; U2=np.array([-1.2,0,1.2]); Sg,Ug=np.meshgrid(S2,U2[::-1],indexing='ij'); w2=np.ones_like(Sg); w2[[0,-1]]=.25
        P=epos(e,Sg,Ug*w2); P[...,1]+=.175+.05*(1-np.abs(Ug)/1.2); strip(gmb,P,P[...,[0,2]],[L['grass'],0],(1,1,1,1),flip=True)
        k=0
        for q in np.arange(a+NOSE+6,b-NOSE-5,9.0):
            p=epos(e,np.array(q),np.array(0.))
            if k%4==2:
                v_=e.P.tan(np.array(q)); add_inst('lamp2',p[0],p[1]+.15,p[2],math.atan2(-v_[0],-v_[1])); l_=left(v_)
                for sg in(1,-1): lamps.append((p[0]+l_[0]*sg*2.6,p[1]+9.2,p[2]+l_[1]*sg*2.6,1.0))
            else: add_inst(tl[0],p[0],p[1]+.15,p[2],rng.uniform(0,6.28),rng.uniform(.8,1.05))
            k+=1
    sw=t['sw']
    for side in(1,-1):
        outer_coast=(e.t=='CO' and epos(e,np.array(e.L/2),np.array(side*hw))[2]>e.P.at(np.array(e.L/2))[1])
        k=0; off=1.0
        for q in np.arange(a+6+(3 if side>0 else 0),b-6,6.0):
            u=side*(hw+off); p=epos(e,np.array(q),np.array(u)); y=p[1]+CF*off+CB+.02; yaw=pyaw(e,q,side); r=k%6
            if not t['med'] and r==(1 if side>0 else 4) :
                add_inst('lamp1',p[0],y,p[2],yaw); d=epos(e,np.array(q),np.array(side*(hw-1.4))); lamps.append((d[0],y+7.6,d[2],.8))
            elif t['med'] and r==5 and k%12==5: add_inst('lamp1',p[0],y,p[2],yaw); d=epos(e,np.array(q),np.array(side*(hw-1.4))); lamps.append((d[0],y+7.6,d[2],.6))
            elif r in(0,2,3,5) and rng.random()<(.8 if e.t!='LN' else .55): add_inst('grate',p[0],y+.004,p[2],yaw); add_inst(tl[k%len(tl)],p[0],y,p[2],rng.uniform(0,6.28),rng.uniform(.72,1.0) if e.t!='LN' else rng.uniform(.6,.8))
            elif rng.random()<.75:
                it=['bench','bin','hydrant','ubox1','ubox2','planter','bin','bench'][rng.integers(8)]; add_inst(it,p[0],y,p[2],yaw+(math.pi if it=='bench' else 0))
            # cafe sets by the facades
            if z in('old','mid','marina') and rng.random()<.10 and sw>4:
                p2=epos(e,np.array(q+2.5),np.array(side*(hw+sw-1.3))); add_inst('cafe',p2[0],p2[1]+CF*(sw-1.3)+CB+.05,p2[2],rng.uniform(0,6.28))
            k+=1
        if t['park']:
            for q in np.arange(a+13,b-13,6.1):
                if rng.random()<.62:
                    u=side*(hw-1.22+rng.uniform(-.1,.1)); p=epos(e,np.array(q),np.array(u)); v_=e.P.tan(np.array(q)); v_=v_*(-side)   # right hand traffic: right side(-) travels forward
                    dy=epos(e,np.array(q+1),np.array(u))[1]-epos(e,np.array(q-1),np.array(u))[1]
                    park_cars.append((CARS[rng.integers(len(CARS))],p[0],p[1],p[2],math.atan2(-v_[0],-v_[1]),float(dy/2*(-side)),int(rng.integers(0,12))))
# ---------- junction decals, signals
SIG=[]; DEC={'zebra':(0,0,.25,.25),'arrS':(.25,0,.5,.25),'arrL':(.5,0,.75,.25),'arrSL':(.75,0,1,.25),'paint':(0,.25,.25,.5),'man1':(.25,.25,.5,.5),'man2':(.5,.25,.75,.5),'man3':(.75,.25,1,.5),'crk1':(0,.5,.25,.75),'crk2':(.25,.5,.5,.75),'crk3':(.5,.5,.75,.75),'crk4':(.75,.5,1,.75),'skid':(0,.75,.25,1),'oil':(.25,.75,.5,1),'chev':(.5,.75,.75,1),'patch':(.75,.75,1,1)}
def dq(e,s0,s1,u0,u1,name,rep=1,colr=(1,1,1,1),fwd=True,lift=.006):
    """decal quad(s) on edge. (s0,u0)..(s1,u1); texture v up along +s if fwd"""
    r=DEC[name]; n=max(1,int(math.ceil(abs(s1-s0)/4))) if rep==1 else rep
    if rep>1: ss=[(s0,s1)]*rep; uu=np.linspace(u0,u1,rep+1); it=[(s0,s1,uu[i],uu[i+1],0,1) for i in range(rep)]
    else: q=np.linspace(s0,s1,n+1); it=[(q[i],q[i+1],u0,u1,i/n,(i+1)/n) for i in range(n)]
    for a0,a1,b0,b1,v0,v1 in it:
        P=epos(e,np.array([a0,a0,a1,a1]),np.array([b0,b1,b1,b0])); P[:,1]+=lift; P=P[None]
        V0=r[3]+(r[1]-r[3])*v0; V1=r[3]+(r[1]-r[3])*v1; UV=np.array([[[r[0],V0],[r[2],V0],[r[2],V1],[r[0],V1]]])
        n_=np.cross(P[0,1]-P[0,0],P[0,3]-P[0,0]); 
        if n_[1]<0: P=P[:,::-1]; UV=UV[:,::-1]
        decal[key(P[0,0,0],P[0,0,2])].quads(P,[0,1,0],UV,[0,0],colr)
for n,l in N.out.items():
    if len(l)<3: continue
    big=any(q[1].t in('AV','CO','ST') for q in l); grp0=None
    for i,(ang,e,fwd,d) in enumerate(l):
        t=T[e.t]; tr=N.trim[(e.id,fwd)]; S_=lambda x:(tr+x if fwd else e.L-tr-x); hw=t['hw']-.5
        if e.t!='EX': dq(e,S_(1.0),S_(4.0),-hw,hw,'zebra',rep=int(round(hw)))
        # incoming lanes: travelling toward node: outgoing dir d, incoming on left side of outgoing (right-hand traffic)
        su=(1 if fwd else -1); lo=t['med']/2+.3 if t['med'] else .2; hi=hw-(t['park'] or 0)
        dq(e,S_(5.2),S_(5.7),su*lo,su*hi,'paint')
        for k in range(t['n']):
            uc=su*((t['med']/2+.35 if t['med'] else 0)+t['lw']*(k+.5)); nm='arrSL' if (k==0 and t['n']>1) else 'arrS'
            for dist in(11,):
                s0,s1=S_(dist+4.2),S_(dist)
                dq(e,s0,s1,uc-(1 if (s1>s0) else -1)*-.85,uc+(1 if (s1>s0) else -1)*-.85,nm)
        if big and e.t!='EX':
            a2=round(math.degrees(ang)/90)%2; p=epos(e,np.array(S_(4.6)),np.array(su*(t['hw']+.9))); y=p[1]+CF*.9+CB+.02; v_=e.P.tan(np.array(S_(4.6))); v_=v_*(1 if fwd else -1)  # outgoing dir
            yaw=math.atan2(-(-v_[0]),-(-v_[1]))  # faces incoming traffic: signal looks along outgoing dir
            kind='tl_arm' if e.t in('AV','CO','ST') else 'tl_pole'; add_inst(kind,p[0],y,p[2],math.atan2(-v_[0],-v_[1]),1.0,a2+2*(hash(n)%64)); SIG.append((n,e.id,fwd,int(a2)))
for e in N.edges:
    t=T[e.t]; a=e.trA+8; b=e.L-e.trB-8
    for _ in range(int((b-a)/26)):
        s=rng.uniform(a,b); u=rng.uniform(-t['hw']+3,t['hw']-3); 
        if t['med'] and abs(u)<3.4: continue
        if e.t=='EX' and rng.random()<.7: continue
        k=rng.random()
        if k<.3 and e.t!='EX': dq(e,s,s+.8,u-.4,u+.4,['man1','man2','man3'][rng.integers(3)])
        elif k<.62: w=rng.uniform(1.5,3); dq(e,s,s+rng.uniform(2,6),u-w/2,u+w/2,['crk1','crk2','crk3','crk4'][rng.integers(4)],colr=(1,1,1,.85))
        elif k<.8: dq(e,s,s+rng.uniform(8,20),u-.95,u+.95,'skid',colr=(1,1,1,rng.uniform(.35,.7)))
        elif k<.9: w=rng.uniform(1,2); dq(e,s,s+w,u-w/2,u+w/2,'oil',colr=(1,1,1,.6))
        else: w=rng.uniform(1.6,3.4); dq(e,s,s+rng.uniform(2,7),u-w/2,u+w/2,'patch',colr=(1,1,1,.8))
exec(open('/home/claude/city/city3.py').read())
