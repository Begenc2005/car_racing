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
# ---- geometry
R={'A':[(i*.25,0) for i in range(4)],'B':[(i*.25,.25) for i in range(4)],'P':(0,.75),'N':(.25,.75),'F':[(0,.5),(.25,.5)]}; CW=.25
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
def leafcard(t,c,up,ri,w,h,rect,cen,ao,wind,r,seg=2,cup=.22):
    """a real branch photograph on a cupped card, shaded by the lump it belongs to"""
    u0,v0=rect; fl=r.random()<.5; nn=nz(np.cross(ri,up)); out=nz(c-cen); 
    if np.dot(nn,out)<0: nn=-nn
    P=[];N=[];U=[];C=[];I=[]; k=seg+1
    for j in range(k):
        for i in range(k):
            a,b=i/seg-.5,j/seg-.5; q=c+ri*a*w+up*b*h-nn*cup*w*(a*a+b*b)*2; P.append(q); N.append(nz(nz(q-cen)*1.0+nn*.12+np.array([0,.22,0]))); ua=(1-i/seg) if fl else i/seg; U.append((u0+CW*(.004+.992*ua),v0+CW*(.004+.992*(1-j/seg)))); C.append((1,ao*(.82+.18*j/seg),wind*(.6+.4*j/seg),1))
    for j in range(seg):
        for i in range(seg): q=j*k+i; I+=[(q,q+1,q+k+1),(q,q+k+1,q+k)]
    t.add(P,N,U,C,I)
def limb(t,pts,r0,r1,seg,ao=.6,w0=0,w1=.4):
    n=len(pts)-1
    for k in range(n): f0,f1=k/n,(k+1)/n; t.tube(pts[k],pts[k+1],r0+(r1-r0)*f0,r0+(r1-r0)*f1,seg,ao,ao*.9,w0+(w1-w0)*f0,w0+(w1-w0)*f1)
def broad(seed,rects,H=8.8,cr=(2.9,2.7),trunk=2.7,blobs=13,per=11,cs=1.75,lod=0):
    r=np.random.default_rng(seed); t=T(); cen=np.array([0,trunk+cr[1]*.92,0]); tr=.15*H/8.8; bend=r.normal(0,.16,3); bend[1]=0
    base=[np.array([0,-.3,0]),np.array([0,.25,0]),bend*.5+[0,trunk*.55,0],bend+[0,trunk,0],bend*1.3+[0,trunk+cr[1]*.75,0]]
    limb(t,base[:2],tr*1.75,tr*1.12,9 if lod==0 else 5,.6); limb(t,base[1:],tr*1.12,tr*.45,9 if lod==0 else 5,.75,0,.2)
    bl=[]
    for k in range(blobs):
        z=.95-1.55*((k+.5)/blobs); ph=k*2.39996+r.uniform(-.45,.45); rr=math.sqrt(max(1-z*z,.05)); d=np.array([math.cos(ph)*rr,z,math.sin(ph)*rr]); bl.append((cen+d*np.array([cr[0],cr[1],cr[0]])*r.uniform(.46,.86),d,r.uniform(.78,1.22)))
    for k,(c,d,bs_) in enumerate(bl):
        if lod and k%2: continue
        s0=base[2+k%2]*(1-.5)+base[3]*.5 if d[1]<.2 else base[3+(k%2)]; m=(s0+c)/2+np.array([0,-.12+.25*abs(d[0]),0])+r.normal(0,.12,3); limb(t,[s0,m,c],tr*.42,.018,5 if lod==0 else 3,.45,.1,.6)
    pr=per if lod==0 else max(int(per*.42),4); sc=1. if lod==0 else 1.42
    for k,(c,d,bs_) in enumerate(bl):
        br=cr[0]*r.uniform(.34,.46)*bs_
        for j in range(pr):
            z=1-2*(j+.5)/pr; ph=j*2.39996+k; rr=math.sqrt(1-z*z); e=np.array([math.cos(ph)*rr,z*.85,math.sin(ph)*rr]); q=c+e*br*r.uniform(.45,.95); o=nz(e+d*.5); up=nz(np.array([0,1,0])*.9+o*.35+r.normal(0,.42,3)); nn=nz(o+r.normal(0,.55,3)); ri=nz(np.cross(up,nn)); up=nz(np.cross(nn,ri)); s_=cs*sc*r.uniform(.72,1.08)*(.88+.12*bs_)
            dep=np.linalg.norm((q-cen)/np.array([cr[0],cr[1],cr[0]])); ao=np.clip(.10+.66*np.clip(dep-.22,0,1)+.22*(e[1]*.5+.5)+.16*d[1],.08,1); leafcard(t,q,up,ri,s_,s_,rects[r.integers(4)],c*.45+cen*.55,ao,.9,r,2 if lod==0 else 1)
        # loose sprays reaching out of the crown: they break the round outline
        for j in range(2 if lod==0 else 1):
            o=nz(d*.8+r.normal(0,.55,3)+np.array([0,.12,0])); q=c+o*br*r.uniform(.82,1.12); up=nz(o*.9+np.array([0,.35,0])+r.normal(0,.2,3)); nn=nz(np.cross(up,r.normal(0,1,3))); ri=nz(np.cross(up,nn)); s_=cs*r.uniform(.46,.66)*(1 if lod==0 else 1.5); leafcard(t,q,up,ri,s_,s_,rects[r.integers(4)],c,.92,1.,r,1)
    return t.out()
