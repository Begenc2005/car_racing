# every tree, rock and bush of the highlands: 64 m cells for the near models, 256 m cells for the distant pictures
import numpy as np,json,pickle,cv2,os
from scipy.ndimage import gaussian_filter
n=4096; rdf=lambda f:np.fromfile('out/%s.bin'%f,np.float32).reshape(n,n); h=rdf('land'); rd=rdf('rd'); dens=rdf('dens'); fld=rdf('fld'); kind=np.load('out/kind.npy'); moist=np.load('out/moist.npy'); rock=np.load('out/rock.npy'); scree=np.load('out/scree.npy')
gy,gx=np.gradient(h,2.); sl=np.hypot(gx,gy); del gy,gx
rng=np.random.default_rng(4)
def noise(s,seed): r=np.random.default_rng(seed); m=int(8192/s)+3; q=cv2.GaussianBlur(r.standard_normal((m,m)).astype(np.float32),(3,3),.7)*2.2; return lambda x,z:cv2.remap(q,((x+4096)/s).astype(np.float32).reshape(1,-1) if False else ((x+4096)/s).astype(np.float32)[:,None][:0] if len(x)==0 else np.array_split(((x+4096)/s).astype(np.float32)[:,None],1)[0],((z+4096)/s).astype(np.float32)[:,None],cv2.INTER_CUBIC)[:,0] if len(x)<32000 else np.concatenate([cv2.remap(q,((x[i:i+30000]+4096)/s).astype(np.float32)[:,None],((z[i:i+30000]+4096)/s).astype(np.float32)[:,None],cv2.INTER_CUBIC)[:,0] for i in range(0,len(x),30000)])
def at(a,x,z): i=np.clip(((x+4096)/2).astype(int),0,n-1); j=np.clip(((z+4096)/2).astype(int),0,n-1); return a[j,i]
def grid(s,box=None):
    m=int(8192/s); X,Z=np.meshgrid(np.arange(m),np.arange(m)); x=(X.ravel()+rng.random(m*m)*.9+.05)*s-4096; z=(Z.ravel()+rng.random(m*m)*.9+.05)*s-4096; return x,z
