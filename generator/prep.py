import numpy as np,pickle,json,cv2,sys,time
from embreex import rtcore_scene as rtcs
from embreex.mesh_construction import TriangleMesh
t0=time.time(); C='/home/claude/city/'; G='/home/claude/game/'
S=pickle.load(open(C+'stage2.pkl','rb')); M=S['M']; keys=list(M); TOD=['day','golden','overcast','dusk','night']
lin=lambda c:np.where(c<=.04045,c/12.92,((c+.055)/1.055)**2.4)
def avg(p):
    im=cv2.imread(p,cv2.IMREAD_UNCHANGED)[...,:3][...,::-1]; return lin(cv2.resize(im,(64,64),interpolation=cv2.INTER_AREA)/255.).reshape(-1,3).mean(0)
AL=np.array([avg(G+'build_src/arr/arch_alb_%02d.png'%i) for i in range(28)]+[[.9]*3]*8); FL=np.array([avg(G+'build_src/arr/fac_alb_%02d.png'%i) for i in range(8)])
kinds=['arch0','arch1','glass0','glass1','road','terrain','fac']; occ={'arch0','glass0','road','terrain','fac'}
V=[];I=[];alb=[];emi=[];qk=[];qp=[];qn=[];off={};n=0;order=[]
for k in keys:
    if k[0] not in kinds: continue
    g=M[k]; p=g['p'].astype(np.float32); nr=g['n'].astype(np.float32); nr/=np.maximum(np.linalg.norm(nr,axis=1,keepdims=True),1e-6); i=g['i']; c=g['c']
    cen=np.zeros_like(p); cnt=np.zeros(len(p)); tc=p[i].mean(1)
    for q in range(3): np.add.at(cen,i[:,q],tc); np.add.at(cnt,i[:,q],1)
    d=cen/np.maximum(cnt,1)[:,None]-p; l=np.linalg.norm(d,axis=1,keepdims=True); d*=np.minimum(.22,.25*l)/np.maximum(l,1e-6)
    order.append((k,n,len(p))); qp.append(p); qn.append(nr); qk.append(d.astype(np.float32))
    if k[0] in occ:
        I.append(i+n)
        if k[0]=='arch0': L=np.clip(np.round(g['w'][i[:,0],0]).astype(int),0,35); cc=c[i][:,:,:3].mean(1); a=AL[L]*cc; e=np.where((L>27)[:,None],cc*7.,0)
        elif k[0]=='glass0':
            st=np.round(c[i[:,0],1]*255); a=np.full((len(i),3),.07); w=np.where(st>=60,.50,np.where(st>=40,.07,.10)); e=w[:,None]*np.where((st>=40)&(st<60),1,0)[:,None]*np.array([.95,.95,1.])+w[:,None]*np.where((st>=40)&(st<60),0,1)[:,None]*np.array([1.,.78,.52])
        elif k[0]=='road': a=np.full((len(i),3),.075); e=np.zeros((len(i),3))
        elif k[0]=='fac': L=np.clip(np.round(g['w'][i[:,0],0]).astype(int),0,7); a=FL[L]; e=np.full((len(i),3),.05)
        else: r=c[i][:,:,:3].mean(1); a=np.array([.10,.12,.055])*(1-r[:,:1])+np.array([.17,.15,.12])*r[:,:1]; e=np.zeros((len(i),3))
        alb.append(a); emi.append(e)
    n+=len(p)
