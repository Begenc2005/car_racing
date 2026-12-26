# treecard.py : a full detail tree (every leaf modelled) -> light game tree made of photographed twigs, with real self shading
import numpy as np,cv2,math,sys,json,os,re
from scipy.spatial import cKDTree
from embreex import rtcore_scene as rtcs; from embreex.mesh_construction import TriangleMesh
W='/home/claude/build/tree/'
CFG=json.load(open(W+'cfg.json'))
def nz(v): return v/np.maximum(np.linalg.norm(v,axis=-1,keepdims=True),1e-9)
def run(name):
    c=CFG[name]; rng=np.random.default_rng(c.get('seed',3)); z=np.load(W+name+'/raw.npz'); L=z['leaf']; t=z['t'][L][:,:,[0,2,1]]*np.array([1,1,-1.]); u=z['u'][L]; n0=z['n'][L][:,:,[0,2,1]]*np.array([1,1,-1.])
    B=[np.load(W+name+'/bark%d.npz'%k) for k in(0,1)]; b0=B[0]['t'][:,:,[0,2,1]]*np.array([1,1,-1.]); y0=b0[...,1].min() if 'y0' not in c else c['y0']; root=b0.reshape(-1,3); root=root[root[:,1]<y0+.25]; root=b0.reshape(-1,3); root=root[np.abs(root[:,1]-y0)<.8]; ctr=np.array([np.median(root[:,0]),y0,np.median(root[:,2])]); print("trunk at",ctr); top=max(t[...,1].max(),b0[...,1].max()); lf_=c.get('lift',0.); s=c['h']/(top-y0+lf_)
    def f(p):
        q=(p-ctr); x=np.clip(q[...,1]/c.get('lh',.9),0,1); q=q+np.array([0,1.,0])*(lf_*x*x*(3-2*x))[...,None]; return q*s
    t=f(t).astype('f4'); mm=z['m'][L] if 'mats' in c else None
    if mm is not None:
        TX={}
        for k,(pat,q) in enumerate(c['mats'].items()):
            for i,nm in enumerate(z['mats']):
                if re.search(pat,str(nm)) and i not in TX:
                    if 'rgb' in q: TX[i]=(np.array(q['rgb'],float)[None,None]*np.array(q.get('tint',[1,1,1]))*(cv2.imread(W+q['mul'],0)[...,None]/128. if 'mul' in q else 1.),None)
                    else: a_=cv2.imread(W+q['tex'],1); b_=cv2.imread(W+q['alpha'],0) if q.get('alpha') else None; TX[i]=((a_[...,::-1]/255.)**2.2*np.array(q.get('tint',[1,1,1])),None if b_ is None else cv2.resize(b_,a_.shape[1::-1]))
        print('materials',{str(z['mats'][i]):TX[i][0].shape for i in TX})
    lf=cv2.imread(W+c['leaf'],1); al=cv2.imread(W+c['alpha'],0) if c.get('alpha') else None
    if al is not None: al=cv2.resize(al,lf.shape[1::-1])
    lin=(lf[...,::-1]/255.)**2.2*np.array(c.get('tint',[1,1,1])); H_,W_=lf.shape[:2]
    cen=t.mean(1); ar=np.linalg.norm(np.cross(t[:,1]-t[:,0],t[:,2]-t[:,0]),axis=1)/2; print(name,'scale',round(s,3),'leaf tris',len(t),'area',round(ar.sum(),1),cen.min(0).round(2),cen.max(0).round(2))
    # density grid for the light inside the crown
    V=.30; lo=cen.min(0)-V*2; N=np.ceil((cen.max(0)-lo)/V).astype(int)+3; g=np.zeros(N,'f4'); ij=((cen-lo)/V).astype(int); np.add.at(g,(ij[:,0],ij[:,1],ij[:,2]),ar); 
    af=1. if al is None else (al>110).mean()*1.6; g=g/V**3*.5*af*c.get('dens',1.); g=cv2.GaussianBlur(g.reshape(N[0],-1),(1,3),0).reshape(N) if False else g
    k=64; i=np.arange(k)+.5; ph=np.arccos(1-2*i/k); th=np.pi*(1+5**.5)*i; D=np.stack([np.cos(th)*np.sin(ph),np.cos(ph),np.sin(th)*np.sin(ph)],1)
    def light(P):
        T=np.zeros((len(P),k),'f4')
        for st in np.arange(.2,9.,V):
            q=((P[:,None]+D[None]*st-lo)/V).astype(int); ok=((q>=0)&(q<N)).all(-1); v=np.zeros(T.shape,'f4'); qq=q[ok]; v[ok]=g[qq[:,0],qq[:,1],qq[:,2]]; T+=v*V
        T=np.exp(-T); w=.30+.70*np.clip(D[:,1]*.5+.5,0,1)**1.5; w=w/w.sum(); return (T*w).sum(1),nz((T*w)@D+1e-6)
    p=ar/ar.sum(); sub=cen[rng.choice(len(cen),min(90000,len(cen)*3),p=p)].astype('f4')
    def clusters(K):
        cv2.setRNGSeed(5); l0=cKDTree(sub[rng.choice(len(sub),K,replace=False)]).query(sub)[1].astype('i4').reshape(-1,1); _,lab,C=cv2.kmeans(sub,K,l0,(cv2.TERM_CRITERIA_EPS+cv2.TERM_CRITERIA_MAX_ITER,14,.01),1,cv2.KMEANS_USE_INITIAL_LABELS); tr=cKDTree(C); lab=lab[:,0]; out=[]
        mid=(sub.min(0)+sub.max(0))/2; org=np.array([0,mid[1]-(sub[:,1].max()-sub[:,1].min())*.45,0])
        for j in range(K):
            q=sub[lab==j]
            if len(q)<c.get('minpts',6): continue
            m=q.mean(0)
            if m[1]<c.get('ymin',0): continue
            d=q-m; w_,v_=np.linalg.eigh(d.T@d/len(q)); n=v_[:,0]; o=nz(m-org); n=n if n@(o+np.array([0,.4,0]))>0 else -n; up=nz(o-(o@n)*n) if abs(o@n)<.97 else nz(v_[:,2]); ri=np.cross(up,n)
            e=lambda a:np.percentile(np.abs(d@a),96)+.05
            out.append(dict(m=m,n=n,up=up,ri=ri,eu=e(up),er=e(ri),en=e(n),cnt=len(q),j=j))
        return out,tr
    CL,tr=clusters(c['k0']); own=np.concatenate([tr.query(cen[a:a+200000])[1] for a in range(0,len(cen),200000)]); print('clusters',len(CL),'size',np.mean([q['eu'] for q in CL]).round(2),np.mean([q['er'] for q in CL]).round(2),np.mean([q['en'] for q in CL]).round(2))
    # photograph 16 typical twigs
    S=512; SS=3; G=4; at=np.zeros((S*G,S*G,4),'f4'); an=np.zeros((S*G,S*G,3),'f4'); cnt=np.array([q['cnt'] for q in CL]); med=np.percentile(cnt,70); pick=sorted(range(len(CL)),key=lambda a:abs(cnt[a]-med))[:80]; pick=list(rng.choice(pick,16,replace=False))
    for ti,a in enumerate(pick):
        q=CL[a]; sel=np.where((own==q['j']))[0]; tt=t[sel]; uu=u[sel]; M=np.stack([q['ri'],q['up'],q['n']],1); loc=(tt-q['m'])@M; mq=mm[sel] if mm is not None else None; sc=rtcs.EmbreeScene(); lv=loc.reshape(-1,3).astype('f4'); TriangleMesh(sc,lv,np.arange(len(lv)).reshape(-1,3).astype('i4')); n=S*SS; ex,ey=q['er']*1.04,q['eu']*1.04
        X,Y=np.meshgrid(((np.arange(n)+.5)/n*2-1)*ex,(1-(np.arange(n)+.5)/n*2)*ey); o=np.stack([X.ravel(),Y.ravel(),np.full(n*n,3.)],1).astype('f4'); acc=np.zeros((n*n,7),'f4'); act=np.arange(n*n); dr=np.array([0,0,-1.],'f4')
        for it in range(10):
            r=sc.run(o[act],np.tile(dr,(len(act),1)),output=1); h=r['primID']; ok=h>=0; act=act[ok]
            if not len(act): break
            h=h[ok]; b=np.stack([1-r['u'][ok]-r['v'][ok],r['u'][ok],r['v'][ok]],1); tf=r['tfar'][ok]; uv=(uu[h]*b[...,None]).sum(1); px=np.clip((uv[:,0]%1*W_).astype(int),0,W_-1); py=np.clip(((1-uv[:,1]%1)*H_).astype(int),0,H_-1); hit=np.ones(len(h),bool) if al is None else al[py,px]>110
            cc=None
            if mq is not None:
                cc=np.zeros((len(h),3)); hit=np.ones(len(h),bool)
                for i,(tx,ta) in TX.items():
                    y=mq[h]==i
                    if not y.any(): continue
                    hh,ww=tx.shape[:2]; ax=np.clip((uv[y,0]%1*ww).astype(int),0,ww-1); ay=np.clip(((1-uv[y,1]%1)*hh).astype(int),0,hh-1); cc[y]=tx[ay,ax]
                    if ta is not None: hit[y]=ta[ay,ax]>110
            e1=loc[h,1]-loc[h,0]; e2=loc[h,2]-loc[h,0]; nn=nz(np.cross(e1,e2)); nn*=np.where(nn[:,2:]<0,-1,1); zz=o[act,2]-tf; dep=np.clip((q['en']-zz)/(2*q['en']),0,1); w=act[hit]; acc[w,:3]=lin[py,px][hit] if cc is None else cc[hit]; acc[w,3]=1; acc[w,4:6]=nn[hit,:2]; acc[w,6]=1-.55*dep[hit]
            o[act[~hit],2]-=(tf[~hit]+2e-3); act=act[~hit]
            if not len(act): break
        im=acc.reshape(S,SS,S,SS,7).mean((1,3)); a_=im[...,3:4].copy(); im/=np.maximum(a_,1e-3); im[...,3:4]=a_; w=(a_[...,0]>.25).astype('f4'); col=im[...,[0,1,2,4,5,6]].astype('f4')
        for kk in(3,9,27,81,241):
            bl=np.dstack([cv2.blur(col[...,:3]*w[...,None],(kk,kk)),cv2.blur(col[...,3:]*w[...,None],(kk,kk))]); qq=cv2.blur(w,(kk,kk)); f_=(w<.5)&(qq>1e-3); col[f_]=(bl/np.maximum(qq,1e-3)[...,None])[f_]; w=np.where(f_,1,w)
        x,y=ti%G*S,ti//G*S; at[y:y+S,x:x+S,:3]=col[...,:3]; at[y:y+S,x:x+S,3]=np.clip(a_[...,0]*c.get('acov',1.15),0,1)*np.pad(np.ones((S-8,S-8)),4); an[y:y+S,x:x+S]=np.dstack([col[...,3]*.5+.5,col[...,4]*.5+.5,col[...,5]])
    O='/home/claude/game/assets/tex/'; cv2.imwrite(O+c['out']+'.png',np.dstack([(np.clip(at[...,2::-1],0,1)**(1/2.2)*255+.5),at[...,3]*255]).astype('u1')); cv2.imwrite(O+c['out']+'_d.png',(np.clip(an[...,::-1],0,1)*255+.5).astype('u1'))
    print('coverage',(at[...,3]>.45).mean().round(3))
    res=[]; print('ground',y0)
    for lod,(K,grow) in enumerate(((c['k0'],c.get('g0',1.22)),(c['k1'],1.22))):
        cl=CL if lod==0 else clusters(K)[0]; P=[];U=[];I=[];CN=[];Wd=[]
        for q in cl:
            two=[(q['n'],q['ri'],q['up'],q['er'],q['eu']),(q['ri'],-q['n'],q['up'],max(q['en'],q['er']*.55),q['eu'])]
            for n,ri,up,er,eu in two:
                ti=rng.integers(16); fl=rng.choice([-1,1]); a_=rng.normal(0,.16); r2=ri*math.cos(a_)+up*math.sin(a_); u2=up*math.cos(a_)-ri*math.sin(a_); b=len(P); off=q['m']+n*rng.normal(0,.05); m_=2/S
                for sy in(-1,1):
                    for sx in(-1,1): P.append(off+r2*sx*er*grow+u2*sy*eu*grow); U.append(((ti%G+(.5+sx*fl*(.5-m_)))/G,(ti//G+(.5-sy*(.5-m_)))/G)); CN.append(n); Wd.append(.35+.65*(sy>0))
                I+=[(b,b+1,b+3),(b,b+3,b+2)]
        P=np.array(P); CN=np.array(CN); Wd=np.array(Wd); ao,bn=light(P); cao,cbn=light(P.reshape(-1,4,3).mean(1)); ao=ao*.6+np.repeat(cao,4)*.4; bn=nz(bn+np.repeat(cbn,4,0)); CN=CN*np.where((CN*bn).sum(1,keepdims=True)<0,-1,1); Nn=nz(bn*.85+CN*.45); A0=np.percentile(ao,99.); ao=np.clip(ao/A0,.04,1)**c.get('aopow',.8); sp=(P.reshape(-1,4,3)-P.reshape(-1,4,3).mean(1,keepdims=True)).reshape(-1,3); sp=nz(sp); CN=nz(CN+sp*.75); mid=(P.min(0)+P.max(0))/2; rr=np.linalg.norm((P-mid)/((P.max(0)-P.min(0))/2),axis=1)
        leaf=dict(p=P,n=Nn,u=np.array(U),c=np.stack([np.ones(len(P)),ao,Wd*np.clip(.3+.7*rr,0,1),np.ones(len(P))],1),i=np.array(I))
        q=B[lod]
        if lod==0 and c.get('fork'):   # clean stem below the fork, modelled limbs above
            y_=f(q['t'][:,:,[0,2,1]]*np.array([1,1,-1.])); e_=np.linalg.norm(y_-np.roll(y_,1,1),axis=2).max(1); k_=(y_[...,1].min(1)>c['fork'])&(e_<.9); q={a:np.concatenate([B[1][a],B[0][a][k_]]) for a in('t','u','n')}
        bt=f(q['t'][:,:,[0,2,1]]*np.array([1,1,-1.])); bn_=q['n'][:,:,[0,2,1]]*np.array([1,1,-1.]); pp=bt.reshape(-1,3); ba,_=light(pp); ba=np.clip(ba/A0,.10,1)**.8; ub=(q['u'].reshape(-1,2)*np.array([1,-1])+np.array([0,1]))*np.array(c.get('barkuv',[1,1]))*np.array([1,1/1.6]); r3=np.linalg.norm(pp[:,[0,2]],axis=1)
        key=np.round(np.concatenate([pp*400,bn_.reshape(-1,3)*4,ub*200],1)).astype('i8'); _,ix,inv=np.unique(key,axis=0,return_index=True,return_inverse=True); inv=inv.reshape(-1)
        bark=dict(p=pp[ix],n=nz(bn_.reshape(-1,3)[ix]),u=ub[ix],c=np.stack([np.zeros(len(ix)),ba[ix],np.clip(r3[ix]*.25,0,.6)*(pp[ix,1]>2),np.ones(len(ix))],1),i=inv.reshape(-1,3))
        m={k_:np.concatenate([bark[k_],leaf[k_]]) for k_ in('p','n','u','c')}; m['i']=np.concatenate([bark['i'],leaf['i']+len(bark['p'])]); res.append(m); np.savez(W+c['out']+'_%d.npz'%lod,**{k_:v.astype('f4' if k_!='i' else 'i4') for k_,v in m.items()}); print('LOD',lod,len(m['i']),'leaf',len(leaf['i']),'card area',round(sum(4*q['er']*q['eu'] for q in cl)*grow**2*2))
    P=res[0]['p'][res[0]['c'][:,0]>.5]; lo_,hi_=np.percentile(P,1,0),np.percentile(P,99,0); json.dump(dict(crown=[float((lo_[1]+hi_[1])/2),float(max(hi_[0]-lo_[0],hi_[2]-lo_[2])/2),float((hi_[1]-lo_[1])/2)]),open(W+c['out']+'.json','w')); print(open(W+c['out']+'.json').read())
    bk=cv2.imread(W+c['bark']).astype('f4'); 
    if c.get('barkao'): bk*=(cv2.imread(W+c['barkao'])[...,:1]/255.)**1.2
    cv2.imwrite(O+c['out']+'_bark.jpg',cv2.resize(np.clip(bk*c.get('barkgain',1),0,255).astype('u1'),(1024,1024),interpolation=cv2.INTER_AREA),[1,92])
for n in sys.argv[1:]: run(n)
