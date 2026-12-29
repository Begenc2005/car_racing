# housebake.py [NAME...|tex|view] : real houses -> light model with tiled scans (near) + closed hull with its own photograph (far); all share one pair of picture stacks
import os; os.environ['OPENCV_IO_ENABLE_OPENEXR']='1'
import numpy as np,cv2,json,sys,os,re,math,glob
from embreex import rtcore_scene as rtcs; from embreex.mesh_construction import TriangleMesh
W='/home/claude/build/house2/'; OUT=W+'out/'; os.makedirs(OUT,exist_ok=True); nz=lambda v:v/np.maximum(np.linalg.norm(v,axis=-1,keepdims=True),1e-9)
# picture stack: name -> (house, colour, normal, roughness, gain, saturation)
LAY=[('tudorwall','tudor','Wall_Base_Color','House_Normal','House_Roughness'),('tudorroof','tudor','Roof_Base_Color','Roof_Normal',''),('brick','tudor','brick_wall_006_diff_2k.jpg','brick_wall_006_nor_gl_2k.exr',''),('greyplank','tudor','wood_planks_grey_diff_2k.jpg','wood_planks_grey_nor_gl_2k.exr','wood_planks_grey_rough_2k.jpg'),
 ('stucco','red','','TexturesCom_Stucco1_1024_normal.tif','TexturesCom_Stucco1_1024_roughness.tif'),('beam','red','AM109_008_EU_wood_color.jpg','',''),('paving','red','PavingStones46_col.jpg','PavingStones46_nrm.jpg','PavingStones46_rgh.jpg'),
 ('worn','farm','WoodPlanksWorn19_COL_VAR2_6K.jpg','WoodPlanksWorn19_NRM*','WoodPlanksWorn19_GLOSS_6K.jpg'),('rockwall','farm','Stone_rockWall_02_Base_Color_V4.jpg','Stone_rockWall_02_Nor*',''),('wood6','farm','AS2_wood_06.jpg','',''),
 ('stonewall','barn','T_StoneWall_01_Albedo.jpg','T_StoneWall_01_Normal*',''),('spruceb','barn','spruce_wood_varnished_albedo.jpg','*pruce*ormal*',''),('plank','barn','Diffuse.jpg','Normal*',''),
 ('trimw','shed','Trim_BaseColor-2048x2048.jpg','Trim_Normal_Open_Gl-2048x2048.jpg',''),('trims','shed','Trim_BaseColor-2048x2048.jpg.001','Trim_Normal_Open_Gl-2048x2048.jpg.001',''),('cremona','shed','Cremona_BaseColor-2048x2048.jpg','Cremona_Normal_Open_Gl-2048x2048.jpg',''),
 ('mudplank','half','weathered_brown_planks_diff_4k.jpg.001','weathered_brown_planks_nor_gl_4k.jpg.001','weathered_brown_planks_rough_4k.jpg.001'),('daub','half','concrete_wall_003_diff_4k.jpg.001','concrete_wall_003_nor_gl_4k.jpg.001',''),
 ('whitewood','cabin','Old_Used_Wood_White_Painted_Texture_Seamless_Diffuse.jpg','Old_Used_Wood_White_Painted_Texture_Seamless_Normal*',''),('oldbrick','cabin','rough_plaster_brick_diff_4k.jpg','rough_plaster_brick_n*',''),('shingle','cabin','RoofingTiles01_col.jpg','RoofingTiles01_n*','RoofingTiles01_rgh.jpg'),('concrete','cabin','Concrete_Base_03_Base_Color.jpg','Concrete_Base_03_N*',''),
 ('chmain','church','churchHmain_albedo.jpg','',''),('chadd','church','churchHadd_albedo.png','',''),('chw1','church','churchH_w1_albedo.jpg','',''),('chw2','church','churchH_w2_albedo.png','',''),('chtop','church','churchHtop_albedo.jpg','','')]