P=np.concatenate(qp);N=np.concatenate(qn);D=np.concatenate(qk)
q=np.round(np.column_stack([P*16,N*4])).astype(np.int64); q-=q.min(0); m=q.max(0)+1; h=np.zeros(len(q),np.int64)
for j in range(6): h=h*m[j]+q[:,j]
_,ix,inv=np.unique(h,return_index=True,return_inverse=True); inv=inv.ravel(); nq=len(ix)
Do=np.zeros((nq,3)); np.add.at(Do,inv,D); Do/=np.bincount(inv,minlength=nq)[:,None]; Pq=(P[ix]+Do).astype(np.float32); Nq=N[ix].astype(np.float32)
S_BIS=S['BIS']; print('verts',len(P),'unique',nq,'%.0fs'%(time.time()-t0))
nt=sum(map(len,I)); pas=[np.zeros(nt,np.float32)]; vmap=[inv.astype(np.uint32)]; Vs=[P]
# trees as semi transparent occluders
pj=json.load(open(G+'build_src/props.json')); pb=open(G+'build_src/props.bin','rb').read(); pjn=json.load(open(G+'build_src/props_new.json')); pbn=open(G+'build_src/props_new.bin','rb').read(); inst=json.load(open(G+'data/instances.json'))['inst']; nv=len(P)
for t,a in(('treeA',(.10,.15,.045)),('treeB',(.10,.15,.045)),('treeC',(.10,.15,.045)),('palm',(.10,.13,.05)),('pine',(.05,.09,.035))):
    pj_,pb_,t_=(pj,pb,t) if t not in('treeA','treeB') else (pjn,pbn,{'treeA':'linden','treeB':'acer'}[t]); e=[x for x in pj_ if x['name']==t_ and x['lod']==1][0]; o=e['off']; b=np.frombuffer(pb_,np.float32,e['nv']*3,o).reshape(-1,3); ii=np.frombuffer(pb_,np.int32,e['ni'],o+e['nv']*56).reshape(-1,3); L=np.array([x[:5] for x in inst[t]]); c,s=np.cos(L[:,3]),np.sin(L[:,3])
    X=np.stack([b[None,:,0]*c[:,None]+b[None,:,2]*s[:,None],np.broadcast_to(b[None,:,1],(len(L),len(b))),-b[None,:,0]*s[:,None]+b[None,:,2]*c[:,None]],-1)*L[:,4][:,None,None]+L[:,None,:3]
    T=(ii[None]+np.arange(len(L))[:,None,None]*len(b)).reshape(-1,3)+nv; Vs.append(X.reshape(-1,3).astype(np.float32)); I.append(T); nv+=len(L)*len(b); vmap.append(np.full(len(L)*len(b),0xffffffff,np.uint32)); alb.append(np.tile(a,(len(T),1))); emi.append(np.zeros((len(T),3))); pas.append(np.full(len(T),.48,np.float32)); print(t,len(L),len(T))
# FRONTS: town house fronts, lit through a coarse per-instance grid
BM=json.load(open('/home/claude/bistro/meta.json')); BD=pickle.load(open('/home/claude/bistro/modl.pkl','rb')); fo=[]; gP=[];gN=[]; ng=0; nv0=len(P)
FM=[]
for m in BM:
    q=BD[m['name']]['l2']; t=cv2.cvtColor(cv2.imread('/home/claude/bistro/out/%s_t0.png'%m['name'],-1),cv2.COLOR_BGRA2RGBA); t=cv2.resize(t,(64,64),interpolation=cv2.INTER_AREA)/255.; uc=q['uv'][q['I']].mean(1); px=t[np.clip((uc[:,1]*64).astype(int),0,63),np.clip((uc[:,0]*64).astype(int),0,63)]; mask=np.clip((px[:,3]-.5)*2,0,1); cc=lin(px[:,:3]); y=q['p'][q['I']].mean(1)[:,1]
    FM.append((q['p'],q['I'],cc*(1-.3*mask[:,None]),mask[:,None]*np.where(y<4.4,1.1,.30)[:,None]*(cc+.08)*np.array([1.,.74,.45])))