def palm(seed,lod=0):
    r=np.random.default_rng(seed); t=T(); H=8.2; p=np.zeros(3); lean=np.array([r.uniform(-.5,.5),0,r.uniform(-.5,.5)]); sg=6 if lod==0 else 2
    for k in range(sg): f0,f1=k/sg,(k+1)/sg; a=lean*f0*f0+np.array([0,H*f0-.2*(k==0),0]); b=lean*f1*f1+np.array([0,H*f1,0]); t.tube(a,b,.24-.09*f0+(.08 if k==0 else 0),.24-.09*f1,8 if lod==0 else 5,.8,.8,.1*f0,.1*f1)
    top=lean+np.array([0,H,0]); n=38 if lod==0 else 17
    for k in range(n):
        f0=k/n; a=k*2.39996+r.uniform(-.12,.12); el=1.28-1.95*f0**1.05+r.uniform(-.1,.1); L=r.uniform(2.9,3.6)*(1-.12*f0); u0,v0=R['P']; P=[];N=[];U=[];C=[];I=[]; m=6 if lod==0 else 3; q=top+np.array([math.cos(a)*.1,.05-.25*f0,math.sin(a)*.1]); e=el; tw=r.uniform(-.35,.35)
        for j in range(m+1):
            f=j/m; d=np.array([math.cos(a)*math.cos(e),math.sin(e),math.sin(a)*math.cos(e)]); ri=nz(np.cross(d,[0,1,0])); up=np.cross(ri,d); ri=ri*math.cos(tw*f)+up*math.sin(tw*f); w=.60*(1 if lod==0 else 1.45); fold=.30+.35*f
            for s_ in(-1,0,1): P.append(q+ri*w*s_*math.cos(fold)-np.cross(ri,d)*w*abs(s_)*math.sin(fold)); N.append(nz(np.cross(ri,d)*.7+np.array([0,.6,0])+d*.25+ri*s_*.45)); U.append((u0+CW*(f*.985+.006),v0+CW*(.5+.486*s_))); C.append((1,np.clip(1.0-.62*f0+.12*f,.2,1),.35+.65*f,1))
            q=q+d*L/m; e-=(1.25+.35*math.cos(el))*(.35+f)/m*1.05
        for j in range(m):
            for s_ in(0,1): b=j*3+s_; I+=[(b,b+1,b+4),(b,b+4,b+3)]
        t.add(P,N,U,C,I)
    return t.out()