LN=[l[0] for l in LAY]
def rd(h,p,fl=1):
    if not p: return None
    g=sorted(glob.glob(W+'tex/'+h+'/'+p+'.png')) or sorted(glob.glob(W+h+'/'+p)) or sorted(glob.glob(W+'tex/'+h+'/'+p))
    if not g: return None
    os.environ['OPENCV_IO_ENABLE_OPENEXR']='1'; a=cv2.imdecode(np.fromfile(g[0],'u1'),fl)
    if a is None:
        try:
            from PIL import Image; import io; a=np.array(Image.open(g[0]).convert('RGB'))[...,::-1].copy()
        except Exception as e: print('cannot read',g[0],e); return None
    if a.dtype!=np.uint8: a=np.clip(a.astype('f4')*(255. if a.dtype!=np.uint16 else 1/257.),0,255).astype('u1')
    return a if a.ndim==3 else cv2.cvtColor(a,cv2.COLOR_GRAY2BGR)
if __name__=='__main__' and sys.argv[1]=='tex':
    S=2048; ims=[]
    for i,(n,h,c,nr,rg) in enumerate(LAY):
        a=rd(h,c); a=np.full((S,S,3),235,'u1') if a is None else cv2.resize(a,(S,S),interpolation=cv2.INTER_AREA); b=rd(h,nr); b=b[...,::-1].astype('f4') if b is not None else None; g=rd(h,rg); 
        if b is None:   # relief from the photograph itself
            L=cv2.GaussianBlur(a.astype('f4').mean(-1),(0,0),1.2)-cv2.GaussianBlur(a.astype('f4').mean(-1),(0,0),14); gx=cv2.Sobel(L,cv2.CV_32F,1,0,ksize=3); gy=cv2.Sobel(L,cv2.CV_32F,0,1,ksize=3); q=np.dstack([-gx*.012,gy*.012,np.ones_like(gx)]); q/=np.linalg.norm(q,axis=-1,keepdims=True); b=(q*.5+.5)*255; src='relief from picture'
        else: b=cv2.resize(b,(S,S),interpolation=cv2.INTER_AREA); src='normal'
        r=cv2.resize(g,(S,S),interpolation=cv2.INTER_AREA)[...,1].astype('f4') if g is not None else np.clip(205-.25*(a.astype('f4').mean(-1)-110),120,240)
        if 'GLOSS' in rg: r=255-r
        cv2.imwrite(OUT+'t%02d_a.png'%i,a); cv2.imwrite(OUT+'t%02d_n.png'%i,np.dstack([r,b[...,1],b[...,0]]).astype('u1')); q=cv2.resize(a,(250,250)); cv2.putText(q,'%d %s'%(i,n),(4,18),0,.55,(0,0,255),2); ims.append(q); print(i,n,src,'rough' if g is not None else '',((a/255.)**2.2).reshape(-1,3).mean(0)[::-1].round(3))
    while len(ims)%7: ims.append(np.zeros((250,250,3),'u1'))
    cv2.imwrite('/tmp/ht.jpg',np.vstack([np.hstack(ims[i:i+7]) for i in range(0,len(ims),7)]))