for b in json.load(open(G+'data/fronts.json')):
    k,ox,oy,oz,sx,sz,r,tl,tr,sd,ti=b[:11]; vs=b[11] if len(b)>11 else 1.; m=BM[k]; w,H=m['w'],m['H']; gx,gy=m['g']; zg=np.array(m['zg']); S_=np.array([sx,0,sz]); N_=np.cross(S_,[0,1,0]); O_=np.array([ox,oy,oz])
    def tow(p): u=np.clip(p[:,0]/w,0,1); x=p[:,0]*r+p[:,2]*(tr*u-tl*(1-u)); return O_+x[:,None]*S_+p[:,1:2]*np.array([0,vs,0])+p[:,2:3]*N_
    X,Y=np.meshgrid(np.linspace(0,w,gx),np.linspace(0,H,gy)); X=np.clip(X,.35,w-.35); Y=np.clip(Y,.5,None); gp=tow(np.column_stack([X.ravel(),Y.ravel(),zg.ravel()])); fo.append(nv0+ng)
    gP+=[gp]*3; gN+=[np.tile(N_,(len(gp),1)),np.tile([0,1.,0],(len(gp),1)),np.tile([0,-1.,0],(len(gp),1))]
    p,i_,a,e=FM[k]; V_=tow(p); gi_=np.clip(np.round(p[:,0]/w*(gx-1)),0,gx-1).astype(int)+gx*np.clip(np.round(p[:,1]/H*(gy-1)),0,gy-1).astype(int); Vs.append(V_.astype(np.float32)); I.append(i_+nv); nv+=len(p); vmap.append((nq+ng+gi_).astype(np.uint32)); alb.append(a); emi.append(e); pas.append(np.zeros(len(i_),np.float32)); ng+=3*gx*gy
Pq=np.concatenate([Pq]+gP).astype(np.float32); Nq=np.concatenate([Nq]+gN).astype(np.float32); inv=np.concatenate([inv,nq+np.arange(ng)]); nq+=ng; print('fronts',len(fo),'grid',ng)
V=np.concatenate(Vs).astype(np.float32); I=np.concatenate(I).astype(np.uint32)
# ground heights
RES=4096;W=1100.; xs=((np.arange(RES)+.5)/RES*2*W-W).astype(np.float32); X_,Z_=np.meshgrid(xs,xs)
def cast(ks,y0=150.):
    s=rtcs.EmbreeScene(); TriangleMesh(s,np.concatenate([M[k]['p'][M[k]['i']] for k in keys if k[0] in ks]).astype(np.float32)); out=np.empty(RES*RES,np.float32)
    for a in range(0,RES*RES,1<<20):
        o=np.column_stack([X_.ravel()[a:a+(1<<20)],np.full(min(1<<20,RES*RES-a),y0),Z_.ravel()[a:a+(1<<20)]]).astype(np.float32); hh=s.run(o,np.tile(np.array([[0,-1,0]],np.float32),(len(o),1)),query='DISTANCE'); out[a:a+(1<<20)]=np.where(hh>1e30,-99,y0-hh)
    return out.reshape(RES,RES)
hr=cast({'road'}); hw=cast({'COLW'}); ht=cast({'terrain','COLG'}); h=np.maximum(np.maximum(hr,hw),ht); tun=(hr>-50)&(ht>hr+3.5); h[tun]=hr[tun]
bm=np.zeros((RES,RES),np.uint8)
for fp in S['footprints']:
    q=np.asarray(fp[0],float)
    cv2.fillPoly(bm,[np.round((q[:,:2]+W)/(2*W)*RES).astype(np.int32)],1)
