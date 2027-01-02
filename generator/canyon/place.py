# every tree, rock and bush of the highlands: 64 m cells for the near models, 256 m cells for the distant pictures
import numpy as np,json,pickle,cv2,os
from scipy.ndimage import gaussian_filter,maximum_filter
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
green=np.load('out/green.npy'); sand=np.load('out/sand.npy'); slick=np.load('out/slick.npy'); dark=np.load('out/dark.npy'); wat=h<.1; G_=lambda a,s:cv2.GaussianBlur(a,(0,0),s)
# --- junipers and pinyons stand where the aerial photograph shows their dark crowns
f=G_(dark*(.35+green),.8); pk=(f==maximum_filter(f,3))&(f>.045)&(rd>4.5)&(h>24)&(sl<1.15)&~wat; J_,I_=np.nonzero(pk); v=f[J_,I_]; print('crowns in the photograph',len(v),np.round(np.percentile(v,[10,50,90,98]),3))
x=I_*2-4095.+rng.uniform(-.7,.7,len(v)); z=J_*2-4095.+rng.uniform(-.7,.7,len(v)); r=rng.random(len(v)); big=ss(.06,.17,v); k=np.zeros(len(v),int); s=(.30+.68*big)*np.exp(rng.normal(0,.16,len(v)))*np.where(h[J_,I_]>420,1.12,.78); put(k,x,z,np.clip(s,.20,1.35))
# --- the green ribbon along the river: thickets and a few cottonwoods
x,z=grid(4.0); g=at(green,x,z); hh=at(h,x,z); m=(hh>.35)&(hh<20)&(g>.35)&(at(rd,x,z)>3.4)&(rng.random(len(x))<.80*ss(.3,.8,g))&(at(sl,x,z)<.8); x,z=x[m],z[m]; r=rng.random(len(x)); put(np.where(r<.80,1,24),x,z,np.exp(rng.normal(0,.22,len(x)))*np.where(r<.80,.66,1.2)); print('thicket',len(x))
x,z=grid(15.); g=at(G_(green,3),x,z); hh=at(h,x,z); m=(hh>1.2)&(hh<24)&(g>.45)&(at(rd,x,z)>7)&(rng.random(len(x))<.30)&(at(sl,x,z)<.5); x,z=x[m],z[m]; put(np.where(rng.random(len(x))<.5,2,4),x,z,rng.uniform(.62,1.0,len(x))); print('cottonwoods',len(x))
# --- low desert brush on the soil beside the roads
x,z=grid(2.7); D=at(rd,x,z); m=(D>1.5)&(D<62)&(at(h,x,z)>2.)&(at(rock,x,z)<.35)&(at(slick,x,z)<.5)&(at(sl,x,z)<.75); x,z=x[m],z[m]; q=nC(x,z)+.7*nB(x,z)+rng.normal(0,.4,len(x)); p=.20*ss(-.7,1.1,q)*(1-.75*at(sand,x,z))*(1-.5*at(scree,x,z)); D=at(rd,x,z); p*=.45+.55*ss(1.5,7,D); m=rng.random(len(x))<p; x,z=x[m],z[m]; r=rng.random(len(x)); hh=at(h,x,z); k=np.where(r<.46,21,np.where(r<.84,22,np.where(r<.93,23,np.where(r<.975,24,25)))); put(k,x,z,np.exp(rng.normal(.05,.26,len(x)))*np.where(k<=22,1.25,np.where(k==23,.55,np.where(k==24,.60,1.1)))); print('brush',len(x))
x,z=grid(7.); D=at(rd,x,z); m=(D>62)&(D<190)&(at(h,x,z)>2.)&(at(rock,x,z)<.35)&(at(sl,x,z)<.7)&(rng.random(len(x))<.16*(1-.6*at(sand,x,z))); x,z=x[m],z[m]; put(np.where(rng.random(len(x))<.5,21,22),x,z,rng.uniform(1.2,1.9,len(x)))
# --- rocks: talus under the walls, ledges that broke, pebbles beside the road
def rocks(step,prob,smin,smax,far,ks):
    x,z=grid(step); D=at(rd,x,z); m=(D>2.6)&(D<far)&(at(h,x,z)>.4); x,z=x[m],z[m]; p=prob(x,z); m=rng.random(len(x))<p; x,z=x[m],z[m]; k=rng.choice(ks,len(x)); s=smin*(smax/smin)**(rng.random(len(x))**1.9); D=at(rd,x,z); R_=np.array([1.2,1.5,1.3,.65,.6,.12,.9,.16])[k-8]; s=np.minimum(s,np.maximum((D-1.3)/R_,.12)); put(k,x,z,s); print('rocks',step,len(x))