G_='stucco'
# material name -> layer, tint, uv factor, kind (0 wall 1 glass 2 metal)
CFG=dict(
 tudor=dict(yaw=0,s=.92,mats=[('Plaster Wall','tudorwall',(1,1,1),1,0),('Roof Tiles','tudorroof',(1.5,1.4,1.35),1,0),('Chimney','brick',(.6,.62,.7),1,0),('Planks','greyplank',(1.0,.95,.9),1,0),('Pipe',G_,(.16,.05,.03),1,0),('Iron',G_,(.05,.05,.055),1,2),('Glass',G_,(.02,.025,.03),1,1)]),
 red=dict(yaw=180,s=.95,mats=[('tasky',G_,(.30,.075,.032),1,0),('plech okapy|plechy',G_,(.14,.05,.028),1,2),('rost',G_,(.30,.075,.03),1,0),('stucco white|white plastic|plast$',G_,(.70,.69,.66),1,0),('stucco yellow',G_,(.62,.47,.24),1,0),('krov|^wood$','beam',(1.6,1.5,1.4),1,0),('marmolit',G_,(.20,.22,.18),1,0),('stone tiles|dlazba','paving',(.6,.6,.6),1,0),('floor','plank',(.4,.4,.4),1,0),('glass',G_,(.02,.025,.03),1,1),('iron|hlinik|prah',G_,(.35,.35,.36),1,2),('.',G_,(.03,.03,.03),1,0)]),
 farm=dict(yaw=0,s=.92,drop='^Material$',hullroof=('^roof$','shingle',(.85,.82,.80),.42),mats=[('ramy',G_,(.50,.50,.49),1,0),('sklo|glass',G_,(.02,.025,.03),1,1),('^stone$','paving',(.5,.48,.45),1,0),('prkna','worn',(.62,.62,.66),1,0),('stone wall','rockwall',(.62,.66,.74),1,0),('wood$|wood\\.','wood6',(.42,.52,.62),1,0),('stucco',G_,(.66,.64,.59),1,0),('^roof$',G_,(.045,.043,.042),1,0),('plech|parapet|madlo|stainless|prah',G_,(.10,.10,.10),1,2),('podlaha','plank',(.4,.4,.4),1,0),('.',G_,(.03,.03,.03),1,0)]),
 barn=dict(yaw=90,s=.9,drop='mosaz',mats=[('Stone Wall','stonewall',(1,.98,.95),1,0),('spruce','spruceb',(.50,.52,.60),1,0),('Plank','plank',(.40,.55,1.1),1,0),('sklo',G_,(.02,.025,.03),1,1),('ramy',G_,(.5,.5,.49),1,0),('^roof$',G_,(.050,.048,.047),1,0),('.',G_,(.08,.075,.07),1,2)]),
 shed=dict(yaw=0,s=.9,mats=[('Wood','trimw',(.62,.60,.58),1,0),('floor','cremona',(.75,.75,.75),1,0),('Stones','trims',(1.15,1.12,1.05),1,0)]),
 half=dict(yaw=0,s=1.0,drop='Ground',mats=[('Wood','mudplank',(1.1,1.05,1.0),1,0),('Wall','daub',(.80,.84,.92),1,0),('Straw','mudplank',(.8,.8,.8),1,0)]),
 cabin=dict(yaw=0,s=1.0,mats=[('Used Wood','whitewood',(.62,.63,.62),1,0),('Glass',G_,(.02,.025,.03),1,1),('Concrete','concrete',(.85,.83,.80),1,0),('Peeling','whitewood',(.75,.75,.73),1,0),('White Metal',G_,(.62,.62,.60),1,0),('iron',G_,(.10,.07,.05),1,2),('Brick','oldbrick',(1,1,1),1,0),('Roofing','shingle',(1.1,1.05,1.05),1,0),('.',G_,(.03,.03,.03),1,0)]),
 church=dict(yaw=-90,s=.62,mats=[('main','chmain',(1.45,1.45,1.45),1,0),('tadd','chadd',(1.4,1.4,1.4),1,0),('windows1','chw1',(1.3,1.3,1.3),1,0),('windows2','chw2',(1.3,1.3,1.3),1,0),('top','chtop',(1.5,1.6,1.6),1,0),('metal',G_,(.55,.40,.12),1,2)]))