ss=lambda a,b,x:(lambda t:t*t*(3-2*t))(np.clip((x-a)/(b-a),0,1))
OUT=[]; nA=noise(330,1); nB=noise(150,2); nC=noise(60,3); nD=noise(500,4)
def put(k,x,z,s): OUT.append(np.column_stack([np.broadcast_to(k,len(x)),x,z,s]).astype(np.float64))
# --- woods
x,z=grid(5.9); d=at(dens,x,z); m=rng.random(len(x))<ss(.12,.62,d)*.97; x,z,d=x[m],z[m],d[m]; hh=at(h,x,z); a=nA(x,z); b=nB(x,z); c=nD(x,z); w=at(moist,x,z); r=rng.random(len(x)); r2=rng.random(len(x))
con=ss(70,300,hh+a*90+c*70); k=np.where(r<con,np.where(r2<.62,0,1),np.where(b>.55,3,2)); k=np.where((r>=con)&(rng.random(len(x))<.10),3,k); dry=(w<.42)&(hh<260)&(c>.2); k=np.where(dry&(r2<.55),7,k); k=np.where((hh<55)&(c<-.5)&(r2<.35),4,k); 
s=np.exp(rng.normal(0,.17,len(x)))*(.62+.46*ss(.15,.75,d)); s*=np.where(k<=1,np.where(hh>700,.72,1.12),1.0); young=rng.random(len(x))<.13; s=np.where(young&(k<=1),s*.45,s); put(k,x,z,np.clip(s,.28,1.6)); print('woods',len(x),np.bincount(k))
# --- lone trees and bushes in the open, rows along the parcels
x,z=grid(23.); d=at(dens,x,z); R=at(rd,x,z); hh=at(h,x,z); S=at(sl,x,z); ok=(d<.12)&(R>7)&(hh>4.5)&(S<.7)&(at(fld,x,z)<.05)&(at(rock,x,z)<.3)&(hh<900); lake=(np.hypot((x+980)/800,(z+130)/440)<1.25)&(hh<29.0); p=np.where(hh<60,.34,.26)*(.4+1.6*ss(-.3,1.,nB(x,z))); m=ok&~lake&(rng.random(len(x))<p); x,z,hh=x[m],z[m],hh[m]; r=rng.random(len(x)); k=np.where(hh>330,np.where(r<.7,0,1),np.where(r<.42,2,np.where(r<.62,3,np.where(r<.80,4,7)))); k=np.where((hh<30)&(r>.85),6,k); put(k,x,z,np.clip(np.exp(rng.normal(0,.2,len(x)))*.95,.5,1.5)); print('lone',len(x))
f8=(fld>.35).astype(np.uint8); edge=(cv2.dilate(f8,np.ones((5,5),np.uint8))>0)&(f8==0); x,z=grid(8.5); m=at(edge,x,z)&(at(rd,x,z)>7)&(at(h,x,z)>28.8)&(nC(x,z)+nB(x,z)*.8>-.45); x,z=x[m],z[m]; b=nB(x+900,z); k=np.where(b>.45,5,np.where(b<-.55,4,np.where(rng.random(len(x))<.6,2,3))); put(k,x,z,np.clip(np.exp(rng.normal(0,.15,len(x)))*np.where(k==5,1.05,.8),.5,1.4)); print('hedge',len(x))
# --- avenues: rows of old trees along some valley roads
R=pickle.load(open('out/roads.pkl','rb'))['X']
def row(e,a,b,k,step,off,sc=1.):
    q=R[e]; p=q['p']; t=np.gradient(p,axis=0); t/=np.linalg.norm(t,axis=1,keepdims=True); L=np.r_[0,np.cumsum(np.linalg.norm(np.diff(p,axis=0),axis=1))]; s_=np.arange(a*L[-1],b*L[-1],step); c=np.column_stack([np.interp(s_,L,p[:,i]) for i in(0,1)]); d=np.column_stack([np.interp(s_,L,t[:,i]) for i in(0,1)]); st=np.interp(s_,L,(q['st']>0).astype(float)); hw=q['hw']
    for sd in(-1,1): P=c+np.column_stack([-d[:,1],d[:,0]])*sd*(hw+off)+rng.normal(0,.25,(len(c),2)); m=(st<.01)&(at(rd,P[:,0],P[:,1])>off-1.6)&(at(sl,P[:,0],P[:,1])<.45)&(rng.random(len(c))<.93); put(k,P[m,0],P[m,1],np.exp(rng.normal(0,.08,m.sum()))*sc)
row('h1',.30,.62,2,15.,5.2,1.1); row('l4',.12,.42,2,14.,4.6); row('r1',.35,.8,5,9.,4.0,.95); row('w3',.40,.75,3,15.,5.); row('h2a',.55,.95,6,17.,5.5,1.1); row('l1',.1,.45,3,14.,4.8); row('w1',.05,.30,5,10.,4.2)
if os.path.exists('out/houses.npy'):
    Q=np.load('out/houses.npy'); 
    for q in Q:
        for i in range(rng.integers(2,6)): a_=rng.uniform(0,2*np.pi); r_=rng.uniform(9,17); x_,z_=q[1]+np.cos(a_)*r_,q[3]+np.sin(a_)*r_; ok=at(rd,np.array([x_]),np.array([z_]))[0]>3.4; ok and put(int(rng.choice([2,3,4,5,5,2])),np.array([x_]),np.array([z_]),np.array([rng.uniform(.5,.85)]))
# --- rocks: fallen blocks on scree and below cliffs, single boulders in meadows and woods
def rocks(step,prob,smin,smax,far):
    x,z=grid(step); D=at(rd,x,z); m=(D>4.2)&(D<far)&(at(h,x,z)>.4)&(at(fld,x,z)<.05); x,z=x[m],z[m]; p=prob(x,z); m=rng.random(len(x))<p; x,z=x[m],z[m]; r=rng.random(len(x)); k=np.choose((r*7).astype(int),[8,9,10,11,12,13,14]); mo=at(moist,x,z); k=np.where((mo<.45)&(k>=12),8+(k-12),k); s=smin*(smax/smin)**(rng.random(len(x))**1.9); D=at(rd,x,z); s=np.minimum(s,np.maximum((D-2.2)/1.6,.3)); put(k,x,z,s); print('rocks',step,len(x))
