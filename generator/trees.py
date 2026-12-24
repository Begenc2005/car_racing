import numpy as np,cv2,math,glob,json
A='/home/claude/assets/acg/'; rng=np.random.default_rng(11)
def leaves(n):
    c=cv2.imread(glob.glob(f'{A}{n}_1K-PNG/*_Color.png')[0]).astype(np.float32)/255; o=cv2.imread(glob.glob(f'{A}{n}_1K-PNG/*_Opacity.png')[0],0); m=(o>100).astype(np.uint8); k,lab,st,_=cv2.connectedComponentsWithStats(m); out=[]
    for i in range(1,k):
        x,y,w,h,a=st[i]
        if a<6000: continue
        q=np.dstack([c[y:y+h,x:x+w],(lab[y:y+h,x:x+w]==i).astype(np.float32)]); out.append(q)
    return out
def stamp(img,leaf,cx,cy,size,ang,shade):
    h,w=leaf.shape[:2]; s=size/max(h,w); M=cv2.getRotationMatrix2D((w/2,h*.98),ang,s); M[0,2]+=cx-w/2; M[1,2]+=cy-h*.98
    pm=leaf.copy(); pm[...,:3]*=pm[...,3:]; r=cv2.warpAffine(pm,M,(img.shape[1],img.shape[0]),flags=cv2.INTER_AREA if s<.5 else cv2.INTER_LINEAR); a=r[...,3:]; img[...,:3]=img[...,:3]*(1-a)+r[...,:3]*shade; img[...,3:]=img[...,3:]*(1-a)+a
def cluster(lv,S=512,n=120,size=(38,62),tint=(1,1,1)):
    img=np.zeros((S,S,4),np.float32); tw=np.zeros((S,S,4),np.float32); base=np.array([S/2,S*.97]); pts=[]
    for b in range(9):
        a=-math.pi/2+(b-4)*.27+rng.normal(0,.06); p=base.copy(); L=S*(.88 if 2<b<6 else (.74 if 0<b<8 else .5))
        for t in range(14):
            q=p+np.array([math.cos(a),math.sin(a)])*L/14; cv2.line(tw,tuple(int(v) for v in p),tuple(int(v) for v in q),(.12,.2,.25,1),max(1,int(5-t*.33)),cv2.LINE_AA); p=q; a+=rng.normal(0,.07); pts.append((p.copy(),a,t))
            if rng.random()<.5:
                e=p+np.array([math.cos(a+rng.choice([-1,1])*.7),math.sin(a)])*rng.uniform(14,34); cv2.line(tw,tuple(int(v) for v in p),tuple(int(v) for v in e),(.12,.2,.25,1),2,cv2.LINE_AA); pts.append((e,a,t))
    img[:]=tw; order=rng.permutation(len(pts))[:n*2]
    for i in sorted(order,key=lambda k:rng.random()):
        p,a,t=pts[i]
        if t<1 or not(45<p[0]<S-45 and 50<p[1]<S-6): continue
        sd=rng.choice([-1,1]); an=-(math.degrees(a)+90)+sd*rng.uniform(20,75); stamp(img,lv[rng.integers(len(lv))],p[0],p[1],rng.uniform(*size),an,np.array(tint)*rng.uniform(.62,1.08))
    m=img[...,3:]>.02; img[...,:3]=np.where(m,img[...,:3]/np.maximum(img[...,3:],.02),0)
    # bleed colour
    c=img[...,:3].copy(); w=(img[...,3]>.3).astype(np.float32); 
    for k in (3,9,27,81): b=cv2.blur(c*w[...,None],(k,k)); q=cv2.blur(w,(k,k)); f=(w<.5)&(q>1e-3); c[f]=(b/np.maximum(q,1e-3)[...,None])[f]; w=np.where(f,1,w)
    img[...,:3]=c; return img