def load(h,f):
    c=CFG[h]; z=np.load(W+h+'/'+f+'.npz'); info=json.load(open(W+h+'/mats.json')); t=z['t'][:,:,[0,2,1]]*np.array([1,1,-1.]); n=z['n'].astype('f4')[:,:,[0,2,1]]*np.array([1,1,-1.]); u=z['u'].copy(); m=z['m']
    if f=='hull': pass
    k=np.ones(len(t),bool)
    if 'drop' in c and f!='hull':
        bad=[i for i,d in enumerate(info) if re.search(c['drop'],d['name'])]; k=~np.isin(m,bad); t,n,u,m=t[k],n[k],u[k],m[k]
    HR=None
    if 'hullroof' in c and f=='lod0':     # thousands of slates: the closed hull takes their place, slates come as a photograph
        q_=c['hullroof']; bad=[i for i,d in enumerate(info) if re.search(q_[0],d['name'])]; k=~np.isin(m,bad); rf=t[~k]; t,n,u,m=t[k],n[k],u[k],m[k]; hz_=np.load(W+h+'/hull.npz'); ht=hz_['t'][:,:,[0,2,1]]*np.array([1,1,-1.]); hn=nz(np.cross(ht[:,1]-ht[:,0],ht[:,2]-ht[:,0]))*1.; hn*=np.sign((hn*(hz_['n'].astype('f4')[:,:,[0,2,1]]*np.array([1,1,-1.])).mean(1)).sum(1,keepdims=True)); from scipy.spatial import cKDTree
        d_=cKDTree(rf.mean(1)).query(ht.mean(1))[0]; w=(hn[:,1]>.35)&(d_<.45); HT=ht[w]+hn[w][:,None]*.02; HN=hn[w]; ax=nz(np.cross(np.array([[0,1.,0]]),HN)); up=np.cross(HN,ax); HU=np.stack([(HT*ax[:,None]).sum(-1),(HT*up[:,None]).sum(-1)],-1)*q_[3]; HR=(HT,np.repeat(HN[:,None],3,1),HU,q_)
    r=np.load(W+h+'/raw.npz')['t'][:,:,[0,2,1]]*np.array([1,1,-1.]) if f!='raw' else t; q=r.reshape(-1,3)
    if 'drop' in c: rm=np.load(W+h+'/raw.npz')['m']; bad=[i for i,d in enumerate(info) if re.search(c['drop'],d['name'])]; q=r[~np.isin(rm,bad)].reshape(-1,3) if f!='raw' else t.reshape(-1,3)
    lo,hi=q.min(0),q.max(0); ce=np.array([(lo[0]+hi[0])/2,max(lo[1],-.05),(lo[2]+hi[2])/2]); a=math.radians(c['yaw']); R=np.array([[math.cos(a),0,math.sin(a)],[0,1,0],[-math.sin(a),0,math.cos(a)]]); t=((t-ce)*c['s'])@R.T; n=n@R.T
    lay=np.zeros(len(t),int); tin=np.ones((len(t),3)); kd=np.zeros(len(t),int)
    if f!='hull':
        for i,d in enumerate(info):
            w=m==i
            if not w.any(): continue
            e=next((e for e in c['mats'] if re.search(e[0],d['name'])),None) or ('',G_,(.4,.4,.4),1,0); lay[w]=LN.index(e[1]); tin[w]=e[2]; kd[w]=e[4]; sc=np.array(d.get('map',[[1,1,1]])[0][:2],float)*e[3]; lc=np.array(d['map'][1][:2]) if 'map' in d else 0.
            if e[1]==G_:      # plain colour: grain laid over the face
                fn=nz(np.cross(t[w][:,1]-t[w][:,0],t[w][:,2]-t[w][:,0])); ax=np.abs(fn).argmax(1); p=t[w]; uv=np.where((ax==1)[:,None,None],p[...,[0,2]],np.where((ax==0)[:,None,None],p[...,[2,1]],p[...,[0,1]])); u[w]=uv*.8
            else: u[w]=u[w]*sc+lc
    if HR:
        a_=((HR[0]-ce)*c['s'])@R.T; t=np.concatenate([t,a_]); n=np.concatenate([n,HR[1]@R.T]); u=np.concatenate([u,HR[2]]); lay=np.r_[lay,np.full(len(a_),LN.index(HR[3][1]))]; tin=np.concatenate([tin,np.tile(HR[3][2],(len(a_),1))]); kd=np.r_[kd,np.zeros(len(a_),int)]
    return t,n,u,lay,tin,kd
def scene(t): sc=rtcs.EmbreeScene(); v=t.reshape(-1,3).astype('f4'); TriangleMesh(sc,v,np.arange(len(v)).reshape(-1,3).astype('i4')); return sc
_T={}
def layer(i):
    if i not in _T: _T[i]=((cv2.imread(OUT+'t%02d_a.png'%i)[...,::-1]/255.).astype('f4')**2.2,cv2.imread(OUT+'t%02d_n.png'%i)[...,::-1])
    return _T[i]