near=cv2.dilate(((hr>-50)|(hw>-50)).astype(np.uint8),cv2.getStructuringElement(cv2.MORPH_ELLIPSE,(121,121))); inner=cv2.erode(bm,np.ones((3,3),np.uint8)); mask=(near>0)&(inner==0)&(h>-50)
ea=np.concatenate(emi).astype(np.float32); tc_=V[I].mean(1); ix_=np.clip(((tc_[:,0]+W)/(2*W)*RES).astype(int),0,RES-1); iz_=np.clip(((tc_[:,2]+W)/(2*W)*RES).astype(int),0,RES-1); on_=(ea.max(1)>3.)&((ht[iz_,ix_]>tc_[:,1]+.8)|((tc_[:,2]<-880)&(np.abs(tc_[:,0])<262)&(tc_[:,1]>47))); ea[on_]*=-1.; print('ALWAYS on lights',int(on_.sum()))
print('ground texels',mask.sum()/1e6,'M tunnel',tun.sum(),'%.0fs'%(time.time()-t0))
gi=np.flatnonzero(mask); Pg=np.column_stack([X_.ravel()[gi],h.ravel()[gi]+.05,Z_.ravel()[gi]]).astype(np.float32)
hb=np.where(h>-50,h,0); PR=1024; h1=cv2.resize(hb,(PR,PR),interpolation=cv2.INTER_NEAREST); m1=cv2.resize(mask.astype(np.uint8),(PR,PR),interpolation=cv2.INTER_NEAREST)>0; b1=cv2.resize(bm,(PR,PR),interpolation=cv2.INTER_NEAREST)>0; m1&=~b1; xp=((np.arange(PR)+.5)/PR*2*W-W); XP,ZP=np.meshgrid(xp,xp); pi=np.flatnonzero(m1); Pp=np.column_stack([XP.ravel()[pi],h1.ravel()[pi]+.8,ZP.ravel()[pi]]).astype(np.float32)
tr=json.load(open(G+'data/tracks.json')); pts=[]
for k,v in tr.items():
    c=np.array(v['c']).reshape(-1,3)
    for j in range(0,len(c),3):
        p=c[j]
        if all((p[0]-q[0])**2+(p[2]-q[2])**2+(3*(p[1]-q[1]))**2>26**2 for q in pts): pts.append(p)
Pr=np.array(pts,np.float32)+np.array([0,1.3,0],np.float32); print('probes',len(Pp),'refl',len(Pr))
sky=[]; P_=dict(day=(214.3,48.,(1,.955,.88),3.1,1.,0.),golden=(218.5,11.,(1,.74,.5),2.7,.78,0.),overcast=(212.5,42.,(.9,.95,1),.55,.8,.12),dusk=(217.4,9.,(1,.66,.56),.5,.42,.75),night=(130.,42.,(.55,.68,1),.16,1.5,1.)); sun=[];nf=[]
for t in TOD:
    im=cv2.imread(G+'assets/hdri/sky_%s.hdr'%t,-1)[...,::-1]; lum=im.max(-1,keepdims=True); im=im*np.minimum(1,20./np.maximum(lum,1e-6)); im=cv2.resize(im,(512,256),interpolation=cv2.INTER_AREA); az,el,c,e,se,ni=P_[t]; sky.append((im*se).astype(np.float32)); a,b=np.radians(az),np.radians(el); sun.append([np.sin(a)*np.cos(b),np.sin(b),-np.cos(a)*np.cos(b)]+[float(q)**1.0*e for q in lin(np.array(c))]); nf.append(ni)
Lm=np.array([l[:4] for l in json.load(open(G+'data/instances.json'))['lamps']],np.float32); print('lamps',len(Lm),'before',len(S['lamps']))
with open('in.bin','wb') as f:
    np.array([len(V),len(I),nq,len(Pg),len(Pp),len(Pr),len(Lm)],np.int32).tofile(f); V.tofile(f); I.tofile(f); np.concatenate(vmap).tofile(f); np.concatenate(alb).astype(np.float32).tofile(f); ea.tofile(f); np.concatenate(pas).tofile(f); Pq.tofile(f); Nq.tofile(f); Pg.tofile(f); Pp.tofile(f); Pr.tofile(f); Lm.tofile(f); np.array(sky,np.float32).tofile(f); np.array(sun,np.float32).tofile(f); np.array(nf,np.float32).tofile(f)
pickle.dump(dict(inv=inv,order=order,gi=gi,pi=pi,h=hb,Pr=Pr,mask=mask,bm=bm,fronts=fo),open('meta.pkl','wb')); print('done %.0fs'%(time.time()-t0),len(V),len(I))