def pine(seed,lod=0):
    r=np.random.default_rng(seed); t=T(); H=13.; t.tube([0,-.4,0],[0,H*.97,0],.24,.03,6 if lod==0 else 4,.5,.7,0,.5); n=128 if lod==0 else 40; 
    for k in range(n):
        f=(k+.5)/n; y=1.6+(H-1.4)*f; L=(3.1*(1-f)**.8+.45)*r.uniform(.85,1.1)*(1 if lod==0 else 1.15); a=k*2.39996; el=.25*f-.18; d=np.array([math.cos(a)*math.cos(el),math.sin(el),math.sin(a)*math.cos(el)]); ri=nz(np.cross(d,[0,1,0])); w=L*(.80 if lod==0 else 1.15); P=[];N=[];U=[];C=[];I=[]
        u0,v0=R['F'][k%2]
        for j in range(3):
            g=j/2; q=np.array([0,y,0])+d*L*g+np.array([0,-.55*g*g*L*.42,0])
            for s_ in(-1,1): P.append(q+ri*w*s_*.5*(1)); N.append(nz(np.array([0,.7,0])+d*.8)); U.append((u0+CW*(.5+.49*s_),v0+CW*(1-g*.99-.005))); C.append((1,np.clip(.25+.6*g+.2*f,0,1),.4+.6*g,1))
        for j in range(2): b=j*2; I+=[(b,b+1,b+3),(b,b+3,b+2)]
        t.add(P,N,U,C,I)
    return t.out()
G={'treeA':[broad(1,R['A'],lod=l,blobs=16,per=10,cs=1.72) for l in(0,1)],'treeB':[broad(2,R['B'],9.6,(2.6,3.3),2.8,17,10,1.75,lod=l) for l in(0,1)],'treeC':[broad(3,R['A'],10.8,(3.9,3.4),2.9,22,11,1.95,lod=l) for l in(0,1)],'palm':[palm(4,l) for l in(0,1)],'pine':[pine(5,l) for l in(0,1)]}
# date palm: modelled fronds (CC0, Amanpreet Bajwa) instead of the drawn ones
def palmload(n,s=.80):
    z=np.load('/home/claude/build/palm%s.npz'%n); p=z['p']*s; m=z['m']; u=z['u'].copy(); nn=z['n']; leaf=m>=2; u[m==2,1]=u[m==2,1]*2/3; u[m==3,1]=2/3+np.clip(u[m==3,1],0,.4995)*2/3; u[~leaf]*=np.array([1.,1/1.6]); u[m==0]*=np.array([1.,1.]); L=p[(m==2)&(p[:,1]>7)] if ((m==2)&(p[:,1]>7)).any() else p[leaf]
    c=(L.min(0)+L.max(0))/2; r=np.maximum((L.max(0)-L.min(0))/2,.1); q=(p-c)/r; d=np.linalg.norm(q,axis=1); e=q*r; e/=np.maximum(np.linalg.norm(e,axis=1,keepdims=True),1e-6); n2=np.where(leaf[:,None],nn*np.where((nn*(e+np.array([0,.6,0]))).sum(1,keepdims=True)<0,-1,1)*.75+e*.55+np.array([0,.35,0]),nn); n2/=np.maximum(np.linalg.norm(n2,axis=1,keepdims=True),1e-6)
    ao=np.where(leaf,np.clip(.22+.62*np.clip(d-.12,0,1)+.18*q[:,1],.12,1),np.clip(1.05-.75*np.clip((p[:,1]-c[1]+r[1]*1.2)/r[1],0,1),.2,1)); w=np.where(leaf,np.clip(d*.75,.1,1),.25*np.clip(p[:,1]/12,0,1)**2); print('palm',n,'crown',c.round(2),r.round(2),len(z['i']))
    return dict(p=p.astype('<f4'),n=n2.astype('<f4'),u=u.astype('<f4'),c=np.stack([leaf*1.,ao,w,np.ones(len(p))],1).astype('<f4'),i=z['i'][:,[0,2,1]].astype('<i4') if PFLIP else z['i'].astype('<i4'))