def shade_at(lay,uv,tin):
    c=np.zeros((len(lay),3),'f4'); nr=np.zeros((len(lay),3),'f4')
    for i in np.unique(lay): w=lay==i; a,b=layer(i); px=(uv[w,0]%1*2047.9).astype(int); py=((1-uv[w,1]%1)*2047.9).astype(int).clip(0,2047); c[w]=a[py,px]; nr[w]=b[py,px]/255.
    return c*tin,nr
def ao_of(sc,P,N,k=48,far=7.):
    rng=np.random.default_rng(1); out=np.zeros(len(P),'f4'); vis=np.zeros(len(P),'f4')
    for j in range(k):
        a=2*math.pi*((j*.618034+rng.random(len(P)))%1); r=math.sqrt((j+.5)/k); z=math.sqrt(1-r*r); T=nz(np.cross(N,np.where(np.abs(N[:,1:2])<.9,np.array([[0,1.,0]]),np.array([[1.,0,0]])))); B=np.cross(N,T); d=nz(T*(np.cos(a)*r)[:,None]+B*(np.sin(a)*r)[:,None]+N*z); h=sc.run((P+N*.012).astype('f4'),d.astype('f4'),output=1); tf=np.where(h['primID']>=0,h['tfar'],1e9); g=np.where(d[:,1]<-1e-3,(P[:,1]+.02)/-np.minimum(d[:,1],-1e-3),1e9); out+=np.clip(np.minimum(tf,1e9)/far,0,1)*np.where(g<tf,.45,1.); vis+=tf>60
    return out/k,vis/k
def view(names):
    sun=nz(np.array([.5,.62,.6])); rows=[]
    for h in names:
        row=[]; t,n,u,lay,tin,kd=load(h,'lod0'); sc=scene(t); hi=t.reshape(-1,3).max(0); R=np.abs(t.reshape(-1,3)).max(0); D=max(R[0],R[2])*2.6+hi[1]
        for az in(0,90,180,270):
            a=math.radians(az+28); e=np.array([math.sin(a)*D,hi[1]*.55,math.cos(a)*D]); tg=np.array([0,hi[1]*.42,0]); f=nz(tg-e); r=nz(np.cross(f,[0,1,0])); up=np.cross(r,f); WW,HH=460,345; X,Y=np.meshgrid(((np.arange(WW*2)+.5)/WW/2*2-1)*.44*WW/HH,(1-(np.arange(HH*2)+.5)/HH)*.44); d=nz(f+X.reshape(-1,1)*r+Y.reshape(-1,1)*up); o=np.tile(e,(len(d),1)); q=sc.run(o.astype('f4'),d.astype('f4'),output=1); g=q['primID']; ok=g>=0; col=np.tile(np.array([.40,.52,.72]),(len(d),1)); gr=(~ok)&(d[:,1]<0); col[gr]=[.09,.11,.05]; G=g[ok]; b=np.stack([1-q['u'][ok]-q['v'][ok],q['u'][ok],q['v'][ok]],1)[...,None]; uv=(u[G]*b).sum(1); c,_=shade_at(lay[G],uv,tin[G]); N=nz((n[G]*b).sum(1)); fl=(N*d[ok]).sum(1)>0; N[fl]*=-1; P=o[ok]+d[ok]*q['tfar'][ok][:,None]; sh=sc.run((P+N*.02).astype('f4'),np.tile(sun,(len(P),1)).astype('f4'),output=1)['primID']<0; col[ok]=c*((np.clip(N@sun,0,1)*sh*2.6)[:,None]*np.array([1.2,1.1,.95])+(.55+.35*N[:,1:2])*np.array([.6,.72,.95])); im=col.reshape(HH,2,WW,2,3).mean((1,3)); x=im*1.1; im=np.clip((x*(2.51*x+.03))/(x*(2.43*x+.59)+.14),0,1)**(1/2.2); im=(im*255).astype('u1')[...,::-1].copy(); cv2.putText(im,'%s %d %.1fx%.1fx%.1f'%(h,az,*(t.reshape(-1,3).max(0)-t.reshape(-1,3).min(0))[[0,2,1]]),(4,16),0,.45,(0,0,255),1); row.append(im)
        rows.append(np.hstack(row))
    cv2.imwrite('/tmp/hv.jpg',np.vstack(rows),[1,88])