rocks(2.4,lambda x,z:.16*(.25+ss(-.3,.9,nC(x,z)))*(1+2.*ss(.1,.5,at(scree,x,z)))*(1-.6*at(sand,x,z)),.5,2.2,42.,[13,13,15,11,12])
rocks(4.2,lambda x,z:.34*ss(.10,.55,at(scree,x,z))*(.35+ss(-.4,.8,nC(x,z)))+.010,.22,.95,170.,[8,9,10,11,12,13])
cl=G_(rock.astype(np.float32),14.); below=ss(.10,.35,cl)*(1-rock)
rocks(9.5,lambda x,z:.42*ss(.1,.6,at(below,x,z))*(.3+ss(-.3,.9,nB(x,z)))*ss(1.0,.6,at(sl,x,z)),.55,2.6,520.,[8,9,9,10,10,12])
rocks(21.,lambda x,z:.20*ss(-.1,1.,nB(x,z)+nC(x,z)*.6)*(at(sl,x,z)<.7),.35,1.8,420.,[8,9,10,12])
x,z=grid(58.); m=(at(rd,x,z)<120)&(at(rd,x,z)>4)&(rng.random(len(x))<.30)&(at(sl,x,z)<.5)&(at(h,x,z)>2); x,z=x[m],z[m]; put(np.where(rng.random(len(x))<.6,16,17),x,z,rng.uniform(.6,1.1,len(x))); print('dead wood',len(x))
# --- the old trail has no rail: rough blocks were set on the edge where the ground falls away
R=pickle.load(open('out/roads.pkl','rb'))['X']; nk=0
for e in('t1a','t1b','s2','x1b','x2'):
    q=R[e]; p=q['p']; t=np.gradient(p,axis=0); t/=np.linalg.norm(t,axis=1,keepdims=True); rr=np.column_stack([-t[:,1],t[:,0]]); L=np.r_[0,np.cumsum(np.linalg.norm(np.diff(p,axis=0),axis=1))]; s_=np.arange(8,L[-1]-8,1.75); I=lambda a:np.interp(s_,L,a)
    for sd in(-1,1):
        c=np.column_stack([I(p[:,i]) for i in(0,1)]); d=np.column_stack([I(rr[:,i]) for i in(0,1)])*sd; Z=I(q['z']); far=c+d*(q['hw']+9); dr=Z-at(h,far[:,0],far[:,1]); ok=(dr>3.0)&(I((q['st']>0).astype(float))<.01)&(gaussian_filter(rng.standard_normal(len(s_)),4)*4+.9>0); P=c+d*(q['hw']+.62+rng.uniform(0,.35,len(s_)))[:,None]; m=ok&(rng.random(len(s_))<.93); k=rng.choice([11,12,11,14],m.sum()); put(k,P[m,0],P[m,1],np.where(k==14,.42,1.)*rng.uniform(.62,1.02,m.sum())); nk+=m.sum()
print('edge stones',nk)
A=np.concatenate(OUT); 
if os.path.exists('out/houses.npy') and len(np.load('out/houses.npy')):   # nothing grows through a house or its door
    from scipy.spatial import cKDTree
    Q=np.load('out/houses.npy'); dd,ii=cKDTree(Q[:,[1,3]]).query(A[:,1:3],distance_upper_bound=16.); m=np.isfinite(dd); ii=np.where(m,ii,0); c,s_=np.cos(Q[ii,4]),np.sin(Q[ii,4]); dx,dz=A[:,1]-Q[ii,1],A[:,2]-Q[ii,3]; lx=np.abs(dx*c-dz*s_)-Q[ii,5]/2; lz=np.abs(dx*s_+dz*c)-Q[ii,6]/2; e=np.maximum(lx,lz); need=np.where(A[:,0]<8,3.6,np.where(A[:,0]<18,2.2,.9)); A=A[~(m&(e<need))]
if os.path.exists('out/pads.npy'):     # cleared ground
    for x,z,w_,l_,a in np.load('out/pads.npy'):
        dx,dz=A[:,1]-x,A[:,2]-z; u=np.abs(dx*np.cos(a)+dz*np.sin(a))/(w_/2+2); v=np.abs(-dx*np.sin(a)+dz*np.cos(a))/(l_/2+2); m=(u<1)&(v<1)&~((A[:,0]>=20)&(rng.random(len(A))<.30)&(np.maximum(u,v)>.55)); A=A[~m]