rocks(3.6,lambda x,z:.50*ss(.10,.5,at(scree,x,z))*(.35+ss(-.4,.8,nC(x,z)))+.012,.22,1.5,170.)
rocks(9.,lambda x,z:.55*ss(.1,.5,at(scree,x,z))*(.4+ss(-.2,1,nB(x,z)))+.40*ss(.05,.4,at(rock,x,z))*ss(1.1,.7,at(sl,x,z)),.7,3.2,600.)
rocks(17.,lambda x,z:.34*ss(-.3,.9,nB(x,z)+nC(x,z)*.6)*(at(sl,x,z)<.8),.35,2.0,420.)
x,z=grid(26.); m=(at(dens,x,z)>.45)&(at(rd,x,z)<160)&(at(rd,x,z)>4)&(rng.random(len(x))<.55)&(at(sl,x,z)<.55); x,z=x[m],z[m]; put(np.where(rng.random(len(x))<.5,16,17),x,z,rng.uniform(.8,1.5,len(x))); print('logs',len(x))
# --- undergrowth beside the roads
x,z=grid(2.9); D=at(rd,x,z); m=(D>1.8)&(D<46)&(at(h,x,z)>3.2)&(at(fld,x,z)<.1)&(at(rock,x,z)<.45)&(at(scree,x,z)<.6)&(at(h,x,z)<980); x,z=x[m],z[m]; D=at(rd,x,z); d=at(dens,x,z); mo=at(moist,x,z); q=nC(x,z)+rng.normal(0,.35,len(x)); r=rng.random(len(x)); hh=at(h,x,z); wood=d>.3
k=np.full(len(x),-1); k=np.where(wood&(r<.30*ss(-.5,.7,q+mo-.4)),np.where(rng.random(len(x))<.6,21,22),k); k=np.where(wood&(k<0)&(r>.94),18,k); ed=(~wood)&(at(gaussian_filter(dens,4),x,z)>.10); k=np.where(ed&(r<.20*ss(-.6,.6,q)),np.where(rng.random(len(x))<.55,18,19),k); op=(~wood)&(k<0)&(~ed); k=np.where(op&(r<.05)&(q>.3),19,k); k=np.where(op&(k<0)&(r<.55*ss(.35,1.0,nB(x+400,z)+rng.normal(0,.2,len(x))))&(mo>.35)&(hh<700),np.where(nA(x,z)>.0,23,24),k); m=k>=0; x,z,k=x[m],z[m],k[m]; s=rng.uniform(.7,1.45,len(x))*np.where((k==18)|(k==19),1.25,1.)*np.where((k==21)|(k==22),1.15,1.); put(k,x,z,s); print('undergrowth',len(x),np.bincount(k)[18:])
A=np.concatenate(OUT); 
if os.path.exists('out/houses.npy'):   # nothing grows through a house or its door
    from scipy.spatial import cKDTree
    Q=np.load('out/houses.npy'); dd,ii=cKDTree(Q[:,[1,3]]).query(A[:,1:3],distance_upper_bound=16.); m=np.isfinite(dd); ii=np.where(m,ii,0); c,s_=np.cos(Q[ii,4]),np.sin(Q[ii,4]); dx,dz=A[:,1]-Q[ii,1],A[:,2]-Q[ii,3]; lx=np.abs(dx*c-dz*s_)-Q[ii,5]/2; lz=np.abs(dx*s_+dz*c)-Q[ii,6]/2; e=np.maximum(lx,lz); need=np.where(A[:,0]<8,3.6,np.where(A[:,0]<18,2.2,.9)); A=A[~(m&(e<need))]