if __name__=='__main__' and sys.argv[1]=='view': view(sys.argv[2:])
def bake(h,idx,FA,FN):
    t,n,u,lay,tin,kd=load(h,'lod0'); sc=scene(t); ce=t.mean(1); fn=nz(np.cross(t[:,1]-t[:,0],t[:,2]-t[:,0])); mn=n.mean(1); fl=(fn*mn).sum(1)<0; t[fl]=t[fl][:,::-1]; n[fl]=n[fl][:,::-1]; u[fl]=u[fl][:,::-1]; fn[fl]*=-1
    # rooms, cellars and everything nobody can see goes
    seen=np.zeros(len(t),bool)
    for w in((.34,.33,.33),(.8,.1,.1),(.1,.8,.1),(.1,.1,.8)):
        P=(t*np.array(w)[None,:,None]).sum(1); 
        for sg in(1,-1):
            q=~seen
            if q.any(): _,v=ao_of(sc,P[q],fn[q]*sg,40); seen[np.where(q)[0][v>.03]]=True
    a0=len(t); t,n,u,lay,tin,kd=t[seen],n[seen],u[seen],lay[seen],tin[seen],kd[seen]; P=t.reshape(-1,3); N=nz(n.reshape(-1,3)); key=np.round(np.concatenate([P*500,N*20],1)).astype(np.int64); _,ix,iv=np.unique(key,axis=0,return_index=True,return_inverse=True); ao=ao_of(sc,P[ix],N[ix],64)[0][iv.reshape(-1)]
    U2=np.stack([np.repeat(lay,3),np.repeat(kd,3)],1).astype('f4'); C=np.concatenate([np.repeat(tin,3,0),ao[:,None]],1).astype('f4'); U=u.reshape(-1,2)*np.array([1,-1])+np.array([0,1.])
    lo,hi=P.min(0),P.max(0)      # a plinth reaches into the slope
    if h!='farm':
        base=P[(P[:,1]<1.2)&(P[:,1]>-.2)]; b0=np.percentile(base,[.5,99.5],0)
    al=np.concatenate([P*400,N*40,U*800,U2*8,C*60],1); _,ix,iv=np.unique(np.round(al).astype(np.int64),axis=0,return_index=True,return_inverse=True); I=iv.reshape(-1,3); np.savez(OUT+h+'_0.npz',p=P[ix].astype('f4'),n=N[ix].astype('f4'),u=U[ix].astype('f4'),l=U2[ix],c=C[ix],i=I.astype('i4')); print(h,'near',a0,'->',len(t),'verts',len(ix),'size',(hi-lo).round(1),flush=True)
    # far: closed hull with its own photograph
    ht,hn,hu,_,_,_=load(h,'hull'); rt,rn,ru,rl,rti,rk=load(h,'lod0'); rs=scene(rt); S=1024; hf=nz(np.cross(ht[:,1]-ht[:,0],ht[:,2]-ht[:,0])); s_=np.sign((hf*hn.mean(1)).sum(1)); w=s_<0; ht[w]=ht[w][:,::-1]; hu[w]=hu[w][:,::-1]; hn[w]=hn[w][:,::-1]; hf[w]*=-1
    ow=np.full((S,S),-1,'i4'); PT=np.stack([hu[...,0]*S,(1-hu[...,1])*S],-1)
    for i in range(len(ht)): cv2.fillConvexPoly(ow,np.round(PT[i]*16).astype(np.int32),i,lineType=8,shift=4)
    yy,xx=np.where(ow>=0); T=ow[yy,xx]; p=np.stack([xx+.5,yy+.5],1); a,b,c=PT[T,0],PT[T,1],PT[T,2]; v0=b-a;v1=c-a;v2=p-a; den=v0[:,0]*v1[:,1]-v1[:,0]*v0[:,1]; den=np.where(np.abs(den)<1e-9,1e-9,den); w1=np.clip((v2[:,0]*v1[:,1]-v1[:,0]*v2[:,1])/den,0,1); w2=np.clip((v0[:,0]*v2[:,1]-v2[:,0]*v0[:,1])/den,0,1); w0=np.clip(1-w1-w2,0,1); W3=np.stack([w0,w1,w2],1); Q=(ht[T]*W3[...,None]).sum(1); QN=nz((hn[T]*W3[...,None]).sum(1)*.5+hf[T])
    best=np.full(len(Q),9.); col=np.zeros((len(Q),3)); on=QN.copy(); gl=np.zeros(len(Q)); got=np.zeros(len(Q),bool)
    for off in(.45,.12,1.0):
        q=~got; r=rs.run((Q[q]+QN[q]*off).astype('f4'),(-QN[q]).astype('f4'),output=1); g=r['primID']; ok=(g>=0)&(r['tfar']<off+.55); j=np.where(q)[0][ok]; g=g[ok]; bb=np.stack([1-r['u'][ok]-r['v'][ok],r['u'][ok],r['v'][ok]],1)[...,None]; cc,_=shade_at(rl[g],(ru[g]*bb).sum(1),rti[g]); nn=nz((rn[g]*bb).sum(1)); nn*=np.where((nn*QN[j]).sum(1,keepdims=True)<0,-1,1); col[j]=cc; on[j]=nz(nn+QN[j]*.3); gl[j]=rk[g]==1; got[j]=True
    aoh=ao_of(rs,Q+QN*.05,QN,40)[0]; A=np.zeros((S,S,4),'f4'); B=np.zeros((S,S,4),'f4'); M=np.zeros((S,S),'f4'); A[yy[got],xx[got]]=np.c_[col[got],gl[got]]; B[yy[got],xx[got]]=np.c_[on[got]*.5+.5,aoh[got]]; M[yy[got],xx[got]]=1
    for k in(3,3,5,9,17,33,65,129):
        m=cv2.blur(M,(k,k)); a_=cv2.blur(A*M[...,None],(k,k)); b_=cv2.blur(B*M[...,None],(k,k)); w=(M<.5)&(m>1e-4); A[w]=(a_/np.maximum(m,1e-4)[...,None])[w]; B[w]=(b_/np.maximum(m,1e-4)[...,None])[w]; M[w]=1
    FA[idx]=np.dstack([np.clip(A[...,:3],0,1)**(1/2.2)*255,A[...,3]*255]).astype('u1'); FN[idx]=np.clip(B*255,0,255).astype('u1'); P=ht.reshape(-1,3); N=np.repeat(hf,3,0); U=hu.reshape(-1,2)*np.array([1,-1])+np.array([0,1.]); al=np.round(np.concatenate([P*400,N*20,U*4000],1)).astype(np.int64); _,ix,iv=np.unique(al,axis=0,return_index=True,return_inverse=True); np.savez(OUT+h+'_1.npz',p=P[ix].astype('f4'),n=N[ix].astype('f4'),u=U[ix].astype('f4'),l=np.tile(np.array([[idx,9.]],'f4'),(len(ix),1)),c=np.ones((len(ix),4),'f4'),i=iv.reshape(-1,3).astype('i4')); print('  far',len(ht),'covered',round(float(got.mean()),2),flush=True); return [round(float(x),2) for x in (hi-lo)]+[round(float(x),2) for x in lo]
HN=['tudor','red','farm','barn','shed','half','cabin','church']
if __name__=='__main__' and sys.argv[1]=='bake':
    f_=OUT+'far.npz'; q=np.load(f_) if os.path.exists(f_) else None; FA=q['a'] if q is not None else np.zeros((8,1024,1024,4),'u1'); FN=q['n'] if q is not None else np.zeros((8,1024,1024,4),'u1'); sz=json.load(open(OUT+'size.json')) if os.path.exists(OUT+'size.json') else {}
    for h in (sys.argv[2:] or HN): sz[h]=bake(h,HN.index(h),FA,FN)
    np.savez(f_,a=FA,n=FN); json.dump(sz,open(OUT+'size.json','w')); L=[cv2.resize(FA[i][...,[2,1,0]],(400,400)) for i in range(8)]; cv2.imwrite('/tmp/hf.jpg',np.vstack([np.hstack(L[:4]),np.hstack(L[4:])])); print(sz)