PFLIP=False
G['palm']=[palmload(0),palmload(1)]
# full detail CC0 trees turned into photographed twigs (tools/treecard.py)
RAWT={'treeA':'tA','treeB':'tB','treeC':'tC','pine':'tF'}
for k_,n_ in RAWT.items(): G[k_]=[{a:z[a] for a in 'pnuci'} for z in (np.load('/home/claude/build/tree/%s_%d.npz'%(n_,l)) for l in(0,1))]
TEXN={'treeA':'tA','treeB':'tB','treeC':'tC','pine':'tF','palm':'palm','linden':'tH','acer':'tG'}
# better broadleaf trees; their licence keeps them out of the public source, the game falls back to treeA / treeB there
NEW={'linden':'tH','acer':'tG'}
for k_,n_ in NEW.items(): G[k_]=[{a:z[a] for a in 'pnuci'} for z in (np.load('/home/claude/build/tree/%s_%d.npz'%(n_,l)) for l in(0,1))]
# IMPOSTORS: distant trees are two crossed photographs of the real mesh
IMPT=['treeA','treeB','treeC','palm','pine']
def impostors(IMPT,NAME):
    from embreex import rtcore_scene as rtcs; from embreex.mesh_construction import TriangleMesh
    S=512; out=np.zeros((2*S,5*S,4),np.uint8); od=np.zeros((2*S,5*S,3),np.uint8); od[...]=[128,128,255]; ext={}
    for t,k in enumerate(IMPT):
        T_='/home/claude/game/assets/tex/'; lv,ld=(cv2.imread(T_+TEXN[k]+'.png',-1)[...,[2,1,0,3]],cv2.imread(T_+TEXN[k]+'_d.png',-1)[...,2::-1]); lin_=(lv[...,:3]/255.)**2.2; H_,W_=lv.shape[:2]; bk_=(cv2.imread(T_+TEXN[k]+'_bark.jpg')[...,::-1]/255.)**2.2; bk_=list(bk_.mean((0,1))*.9)
        g=G[k][0]; p=g['p'].astype(float); I=g['i']; R_=np.abs(p[:,[0,2]]).max()*1.02; Y0=0.; Y1=p[:,1].max()*1.01; ext[k]=(R_,Y1)
        for vw in(0,1):
            d_=np.array([0,0,-1.]) if vw==0 else np.array([-1.,0,0]); rt=np.array([1.,0,0]) if vw==0 else np.array([0,0,-1.]); SS=3; n=S*SS; X,Y=np.meshgrid(((np.arange(n)+.5)/n*2-1)*R_,Y1-(np.arange(n)+.5)/n*(Y1-Y0)); O=(X.reshape(-1,1)*rt+Y.reshape(-1,1)*np.array([0,1.,0])-d_*30); sc=rtcs.EmbreeScene(); TriangleMesh(sc,p[I].astype(np.float32)); act=np.arange(len(O)); o=O.astype(np.float32).copy(); acc=np.zeros((len(O),7),np.float32)
            for it in range(14):
                r=sc.run(o[act],np.tile(d_.astype(np.float32),(len(act),1)),output=1); h=r['primID']; ok=h>=0; act=act[ok]; 
                if not len(act): break
                h=h[ok]; b=np.stack([1-r['u'][ok]-r['v'][ok],r['u'][ok],r['v'][ok]],1); tf=r['tfar'][ok]; tri=I[h]; at=lambda a:(a[tri]*b[...,None]).sum(1); uv=at(g['u']); c=at(g['c']); N=at(g['n']); leaf=c[:,0]>.5
                px=np.where(leaf,uv[:,0]*W_,0).astype(int)%W_; py=np.where(leaf,uv[:,1]*H_,0).astype(int)%H_; a=np.where(leaf,lv[py,px,3]/255.,1.); hit=a>.42; q=act[hit]; col=np.where(leaf[:,None],lin_[py,px],np.array(bk_)); dd=ld[py*ld.shape[0]//H_,px*ld.shape[1]//W_]/255.
                NN=N/np.maximum(np.linalg.norm(N,axis=1,keepdims=True),1e-6); acc[q,:3]=col[hit]; acc[q,3]=1; acc[q,4]=(NN@rt)[hit]*.55+np.where(leaf,dd[:,0]*2-1,0)[hit]*.45; acc[q,5]=NN[hit,1]*.55+np.where(leaf,dd[:,1]*2-1,0)[hit]*.45; acc[q,6]=(c[:,1]*np.where(leaf,dd[:,2]*.6+.4,1))[hit]
                g_=~hit; o[act[g_]]+=d_.astype(np.float32)*(tf[g_]+3e-3)[:,None]; act=act[g_]
                if not len(act): break
            im=acc.reshape(S,SS,S,SS,7).mean((1,3)); al=im[...,3:4]; im[...,:3]/=np.maximum(al,1e-3); im[...,4:]/=np.maximum(al,1e-3); w=(al[...,0]>.2).astype(np.float32); c=np.dstack([im[...,:3],im[...,4:]])
            for kk in(3,9,27,81): bl=cv2.blur(c[...,:4]*w[...,None],(kk,kk)); b2=cv2.blur(c[...,4:]*w[...,None],(kk,kk)); q=cv2.blur(w,(kk,kk)); f_=(w<.5)&(q>1e-3); v=np.dstack([bl,b2])/np.maximum(q,1e-3)[...,None]; c[f_]=v[f_]; w=np.where(f_,1,w)
            out[vw*S:(vw+1)*S,t*S:(t+1)*S,:3]=(np.clip(c[...,:3],0,1)**(1/2.2)*255+.5)[...,::-1]; out[vw*S:(vw+1)*S,t*S:(t+1)*S,3]=np.clip(al[...,0]*1.15,0,1)*255; od[vw*S:(vw+1)*S,t*S:(t+1)*S]=(np.clip(np.dstack([c[...,5],c[...,4]*.5+.5,c[...,3]*.5+.5]),0,1)*255+.5)[...]
    cv2.imwrite('/home/claude/game/assets/tex/%s.png'%NAME,out); cv2.imwrite('/home/claude/game/assets/tex/%s_d.png'%NAME,od); return ext
def cross(k,ext,IMPT):
    R_,Y1=ext[k]; t=IMPT.index(k); P=[];N=[];U=[];C=[];I=[]
    for vw in(0,1):
        rt=np.array([1.,0,0]) if vw==0 else np.array([0,0,-1.]); m=2
        for j in range(3):
            for i in range(m+1):
                f=i/m; y=[0,.45,1.][j]; P.append(rt*(f*2-1)*R_+np.array([0,y*Y1,0])); N.append(nz(rt*(f*2-1)*.9+np.array([0,[.05,.35,1.][j],0])+1e-4)); U.append((t/5+(.002+.996*f)/5,vw*.5+.5*(1-y)*.998)); C.append((1,[.55,.75,1.][j],.25*y,1))
        b=vw*3*(m+1)
        for j in range(2):
            for i in range(m): q=b+j*(m+1)+i; I+=[(q,q+1,q+m+2),(q,q+m+2,q+m+1)]
    pp=np.array(P,'<f4'); pl=(np.arange(len(pp))>=len(pp)//2)*1.; x=np.where(pl<.5,pp[:,0],-pp[:,2]); return dict(p=pp,n=np.array(N,'<f4'),u=np.array(U,'<f4'),c=np.array(C,'<f4'),i=np.array(I,'<i4'),w=np.stack([x,pl],1).astype('<f4'))
IMPN=['linden','acer','treeC','palm','pine']; EXT=impostors(IMPN,'trees_far2')
import os
if os.environ.get('OLD'): EXT.update(impostors(IMPT,'trees_far'))
else: EXT.update({k:(np.abs(G[k][0]['p'][:,[0,2]]).max()*1.02,G[k][0]['p'][:,1].max()*1.01) for k in('treeA','treeB')})
for k in IMPT: G[k].append(cross(k,EXT,IMPT))
for k in NEW: G[k].append(cross(k,EXT,IMPN))
O_='/home/claude/game/build_src/props%s'%os.environ.get('OUTN','_new'); f=open(O_+'.bin','wb'); man=[]
def wr(name,lod,g,w=None):
    p=g['p']; ii=g['i'][:,[0,2,1]]; w=np.zeros((len(p),2),'<f4') if w is None else w; man.append(dict(name=name,lod=lod,off=f.tell(),nv=len(p),ni=ii.size)); [f.write(np.ascontiguousarray(x).tobytes()) for x in(p,g['n'],g['u'],w.astype('<f4'),g['c'],ii.astype('<i4'))]
ONLY=os.environ.get('ONLY','linden,acer').split(',')
for k,v in G.items():
    if ONLY!=['all'] and k not in ONLY: continue
    for l,g in enumerate(v): wr(k,l,g,g.get('w')); print(k,l,len(g['i']))
if ONLY==['all']: exec(open('/home/claude/city/props.py').read())
f.close(); json.dump(man,open(O_+'.json','w'))