def frond(S=512):
    Z=2; W=S*Z; img=np.zeros((W,W,4),np.float32)
    for k,x in enumerate(np.arange(24,W-10,17)):
        t=x/W; L=min(t/.16,1)**.5*(1-t)**.5*W*.50+10; y0=W/2
        for sg in(-1,1):
            L2=L*rng.uniform(.88,1.06); an=math.radians(rng.uniform(44,54)*(1-.35*t)); ex=x+L2*math.cos(an); ey=y0+sg*L2*math.sin(an); g=rng.uniform(.62,1.2); n=np.array([-(ey-y0),ex-x]); n=n/np.linalg.norm(n)*rng.uniform(3.6,5.0); mx,my=x*.55+ex*.45,y0*.55+ey*.45
            col=(.055*g,.185*g,.13*g,1) if rng.random()>.08 else (.10*g,.22*g,.24*g,1); pts=np.array([[x-2,y0],[mx+n[0],my+n[1]],[ex,ey],[mx-n[0],my-n[1]]],np.float32); cv2.fillPoly(img,[(pts*8).astype(np.int32)],col,cv2.LINE_AA,3)
    cv2.line(img,(0,W//2),(W-24,W//2),(.09,.24,.25,1),7,cv2.LINE_AA); img=cv2.resize(img,(S,S),interpolation=cv2.INTER_AREA); img[...,:3]=np.where(img[...,3:]>.02,img[...,:3]/np.maximum(img[...,3:],.02),np.array([.055,.18,.13])); return img
def needles(S=512):
    img=np.zeros((S,S,4),np.float32); 
    for x in range(4,S-10,26):
        t=x/S; L=S*.44*(1-t)**.8+18
        for sg in(-1,1):
            a=math.radians(48)*sg+rng.normal(0,.10); p=np.array([x,S/2.]); n=int(L/4)
            q=p+np.array([math.cos(a),math.sin(a)])*L; cv2.line(img,tuple(p.astype(int)),tuple(q.astype(int)),(.04,.07,.09,1),2,cv2.LINE_AA)
            for k in range(n):
                c=p+(q-p)*k/n; g=rng.uniform(.6,1.2)
                for s2 in(-1,1): b=a+s2*.75; e=c+np.array([math.cos(b),math.sin(b)])*rng.uniform(12,19); cv2.line(img,tuple(c.astype(int)),tuple(e.astype(int)),(.07*g,.19*g,.11*g,1),2,cv2.LINE_AA)
    img[...,:3]=np.where(img[...,3:]>.02,img[...,:3]/np.maximum(img[...,3:],.02),np.array([.045,.12,.07])); return img
L24,L23=leaves('LeafSet024'),leaves('LeafSet023'); print(len(L24),len(L23))
at=np.zeros((1024,1024,4),np.float32); at[:512,:512]=cluster(L24); at[:512,512:]=cluster(L23,size=(40,66)); at[512:,:512]=frond(); at[512:,512:]=needles()
at[...,3]=np.clip(at[...,3]*1.15,0,1); cv2.imwrite('/home/claude/game/assets/tex/leaves.png',(np.clip(at,0,1)*255).astype(np.uint8))
bk=cv2.imread(glob.glob(A+'Bark012_1K-JPG/*_Color.jpg')[0]); cv2.imwrite('/home/claude/game/assets/tex/bark.jpg',cv2.resize(bk,(512,512),interpolation=cv2.INTER_AREA))
# ---- geometry
R={'A':(0,0),'B':(.5,0),'P':(0,.5),'N':(.5,.5)}
class T:
    def __init__(s): s.p=[];s.n=[];s.u=[];s.c=[];s.i=[]
    def add(s,p,n,u,c,i): k=len(s.p); s.p+=list(p); s.n+=list(n); s.u+=list(u); s.c+=list(c); s.i+=[[a+k for a in t] for t in i]
    def tube(s,a,b,r0,r1,seg,ao0=.8,ao1=.6,w0=0,w1=.2):
        a,b=np.array(a,float),np.array(b,float); d=(b-a)/np.linalg.norm(b-a); x=np.cross(d,[0,0,1] if abs(d[2])<.9 else [1,0,0]); x/=np.linalg.norm(x); y=np.cross(d,x); L=np.linalg.norm(b-a); P=[];N=[];U=[];C=[];I=[]
        for j,(c,r,ao,w) in enumerate(((a,r0,ao0,w0),(b,r1,ao1,w1))):
            for k in range(seg+1): t=k/seg*2*math.pi; n=x*math.cos(t)+y*math.sin(t); P.append(c+n*r); N.append(n); U.append((k/seg*max(1,round(r0*6)),j*L*.6)); C.append((0,ao,w,1))
        for k in range(seg): I+=[(k,k+1,k+seg+2),(k,k+seg+2,k+seg+1)]
        s.add(P,N,U,C,I)
    def card(s,c,up,right,w,h,rect,nrm,ao,wind,seg=1,droop=0):
        u0,v0=rect; P=[];N=[];U=[];C=[];I=[]
        for j in range(seg+1):
            f=j/seg; q=c+up*h*f+np.array([0,-1,0])*droop*f*f
            for sg in(-.5,.5): P.append(q+right*w*sg); N.append(nrm); U.append((u0+.5*(sg+.5),v0+.5*(1-f))); C.append((1,ao,wind*(.6+.4*f),1))
        for j in range(seg): a=j*2; I+=[(a,a+1,a+3),(a,a+3,a+2)]
        s.add(P,N,U,C,I)
    def out(s): return dict(p=np.array(s.p,'<f4'),n=np.array(s.n,'<f4'),u=np.array(s.u,'<f4'),c=np.array(s.c,'<f4'),i=np.array(s.i,'<i4'))
def nz(v): return v/max(np.linalg.norm(v),1e-6)
def broad(seed,rect,H=8.5,cr=(2.9,2.6),trunk=2.7,cards=95,cs=2.1,lod=0):
    r=np.random.default_rng(seed); t=T(); cen=np.array([0,trunk+cr[1]*.95,0]); tr=.17*H/8.5
    p=np.zeros(3); q=np.array([r.normal(0,.12),trunk,r.normal(0,.12)]); t.tube(p+[0,-.3,0],q,tr*1.25,tr*.8,8 if lod==0 else 5,.75,.55)
    for k in range(6 if lod==0 else 3):
        a=k*2.4+r.uniform(0,.6); e=cen+np.array([math.cos(a)*cr[0]*.62,r.uniform(-.1,.55)*cr[1],math.sin(a)*cr[0]*.62]); m=(q+e)/2+np.array([0,.3,0]); t.tube(q,m,tr*.5,tr*.3,5 if lod==0 else 3,.5,.4,.1,.4); 
        if lod==0: t.tube(m,e,tr*.3,.02,4,.4,.4,.4,.7)
    n=cards if lod==0 else cards//4; sc=1. if lod==0 else 1.75
    for k in range(n):
        z=1-2*(k+.5)/n; ph=k*2.39996+r.uniform(-.3,.3); rr=math.sqrt(1-z*z); d=np.array([math.cos(ph)*rr,z,math.sin(ph)*rr]); f=r.uniform(.45,.95)**.6; lump=1+.16*math.sin(ph*3+z*5)
        c=cen+d*np.array([cr[0],cr[1],cr[0]])*f*lump; o=nz(d+np.array([0,.25,0])); up=nz(d*.75+np.array([0,.45,0])+r.normal(0,.35,3)); ri=nz(np.cross(up,nz(d+r.normal(0,.5,3)))); s_=cs*sc*r.uniform(.8,1.2)
        ao=np.clip(.30+.55*f*(.55+.45*(d[1]*.5+.5))+.2*d[1],.12,1); t.card(c-up*s_*.5,up,ri,s_,s_,rect,nz(o+r.normal(0,.12,3)),ao,.9)
    return t.out()
def palm(seed,lod=0):
    r=np.random.default_rng(seed); t=T(); H=8.2; p=np.zeros(3); lean=np.array([r.uniform(-.5,.5),0,r.uniform(-.5,.5)]); sg=6 if lod==0 else 2
    for k in range(sg): f0,f1=k/sg,(k+1)/sg; a=lean*f0*f0+np.array([0,H*f0-.2*(k==0),0]); b=lean*f1*f1+np.array([0,H*f1,0]); t.tube(a,b,.24-.09*f0+(.08 if k==0 else 0),.24-.09*f1,8 if lod==0 else 5,.8,.8,.1*f0,.1*f1)
    top=lean+np.array([0,H,0]); n=38 if lod==0 else 17
    for k in range(n):
        f0=k/n; a=k*2.39996+r.uniform(-.12,.12); el=1.28-1.95*f0**1.05+r.uniform(-.1,.1); L=r.uniform(2.9,3.6)*(1-.12*f0); u0,v0=R['P']; P=[];N=[];U=[];C=[];I=[]; m=6 if lod==0 else 3; q=top+np.array([math.cos(a)*.1,.05-.25*f0,math.sin(a)*.1]); e=el; tw=r.uniform(-.35,.35)
        for j in range(m+1):
            f=j/m; d=np.array([math.cos(a)*math.cos(e),math.sin(e),math.sin(a)*math.cos(e)]); ri=nz(np.cross(d,[0,1,0])); up=np.cross(ri,d); ri=ri*math.cos(tw*f)+up*math.sin(tw*f); w=.60*(1 if lod==0 else 1.45); fold=.30+.35*f
            for s_ in(-1,0,1): P.append(q+ri*w*s_*math.cos(fold)-np.cross(ri,d)*w*abs(s_)*math.sin(fold)); N.append(nz(np.cross(ri,d)*.7+np.array([0,.6,0])+d*.25+ri*s_*.45)); U.append((u0+.5*f*.985+.003,v0+.25+.243*s_)); C.append((1,np.clip(1.0-.62*f0+.12*f,.2,1),.35+.65*f,1))
            q=q+d*L/m; e-=(1.25+.35*math.cos(el))*(.35+f)/m*1.05
        for j in range(m):
            for s_ in(0,1): b=j*3+s_; I+=[(b,b+1,b+4),(b,b+4,b+3)]
        t.add(P,N,U,C,I)
    return t.out()
def pine(seed,lod=0):
    r=np.random.default_rng(seed); t=T(); H=13.; t.tube([0,-.4,0],[0,H*.97,0],.24,.03,6 if lod==0 else 4,.5,.7,0,.5); n=128 if lod==0 else 40; u0,v0=R['N']
    for k in range(n):
        f=(k+.5)/n; y=1.6+(H-1.4)*f; L=(3.1*(1-f)**.8+.45)*r.uniform(.85,1.1)*(1 if lod==0 else 1.15); a=k*2.39996; el=.25*f-.18; d=np.array([math.cos(a)*math.cos(el),math.sin(el),math.sin(a)*math.cos(el)]); ri=nz(np.cross(d,[0,1,0])); w=L*(.80 if lod==0 else 1.15); P=[];N=[];U=[];C=[];I=[]
        for j in range(3):
            g=j/2; q=np.array([0,y,0])+d*L*g+np.array([0,-.55*g*g*L*.42,0])
            for s_ in(-1,1): P.append(q+ri*w*s_*.5*(1)); N.append(nz(np.array([0,.7,0])+d*.8)); U.append((u0+.5*g*.99+.004,v0+.25+.235*s_)); C.append((1,np.clip(.25+.6*g+.2*f,0,1),.4+.6*g,1))
        for j in range(2): b=j*2; I+=[(b,b+1,b+3),(b,b+3,b+2)]
        t.add(P,N,U,C,I)
    return t.out()
G={'treeA':[broad(1,R['A'],lod=l) for l in(0,1)],'treeB':[broad(2,R['B'],9.5,(2.4,3.3),2.8,95,2.0,lod=l) for l in(0,1)],'treeC':[broad(3,R['A'],10.5,(4.0,3.3),2.9,120,2.6,lod=l) for l in(0,1)],'palm':[palm(4,l) for l in(0,1)],'pine':[pine(5,l) for l in(0,1)]}
f=open('/home/claude/game/build_src/props.bin','wb'); man=[]
def wr(name,lod,g,w=None):
    p=g['p']; ii=g['i'][:,[0,2,1]]; w=np.zeros((len(p),2),'<f4') if w is None else w; man.append(dict(name=name,lod=lod,off=f.tell(),nv=len(p),ni=ii.size)); [f.write(np.ascontiguousarray(x).tobytes()) for x in(p,g['n'],g['u'],w.astype('<f4'),g['c'],ii.astype('<i4'))]
for k,v in G.items():
    for l,g in enumerate(v): wr(k,l,g); print(k,l,len(g['i']))
exec(open('/home/claude/city/props.py').read())
f.close(); json.dump(man,open('/home/claude/game/build_src/props.json','w'))