K=A[:,0].astype(int); print('all',len(A),np.bincount(K))
# --- write
cx=np.clip(((A[:,1]+4096)/64).astype(int),0,127); cz=np.clip(((A[:,2]+4096)/64).astype(int),0,127); o=np.lexsort((K,cz*128+cx)); A=A[o];K=K[o];cx=cx[o];cz=cz[o]; cell=cz*128+cx; cnt=np.bincount(cell,minlength=16384); off=np.r_[0,np.cumsum(cnt)[:-1]]
u=np.clip((A[:,1]+4096)/2-.5,0,n-1.01); w=np.clip((A[:,2]+4096)/2-.5,0,n-1.01); I=u.astype(int);J_=w.astype(int);fu=u-I;fw=w-J_; Y=(h[J_,I]*(1-fu)+h[J_,I+1]*fu)*(1-fw)+(h[J_+1,I]*(1-fu)+h[J_+1,I+1]*fu)*fw
Y=Y+np.where((K>=18)&(K<26),np.load('out/lift.npy')[np.clip(J_+(fw>.5),0,n-1),np.clip(I+(fu>.5),0,n-1)],0.) if os.path.exists('out/lift.npy') else Y; SL_=np.minimum(sl[np.clip(J_,0,n-1),np.clip(I,0,n-1)],1.6); RR_=np.array([1.2,1.5,1.3,.65,.6,.12,.9,.16]); Y=Y-np.where((K>=8)&(K<16),RR_[np.clip(K-8,0,7)]*A[:,3]*SL_*.55,np.where(K<8,.14*SL_,0.))   # on a slope the lower side would hang in the air
rec=np.zeros(len(A),dtype=[('x','<u2'),('z','<u2'),('y','<u2'),('k','u1'),('s','u1'),('r','u1'),('t','u1')]); rec['x']=np.clip((A[:,1]+4096-cx*64)*1024,0,65535); rec['z']=np.clip((A[:,2]+4096-cz*64)*1024,0,65535); rec['k']=K; rec['y']=np.clip((Y+150)/1600*65535,0,65535); rec['s']=np.clip(A[:,3]*64,1,255); rec['r']=rng.integers(0,256,len(A)); rec['t']=rng.integers(0,256,len(A))
P='/home/claude/game/build_src/canyon/'; f=open(P+'flora.bin','wb'); np.array([len(A)],np.uint32).tofile(f); off.astype(np.uint32).tofile(f); cnt.astype(np.uint32).tofile(f); rec.tofile(f); f.close()
# distant pictures: trees only, 256 m cells, half floats x z scale code
T=K<8; B=A[T]; r=rec['r'][T]; bx=np.clip(((B[:,1]+4096)/256).astype(int),0,31); bz=np.clip(((B[:,2]+4096)/256).astype(int),0,31); c=bz*32+bx; q_=rng.random(len(B)); o=np.lexsort((q_,c)); cs_=c[o]; st_=np.r_[0,np.cumsum(np.bincount(cs_,minlength=1024))[:-1]]; o=o[(np.arange(len(o))-st_[cs_])<1900]; B=B[o];c=c[o];bx=bx[o];bz=bz[o];r=r[o]; W=1024; H=(len(B)+W-1)//W; im=np.zeros((H*W,4),np.float16); im[:len(B),0]=B[:,1]+4096-bx*256; im[:len(B),1]=B[:,2]+4096-bz*256; im[:len(B),2]=B[:,3]; im[:len(B),3]=B[:,0]+8*(r&1)+r/512.; im.tofile(P+'ftree.bin'); cn=np.bincount(c,minlength=1024); of=np.r_[0,np.cumsum(cn)[:-1]]; json.dump(dict(w=W,h=int(H),off=of.tolist(),cnt=cn.tolist()),open(P+'ftree.json','w')); print('far trees',len(B),H,'max cell',cn.max())
np.save('out/trees.npy',np.column_stack([B[:,0],B[:,1],B[:,2],B[:,3],r]).astype(np.float32)); PF=np.column_stack([A,rec['r'],Y]); w_=(PF[:,0]<8)&(rec['r']&1==1); PF[w_,0]+=44      # the other model of the pair throws its own shade
if os.path.exists('out/houses.npy') and len(np.load('out/houses.npy')): Q=np.load('out/houses.npy'); PF=np.concatenate([PF,np.column_stack([26+Q[:,0],Q[:,1],Q[:,3],np.ones(len(Q)),np.mod(Q[:,4],2*np.pi)/(2*np.pi)*256,Q[:,2]])])
PF.astype(np.float32).tofile('out/place_f.bin')