K=A[:,0].astype(int); print('all',len(A),np.bincount(K))
# --- write
cx=np.clip(((A[:,1]+4096)/64).astype(int),0,127); cz=np.clip(((A[:,2]+4096)/64).astype(int),0,127); o=np.lexsort((K,cz*128+cx)); A=A[o];K=K[o];cx=cx[o];cz=cz[o]; cell=cz*128+cx; cnt=np.bincount(cell,minlength=16384); off=np.r_[0,np.cumsum(cnt)[:-1]]
u=np.clip((A[:,1]+4096)/2-.5,0,n-1.01); w=np.clip((A[:,2]+4096)/2-.5,0,n-1.01); I=u.astype(int);J_=w.astype(int);fu=u-I;fw=w-J_; Y=(h[J_,I]*(1-fu)+h[J_,I+1]*fu)*(1-fw)+(h[J_+1,I]*(1-fu)+h[J_+1,I+1]*fu)*fw
Y=Y+np.where((K>=18)&(K<26),np.load('out/lift.npy')[np.clip(J_+(fw>.5),0,n-1),np.clip(I+(fu>.5),0,n-1)],0.) if os.path.exists('out/lift.npy') else Y; rec=np.zeros(len(A),dtype=[('x','<u2'),('z','<u2'),('y','<u2'),('k','u1'),('s','u1'),('r','u1'),('t','u1')]); rec['x']=np.clip((A[:,1]+4096-cx*64)*1024,0,65535); rec['z']=np.clip((A[:,2]+4096-cz*64)*1024,0,65535); rec['k']=K; rec['y']=np.clip((Y+150)/1600*65535,0,65535); rec['s']=np.clip(A[:,3]*64,1,255); rec['r']=rng.integers(0,256,len(A)); rec['t']=rng.integers(0,256,len(A))
P='/home/claude/game/build_src/canyon/'; f=open(P+'flora.bin','wb'); np.array([len(A)],np.uint32).tofile(f); off.astype(np.uint32).tofile(f); cnt.astype(np.uint32).tofile(f); rec.tofile(f); f.close()
# distant pictures: trees only, 256 m cells, half floats x z scale code
T=K<8; B=A[T]; r=rec['r'][T]; bx=np.clip(((B[:,1]+4096)/256).astype(int),0,31); bz=np.clip(((B[:,2]+4096)/256).astype(int),0,31); c=bz*32+bx; o=np.lexsort((rng.random(len(B)),c)); B=B[o];c=c[o];bx=bx[o];bz=bz[o];r=r[o]; W=1024; H=(len(B)+W-1)//W; im=np.zeros((H*W,4),np.float16); im[:len(B),0]=B[:,1]+4096-bx*256; im[:len(B),1]=B[:,2]+4096-bz*256; im[:len(B),2]=B[:,3]; im[:len(B),3]=B[:,0]+8*(r&1)+r/512.; im.tofile(P+'ftree.bin'); cn=np.bincount(c,minlength=1024); of=np.r_[0,np.cumsum(cn)[:-1]]; json.dump(dict(w=W,h=int(H),off=of.tolist(),cnt=cn.tolist()),open(P+'ftree.json','w')); print('far trees',len(B),H,'max cell',cn.max())
np.save('out/trees.npy',np.column_stack([B[:,0],B[:,1],B[:,2],B[:,3],r]).astype(np.float32)); PF=np.column_stack([A,rec['r'],Y]); w_=(PF[:,0]<8)&(rec['r']&1==1); PF[w_,0]+=44      # the other model of the pair throws its own shade
if os.path.exists('out/houses.npy'): Q=np.load('out/houses.npy'); PF=np.concatenate([PF,np.column_stack([26+Q[:,0],Q[:,1],Q[:,3],np.ones(len(Q)),np.mod(Q[:,4],2*np.pi)/(2*np.pi)*256,Q[:,2]])])
PF.astype(np.float32).tofile('out/place_f.bin')
# grass: height and where it may stand, in the spare channel of the crop map
g=ss(.5,.12,rock)*ss(.75,.2,scree)*ss(1080,850,h)*np.where(dens>.3,.45,1.)*ss(2.6,4.2,h)*(.72+.5*moist); lk=(np.hypot((np.arange(n)[None]*2-4095+980)/800,(np.arange(n)[:,None]*2-4095+130)/440)<1.25); g*=np.where(lk,ss(27.7,28.6,h),1.); g=np.where(fld>.35,np.choose(np.minimum(kind,4),[1,1.,.0,.12,.12]),g); g=np.clip(g,0,1)*np.clip((rd-1.2)/1.6+.5,0,1); v=np.fromfile(P+'veg.bin',np.uint8).reshape(n,n,4); v[...,3]=(g*255).astype(np.uint8); v.tofile(P+'veg.bin')
