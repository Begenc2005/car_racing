"""Street fronts from the Lumberyard Bistro kit: every front edge of a classic lot becomes a row of town houses, mitred at the corners."""
BM=json.load(open('/home/claude/bistro/meta.json')); BIDX={m['name']:i for i,m in enumerate(BM)}; BIS=[]
# usable ranges of horizontal stretch and how often each front shows up
BW={'arc':.7,'bank':.55,'bankS':.6,'bankW':.8,'slim':1.,'bisS':1.2,'bisW':1.,'c9':.9,'s14':.9,'cream':1.3,'hotelA':1.,'hotelB':1.,'hotelC':1.1,'rowa':1.,'rowb':.7,'rowc':1.1,'row':.8,'shopA':1.25,'shopB':1.25,'villa':1.,'west2':.9}
BU=__import__('collections').Counter()
def pick_row(l,rng,hl=None,hr=None,shop=1.):
    """sequence of fronts filling a street edge of length l; hl/hr: wanted height at the corners"""
    best=(1e9,None); names=[m['name'] for m in BM]; pr=np.array([BW[n]/(1+.10*BU[n]) for n in names]); pr/=pr.sum()
    for t in range(260):
        seq=[]; W_=0
        while W_<l*.90 and len(seq)<12:
            k=int(rng.choice(len(BM),p=pr)); seq.append(k); W_+=BM[k]['w']
        r=l/W_
        if not .80<r<1.22: continue
        c=abs(math.log(r))*7+sum(1.3 for a,b in zip(seq,seq[1:]) if a==b)+.35*sum(abs(BM[a]['eave']-BM[b]['eave'])/6 for a,b in zip(seq,seq[1:]))+.12*len(set(seq))*0
        nm=[names[k] for k in seq]; fam=lambda n:{'bankS':'bank','bankW':'bank','hotelC':'hotelB','rowa':'row','rowb':'row','rowc':'row','s14':'c9','shopB':'shopA'}.get(n,n); c+=sum(.9 for a,b in zip(nm,nm[1:]) if fam(a)==fam(b) and not fam(a)=='row')
        if hl is not None: c+=abs(BM[seq[0]]['H']-hl)*.35
        if hr is not None: c+=abs(BM[seq[-1]]['H']-hr)*.35
        c+=rng.uniform(0,.8)
        if c<best[0]: best=(c,seq)
    return best[1]
def terrace(cx,P,streets,party,rng,lvl,ybase,ysf):
    P=ccw(P); fr_=frames(P,lvl); n=len(fr_); poly=Polygon(P); st=[i in streets and l>3.8 for _,l,i in fr_]
    # exterior turn at the right end of each edge -> mitre
    order={i:q for q,(_,l,i) in enumerate(fr_)}; S=[f.S for f,_,_ in fr_]; O=[np.asarray(f.O,float) for f,_,_ in fr_]; E=[O[q]+S[q]*fr_[q][1] for q in range(n)]
    def nxt(q,end):
        for r in range(n):
            if r!=q and np.hypot(*( (O[r] if end else E[r])-(E[q] if end else O[q]))[[0,2]])<.05: return r
        return None
    def tan_(a,b): # a left edge, b right edge (seen from the street)
        c=np.clip(S[a]@S[b],-1,1); ph=math.acos(c); cr=np.cross(S[a],S[b])[1]; return float(np.clip(math.tan(ph/2),0,1.35)*(1 if cr>0 else -1))
    H=[None]*n; ends={}; tops=[]; eaves=[]; col=lin(STUCCO[rng.integers(len(STUCCO))]); lay=int(rng.choice([4,5,5,0])); 
    if lay!=5: col=W
    for q in range(n):
        if not st[q]: continue
        f,l,i=fr_[q]; a=nxt(q,False); b=nxt(q,True); a=a if a is not None and st[a] else None; b=b if b is not None and st[b] else None
        hl=ends.get((a,1)) if a is not None else None; hr=ends.get((b,0)) if b is not None else None; seq=pick_row(l,rng,hl,hr)
        if seq is None: seq=[BIDX['rowb']]
        ends[(q,0)]=BM[seq[0]]['H']; ends[(q,1)]=BM[seq[-1]]['H']; W_=sum(BM[k]['w'] for k in seq); r=l/W_; x=0.
        tl=tan_(a,q) if a is not None else 0.; tr=tan_(q,b) if b is not None else 0.
        for j,k in enumerate(seq):
            BU[BM[k]['name']]+=1; o=O[q]+S[q]*x; w_=BM[k]['w']*r; o2=o+S[q]*w_; yj=max(ysf(o[[0,2]]),ysf(o2[[0,2]]),ysf(((o+o2)/2)[[0,2]]))+.02; dl=yj-lvl
            for lod in(0,1): rect(cx.arch[lod],f,x,x+w_,ybase-lvl,dl+.02,0,L['granite'],(.5,.5,.5,1))
            BIS.append((k,float(o[0]),float(yj),float(o[2]),float(S[q][0]),float(S[q][2]),float(r),tl if j==0 else 0.,tr if j==len(seq)-1 else 0.,float(rng.random()),int(rng.integers(8)))); x+=BM[k]['w']*r; tops.append(BM[k]['H']+dl); eaves.append(BM[k]['eave']+dl)
    if not eaves: return None
    eh=min(eaves); top=max(tops)
    for lod in(0,1):
        for q in range(n):
            if st[q]: continue
            f,l,i=fr_[q]; pt=party.get(i)
            if pt is not None and pt>=lvl+eh: continue
            rect(cx.arch[lod],f,0,l,ybase-lvl,eh,0,lay,col)
            if pt is None and lod==0 and l>5:
                m=max(1,int(l/3.4)); c=(np.arange(m)+.5)*l/m; nf=max(1,int((eh-1)/3.5)); yy=np.arange(nf)*3.5+1.2; X_,Y_=np.meshgrid(c,yy); X_=X_.ravel();Y_=Y_.ravel(); glass(cx.gl[0],f,X_-.6,X_+.6,Y_,Y_+1.7,.03,1.2,1.7,rng.random(len(X_)),11,rng.choice(ROOMS_HOME,len(X_)))
        fill(P,np.full(len(P),lvl+eh),cx.arch[lod],L['bitumen'],(.75,.75,.76,1))
    # core behind the roofs
    C=poly
    for q in range(n):
        if st[q]: a,b=O[q][[0,2]],E[q][[0,2]]; C=C.difference(LineString([a,b]).buffer(5.6,cap_style=2))
    if C.geom_type!='Polygon': C=max(C.geoms,key=lambda g:g.area) if len(getattr(C,'geoms',[])) else None
    if C is not None and C.area>25:
        c=ccw(simp(C,.4)); th=top-1.2
        for f,l,i in frames(c,lvl):
            for lod in(0,1): rect(cx.arch[lod],f,0,l,eh-.2,th,0,lay,col)
        for lod in(0,1): fill(c,np.full(len(c),lvl+th),cx.arch[lod],L['gravel'],(.7,.7,.7,1))
        prism(cx.shadow,c,ybase,lvl+th)
    prism(cx.shadow,P,ybase,lvl+eh)
    return lvl+top
