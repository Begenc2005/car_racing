# woodbake.py NAME... : a tree with every leaf modelled -> game tree. Every tuft of leaves gets its own two photographs taken from the real tree (nothing is repeated),
# thin twigs are in the pictures, limbs and trunk stay geometry; light inside the crown is worked out in five directions. Also four pictures of the whole tree for the distance.
import numpy as np,cv2,sys,json,re,glob,time,math
from scipy.spatial import cKDTree
from embreex import rtcore_scene as rtcs; from embreex.mesh_construction import TriangleMesh
import fast_simplification as fs
W='/home/claude/build/wood/'; CFG=json.load(open(W+'cfg.json')); A4=4096
def nz(v): return v/np.maximum(np.linalg.norm(v,axis=-1,keepdims=True),1e-9)
def scene(t):
    sc=rtcs.EmbreeScene(); v=t.reshape(-1,3).astype('f4'); TriangleMesh(sc,v,np.arange(len(v)).reshape(-1,3).astype('i4')); return sc
def tex(p,flag=1):
    f=sorted(glob.glob(W+p)); assert f,p; return cv2.imdecode(np.fromfile(f[0],'u1'),flag)
def run(name):
    T0=time.time(); c=CFG[name]; rng=np.random.default_rng(c.get('seed',3)); z=np.load(W+c['raw']+'/raw.npz'); t=z['t'][:,:,[0,2,1]]*np.array([1,1,-1],'f4'); u=z['u'].astype('f4'); mi=z['m'].astype('i2'); mats=[str(x) for x in z['mats']]
    drop=np.array([bool(re.search(c.get('drop','^none$'),m)) for m in mats])[mi]; t=t[~drop];u=u[~drop];mi=mi[~drop]
    isleaf=np.array([bool(re.search(c['leaf'],m)) for m in mats])[mi]; y0=c.get('y0',np.percentile(t[~isleaf][...,1],.02)); q=t[~isleaf].reshape(-1,3); q=q[(q[:,1]>y0+.1)&(q[:,1]<y0+1.2)]; ctr=np.array([np.median(q[:,0]),y0,np.median(q[:,2])],'f4'); top=t[...,1].max(); s=c['h']/(top-y0); t=(t-ctr)*np.float32(s)*np.array([c.get('slim',1.),1,c.get('slim',1.)],'f4'); print(name,'tris',len(t),'leaf',isleaf.sum(),'real height',round(float(top-y0),1),'scale',round(float(s),2),mats,flush=True)
    TX=[]
    for m in mats:
        r=next((v for k,v in c['mats'].items() if re.search(k,m)),None)
        if r is None: TX.append((np.full((1,1,3),.2),None)); continue
        a=(tex(r['tex'])[...,::-1]/255.)**2.2 if 'tex' in r else np.full((1,1,3),1.)
        g=a@np.array([.3,.6,.1]); a=(g[...,None]+(a-g[...,None])*r.get('sat',1))*np.array(r.get('tint',[1,1,1])); b=None
        if 'alpha' in r: b=tex(r['alpha'],-1 if r.get('ach') else 0); b=b[...,3] if r.get('ach') else b; b=cv2.resize(b,a.shape[1::-1]) if a.shape[0]>1 else b
        if a.shape[0]==1 and b is not None: a=np.broadcast_to(a,b.shape+(3,))
        TX.append((a.astype('f4'),b)); print('  ',m,a.shape,a.reshape(-1,3).mean(0).round(3) if b is None else a[b>110].mean(0).round(3))
    # thin wood goes into the pictures, thick wood stays
    bk=np.where(~isleaf)[0]; q=t[bk]; n=nz(np.cross(q[:,1]-q[:,0],q[:,2]-q[:,0])); sc=scene(q); ce=q.mean(1); th=np.full(len(q),9.)
    for sg in(-1,1): r=sc.run((ce+n*sg*1e-3).astype('f4'),(n*sg).astype('f4'),output=1); th=np.minimum(th,np.where(r['primID']>=0,r['tfar'],9.))
    e=np.linalg.norm(q[:,1]-q[:,0],axis=1); thin=np.zeros(len(t),bool); thin[bk]=(th<c.get('thin',.028))&(ce[:,1]>c.get('clear',1.0)); print('  wood',len(bk),'thin',thin.sum(),flush=True)
    # only the big limbs stay geometry, everything loose or small belongs to the pictures
    from scipy.sparse import coo_matrix; from scipy.sparse.csgraph import connected_components
    def comps(tt):
        k_=np.round(tt.reshape(-1,3)*2000).astype(np.int64); _,iv=np.unique(k_[:,0]*4000003**2+k_[:,1]*4000003+k_[:,2],return_inverse=True); iv=iv.reshape(-1,3); n_=iv.max()+1; a_=np.concatenate([iv[:,0],iv[:,1]]); b_=np.concatenate([iv[:,1],iv[:,2]]); return connected_components(coo_matrix((np.ones(len(a_),'i1'),(a_,b_)),shape=(n_,n_)),directed=False)[1][iv[:,0]]
    lab=comps(q); a3=np.linalg.norm(np.cross(q[:,1]-q[:,0],q[:,2]-q[:,0]),axis=1); A_=np.bincount(lab,a3); od=np.argsort(-A_); rank=np.empty(len(od),int); rank[od]=np.arange(len(od)); crank=np.full(len(t),999999); crank[bk]=rank[lab]
    hz_=np.array([np.ptp(q[lab==i][...,1]) for i in od[:c.get('limbs',70)]]); r9=np.array([np.percentile(np.linalg.norm(q[lab==i].mean(1)-np.array([0,0,0]),axis=1),5) for i in od[:4]]) if False else None
    for j,i in enumerate(od[:6]):      # a stem is a stem all over, whatever moss shell or root lies close to it
        w=lab==i; z_=q[w].mean(1)
        if hz_[j]>c['h']*.45 and np.median(th[w])>c.get('thin',.028)*1.2: thin[bk[w]]=False; print('  stem',j,'height',round(float(hz_[j]),1),'median',round(float(np.median(th[w])),3))
    thin|=(crank<999999)&(crank>=c.get('limbs',70)); print('  pieces',len(od),'heights',hz_[:8].round(1),flush=True)
    if 'leafscale' in c:
        li=np.where(isleaf)[0]; lab=comps(t[li]); n_=np.bincount(lab).astype('f4'); m_=np.stack([np.bincount(lab,t[li].mean(1)[:,j])/n_ for j in range(3)],1)[lab][:,None]; t[li]=((t[li]-m_)*c['leafscale']+m_).astype('f4'); print('  leaves',len(n_))
    F=isleaf|thin; lt=t[F]; lu=u[F]; lm=mi[F]; ll=isleaf[F]; lw=thin[F]; tt3=np.array(c.get('twig',[1,1,1]),'f4'); ar=np.linalg.norm(np.cross(lt[:,1]-lt[:,0],lt[:,2]-lt[:,0]),axis=1)/2; cen=lt.mean(1)
    # light inside the crown
    V=c.get('vox',.28); lo=cen.min(0)-V*2; N=np.ceil((cen.max(0)-lo)/V).astype(int)+3; g=np.zeros(N,'f4'); ij=((cen-lo)/V).astype(int); cov=np.array([1. if b is None else float((b>110).mean())*c.get('cov',1.) for a,b in TX])[lm]; np.add.at(g,(ij[:,0],ij[:,1],ij[:,2]),ar*cov); print('  leaf area',round(float((ar*cov).sum()),1),'m2',flush=True); g=g/V**3*.5*c.get('dens',1.)
    k=48; i=np.arange(k)+.5; ph=np.arccos(1-2*i/k); a_=np.pi*(1+5**.5)*i; D=np.stack([np.cos(a_)*np.sin(ph),np.cos(ph),np.sin(a_)*np.sin(ph)],1); X6=np.array([[1,0,0],[-1,0,0],[0,0,1],[0,0,-1],[0,1,0]],float); DD=np.concatenate([D,X6]); L6=nz(X6[:,None]+np.array([[0,.35,0],[.0,.0,.0],[.25,.1,.25],[-.25,.1,-.25]])[None]*(1.-np.abs(X6[:,None])))
    dirs=np.concatenate([D,L6.reshape(-1,3)])
    def light(P):
        out_v=[];out_a=[];out_b=[]
        for a in range(0,len(P),60000):
            p=P[a:a+60000]; T=np.zeros((len(p),len(dirs)),'f4')
            for st in np.arange(V*.7,9.,V*1.15):
                q=((p[:,None]+dirs[None]*st-lo)/V).astype(np.int32); ok=((q>=0)&(q<N)).all(-1); v=np.zeros(T.shape,'f4'); qq=q[ok]; v[ok]=g[qq[:,0],qq[:,1],qq[:,2]]; T+=v*V*1.15
            T=np.exp(-T); w=.30+.70*np.clip(D[:,1]*.5+.5,0,1)**1.5; w=w/w.sum(); out_a.append((T[:,:k]*w).sum(1)); out_b.append(nz((T[:,:k]*w)@D+1e-6)); out_v.append(T[:,k:].reshape(len(p),5,4).mean(2))
        return np.concatenate(out_a),np.concatenate(out_b),np.concatenate(out_v)
    p_=ar*np.where(ll,cov,0)+1e-12; sub=cen[rng.choice(len(cen),70000,p=p_/p_.sum())].astype('f4')
    A0=np.percentile(light(sub[:6000])[0],97.)
    def clusters(K):
        cv2.setRNGSeed(5); w=np.array([1,c.get('ysq',1.),1],'f4'); sb=sub*w; l0=cKDTree(sb[rng.choice(len(sb),K,replace=False)]).query(sb)[1].astype('i4').reshape(-1,1); _,lab,C=cv2.kmeans(sb,K,l0,(cv2.TERM_CRITERIA_EPS+cv2.TERM_CRITERIA_MAX_ITER,16,.01),1,cv2.KMEANS_USE_INITIAL_LABELS); own=np.concatenate([cKDTree(C).query(cen[a:a+400000]*w)[1] for a in range(0,len(cen),400000)]); od=np.argsort(own,kind='stable'); st=np.searchsorted(own[od],np.arange(K+1)); lab=lab[:,0]; out=[]
        mid=(sub.min(0)+sub.max(0))/2; org=np.array([0,mid[1]-(sub[:,1].max()-sub[:,1].min())*.40,0])
        for j in range(K):
            q=sub[lab==j]; sel=od[st[j]:st[j+1]]
            if len(q)<8 or not len(sel): continue
            m=q.mean(0); d=q-m; w_,v_=np.linalg.eigh(d.T@d/len(q)); n=nz(v_[:,0]+rng.normal(0,c.get('tilt',.18),3)); o=nz(m-org); n=n if n@(o+np.array([0,.4,0]))>0 else -n; up=v_[:,2]-(v_[:,2]@n)*n; up=nz(up); up=up if up[1]>0 else -up; ri=np.cross(up,n); vv=(lt[sel].reshape(-1,3)-m); ww=np.repeat(cov[sel],3)
            ex=[(np.percentile(vv@a,1.),np.percentile(vv@a,99.)) for a in(ri,up,n)]; out.append(dict(m=m,ax=np.stack([ri,up,n]),ex=ex,sel=sel))
        return out
    cards=[]; LV=[]
    for lod,K in enumerate((c['k0'],c['k1'])):
        cl=clusters(K); a=len(cards)
        for q in cl:
            R,U_,N_=q['ax']; ex=q['ex']
            for ax,e2 in((np.stack([R,U_,N_]),ex),(np.stack([-N_,U_,R]),[(-ex[2][1],-ex[2][0]),ex[1],ex[0]])):
                w=[max(b-a_,.10) for a_,b in e2]; cards.append(dict(lod=lod,ax=ax,o=q['m']+sum(ax[i]*(e2[i][0]+e2[i][1])/2 for i in range(3)),w=w,sel=q['sel']))
        LV.append((a,len(cards))); print('  lod',lod,'tufts',len(cl),'cards',len(cards)-a,'size',np.mean([[x for x in y['w']] for y in cards[a:]],0).round(2),flush=True)
    # pack: equal detail per metre, second level coarser
    def pack(d):
        rr=[(int(max(q['w'][1]*d*(1 if q['lod']==0 else c.get('d1',.42)),12))+4,int(max(q['w'][0]*d*(1 if q['lod']==0 else c.get('d1',.42)),12))+4,i) for i,q in enumerate(cards)]; rr.sort(reverse=True); x=y=h=0; pos={}
        for hh,ww,i in rr:
            if x+ww>A4: x=0; y+=h; h=0
            if y+hh>A4 or ww>A4: return None
            pos[i]=(x,y,ww,hh); x+=ww; h=max(h,hh)
        return pos
    a,b=10.,900.
    for _ in range(26):
        m=(a+b)/2
        if pack(m): a=m
        else: b=m
    pos=pack(a); print('  detail',round(a),'px/m',flush=True)
    at=np.zeros((A4,A4,4),'f4'); an=np.zeros((A4,A4,3),'f4'); an[...,:2]=.5; an[...,2]=.7
    def shoot(sel,ax,o,w,h,ex,ey,ez,SS,sc=None,tt=None,layers=14):   # parallel light rays along -axis 2; colour, coverage, normal, depth
        n=w*SS; m=h*SS
        if sc is None: tt=((lt[sel]-o)@ax.T.astype('f4')); sc=scene(tt)
        X,Y=np.meshgrid(((np.arange(n)+.5)/n*2-1)*ex,(1-(np.arange(m)+.5)/m*2)*ey); O=np.stack([X.ravel(),Y.ravel(),np.full(n*m,ez+.05)],1).astype('f4'); acc=np.zeros((n*m,8),'f4'); act=np.arange(n*m)
        for it in range(layers):
            r=sc.run(O[act],np.tile(np.array([0,0,-1.],'f4'),(len(act),1)),output=1); hh=r['primID']; ok=hh>=0; act=act[ok]
            if not len(act): break
            hh=hh[ok]; bu=np.stack([1-r['u'][ok]-r['v'][ok],r['u'][ok],r['v'][ok]],1); tf=r['tfar'][ok]; G=sel[hh]; uv=(lu[G]*bu[...,None]).sum(1); cc=np.zeros((len(hh),3),'f4'); hit=np.ones(len(hh),bool); mm=lm[G]
            for i_ in np.unique(mm):
                yv=mm==i_; tx,ta=TX[i_]; H_,W_=tx.shape[:2]; px=np.clip((uv[yv,0]%1*W_).astype(int),0,W_-1); py=np.clip(((1-uv[yv,1]%1)*H_).astype(int),0,H_-1); cc[yv]=tx[py,px]*np.where(lw[G][yv,None],tt3,1.)
                if ta is not None: hit[yv]=ta[py,px]>c.get('cut',110)
            e1=tt[hh,1]-tt[hh,0]; e2=tt[hh,2]-tt[hh,0]; nn=nz(np.cross(e1,e2)); nn*=np.where(nn[:,2:]<0,-1,1); wv=act[hit]; acc[wv,:3]=cc[hit]; acc[wv,3]=1; acc[wv,4:6]=nn[hit,:2]; acc[wv,6]=(O[act,2]-tf)[hit]; acc[wv,7]=ll[G][hit]; O[act[~hit],2]-=(tf[~hit]+1.5e-3); act=act[~hit]
            if not len(act): break
        im=acc.reshape(h,SS,w,SS,8); a_=im[...,3:4]; s_=np.maximum(a_.sum((1,3)),1e-6); r=(im*a_).sum((1,3))/s_; r[...,3]=a_.mean((1,3))[...,0]; return r
    def fill(col,cv):
        w=(cv>.25).astype('f4'); col=col.copy()
        for kk in(3,9,27,81):
            bl=np.dstack([cv2.blur(col[...,j:j+3]*w[...,None],(kk,kk)) for j in range(0,col.shape[2],3)]); qq=cv2.blur(w,(kk,kk)); f_=(w<.5)&(qq>1e-3); col[f_]=(bl/np.maximum(qq,1e-3)[...,None])[f_]; w=np.where(f_,1,w)
        col[w<.5]=col[w>.5].mean(0) if (w>.5).any() else .3; return col
    for ci,q in enumerate(cards):
        x,y,w,h=pos[ci]; w-=4;h-=4; r=shoot(q['sel'],q['ax'],q['o'],w,h,q['w'][0]/2,q['w'][1]/2,q['w'][2]/2+.3,3 if q['lod']==0 else 4)
        P=q['o']+((np.arange(w)+.5)/w*2-1)[None,:,None]*q['w'][0]/2*q['ax'][0]+(1-(np.arange(h)+.5)/h*2)[:,None,None]*q['w'][1]/2*q['ax'][1]+r[...,6:7]*q['ax'][2]; st=4; ps=P[st//2::st,st//2::st]; ao=np.clip(light(ps.reshape(-1,3))[0]/A0,0,1).reshape(ps.shape[:2]).astype('f4'); ao=cv2.resize(ao,(w,h),interpolation=cv2.INTER_LINEAR); dep=np.clip((q['w'][2]/2-r[...,6])/max(q['w'][2],.05),0,1)
        cc=fill(np.dstack([r[...,:3],r[...,4:6]*.5+.5,np.clip(ao*(1-.35*dep),0,1)]).astype('f4'),r[...,3]); B=cv2.copyMakeBorder(np.dstack([cc[...,:3],np.clip(r[...,3]*c.get('acov',1.2),0,1)]).astype('f4'),2,2,2,2,cv2.BORDER_CONSTANT); B[...,:3]=cv2.copyMakeBorder(cc[...,:3],2,2,2,2,cv2.BORDER_REPLICATE); at[y:y+h+4,x:x+w+4]=B; an[y:y+h+4,x:x+w+4]=cv2.copyMakeBorder(cc[...,3:6],2,2,2,2,cv2.BORDER_REPLICATE); q['ao']=float((cc[...,5]*r[...,3]).sum()/max(r[...,3].sum(),1e-3))
        if ci%300==0: print('   card',ci,round(time.time()-T0),'s',flush=True)
    O=W+'out/'; e8=lambda a:(np.clip(a,0,1)*255+.5).astype('u1'); cv2.imwrite(O+name+'.png',np.dstack([e8(np.clip(at[...,2::-1],0,1)**(1/2.2)),e8(at[...,3])]),[cv2.IMWRITE_PNG_COMPRESSION,3]); cv2.imwrite(O+name+'_d.png',cv2.resize(e8(an[...,::-1]),(2048,2048),interpolation=cv2.INTER_AREA),[cv2.IMWRITE_PNG_COMPRESSION,3])
    # wood: weld, simplify
    def weld(q): k_=np.round(q.reshape(-1,3)*2000).astype(np.int64); _,ix,iv=np.unique(k_[:,0]*4000003**2+k_[:,1]*4000003+k_[:,2],return_index=True,return_inverse=True); WV=q.reshape(-1,3)[ix]; WI=iv.reshape(-1,3); return WV,WI[(WI[:,0]!=WI[:,1])&(WI[:,1]!=WI[:,2])&(WI[:,0]!=WI[:,2])]
    for lod in(0,1):
        a,b=LV[lod]; P=[];U=[];Nm=[];I=[];Wd=[]
        for ci in range(a,b):
            q=cards[ci]; x,y,w,h=pos[ci]; o=len(P)
            for sy in(-1,1):
                for sx in(-1,1): P.append(q['o']+q['ax'][0]*sx*q['w'][0]/2+q['ax'][1]*sy*q['w'][1]/2); U.append(((x+2+(w-4)*(sx*.5+.5))/A4,(y+2+(h-4)*(.5-sy*.5))/A4)); Nm.append(q['ax'][2]); Wd.append(.55+.45*(sy>0))
            I+=[(o,o+1,o+3),(o,o+3,o+2)]
        P=np.array(P); CN=np.array(Nm); Wd=np.array(Wd); ao,bn,vi=light(P); cao,cbn,cvi=light(P.reshape(-1,4,3).mean(1)); ao=np.clip((ao*.5+np.repeat(cao,4)*.5)/A0,0,1); bn=nz(bn+np.repeat(cbn,4,0)); vi=vi*.5+np.repeat(cvi,4,0)*.5; CN=CN*np.where((CN*bn).sum(1,keepdims=True)<0,-1,1); sp=(P.reshape(-1,4,3)-P.reshape(-1,4,3).mean(1,keepdims=True)).reshape(-1,3); Nn=nz(bn*.8+CN*.5+nz(sp)*.35); mid=(P.min(0)+P.max(0))/2; rr=np.linalg.norm((P-mid)/((P.max(0)-P.min(0))/2),axis=1)
        leaf=dict(p=P,n=Nn,u=np.array(U),c=np.stack([np.ones(len(P)),ao,Wd*np.clip(.3+.7*rr,0,1),np.ones(len(P))],1),v=vi,i=np.array(I))
        tg=c['wood'][lod]; WV,WI=weld(t[~isleaf&~thin&(crank<(c.get('limbs',70) if lod==0 else c.get('limbs1',14)))]); bv,bi=fs.simplify(WV.astype('f4'),WI.astype('i4'),target_count=tg,agg=4 if lod==0 else 2) if len(WI)>tg else (WV,WI); fn=np.cross(bv[bi[:,1]]-bv[bi[:,0]],bv[bi[:,2]]-bv[bi[:,0]]); vn=np.zeros_like(bv,dtype='f8'); [np.add.at(vn,bi[:,j],fn) for j in range(3)]; vn=nz(vn); ba,_,bvv=light(bv+vn*.05); r3=np.linalg.norm(bv[:,[0,2]],axis=1); bark=dict(p=bv,n=vn,u=np.stack([np.arctan2(bv[:,2],bv[:,0])/6.283,bv[:,1]],1),c=np.stack([np.zeros(len(bv)),np.clip(ba/A0,.12,1),np.clip(r3*.22,0,.6)*(bv[:,1]>2),np.ones(len(bv))],1),v=bvv,i=bi)
        m={k_:np.concatenate([bark[k_],leaf[k_]]) for k_ in('p','n','u','c','v')}; m['i']=np.concatenate([bark['i'],leaf['i']+len(bark['p'])]); np.savez(O+name+'_%d.npz'%lod,**{k_:v.astype('f4' if k_!='i' else 'i4') for k_,v in m.items()}); print('  LOD',lod,'tris',len(m['i']),'wood',len(bi),flush=True)
    P=cen[ll]; l2,h2=np.percentile(P,1,0),np.percentile(P,99,0)
    # four pictures of the whole tree
    WQ=t[~isleaf&~thin]; lt=np.concatenate([lt,WQ]).astype('f4'); lu=np.concatenate([lu,u[~isleaf&~thin]]); lm=np.concatenate([lm,mi[~isleaf&~thin]]); ll=np.concatenate([ll,np.zeros(len(WQ),bool)]); lw=np.concatenate([lw,np.zeros(len(WQ),bool)]); R=float(np.abs(lt[...,[0,2]]).max())*1.01; H=float(c['h'])*1.02; S=max(H,R*4); al=np.arange(len(lt))
    for v in range(4):
        a=v*math.pi/2+.4; ax=np.array([[math.cos(a),0,-math.sin(a)],[0,1,0],[math.sin(a),0,math.cos(a)]]); o=np.array([0,S/2,0]); r=shoot(al,ax,o,256,512,S/4,S/2,R+1,3,layers=20); P_=o+((np.arange(256)+.5)/256*2-1)[None,:,None]*S/4*ax[0]+(1-(np.arange(512)+.5)/512*2)[:,None,None]*S/2*ax[1]+r[...,6:7]*ax[2]; m=r[...,3]>.02; A=np.zeros((512,256),'f4');VV=np.zeros((512,256,5),'f4'); aa,_,vv=light(P_[m]); A[m]=np.clip(aa/A0,0,1); VV[m]=vv
        # five directions seen from this side: right left up front back
        w5=np.zeros((512,256,5),'f4'); B6=np.concatenate([X6,[[0,-1,0]]])
        for j,d in enumerate((ax[0],-ax[0],ax[1],ax[2],-ax[2])):
            w=np.maximum(X6@d,0)**2; w5[...,j]=(VV*w).sum(-1)/w.sum()
        full=fill(np.dstack([r[...,:3],r[...,4:6]*.5+.5,A,w5,np.zeros((512,256,1))]).astype('f4'),r[...,3]); np.savez_compressed(O+name+'_far%d.npz'%v,c=full[...,:3],a=r[...,3],n=full[...,3:5],ao=full[...,5],v=full[...,6:11],S=S)
    json.dump(dict(crown=[float((l2[1]+h2[1])/2),float(max(h2[0]-l2[0],h2[2]-l2[2])/2),float((h2[1]-l2[1])/2)],S=S,R=R),open(O+name+'.json','w')); print('  done',round(time.time()-T0),'s',open(O+name+'.json').read(),flush=True)
for n in sys.argv[1:]: run(n)
