# scanned cliffs on the rock beside the roads: textures, meshes and where each one stands
import cv2,numpy as np,json,math,pickle,sys,os
os.chdir('/home/claude/canyon'); O='/home/claude/build/cliff/'; S='/home/claude/game/build_src/canyon/'
# id, role: w wall, m mountain side, g ground (scree, boulders)
K=[('1e42bed4','w'),('b8d09a70','w'),('61d73418','w'),('6ab47cb8','w'),('5ad56b0e','w'),('b73414cb','w'),('9ddbae7a','w'),('54e9f861','w'),('21f15b52','m'),('7cd762e8','m'),('15daec44','m'),('d3177fad','g'),('88c96ab1','g'),('43db87de','g'),('4517ce88','g')]
def fill(a,m):
    """colour into the empty parts, from coarse to fine, so that small mip levels stay clean"""
    P=[(a*m[...,None],m)]
    while P[-1][0].shape[0]>4: x,w=P[-1]; P.append((cv2.resize(x,None,fx=.5,fy=.5,interpolation=cv2.INTER_AREA),cv2.resize(w,None,fx=.5,fy=.5,interpolation=cv2.INTER_AREA)))
    r=P[-1][0]/np.maximum(P[-1][1],1e-4)[...,None]
    for x,w in P[-2::-1]: r=cv2.resize(r,(x.shape[1],x.shape[0]),interpolation=cv2.INTER_LINEAR); r=x+r*(1-np.minimum(w,1))[...,None]*1. if False else np.where(w[...,None]>.98,x/np.maximum(w,1e-4)[...,None],r)
    return r
if 'tex' in sys.argv or len(sys.argv)<2:
    for l,(i,_) in enumerate(K):
        c=(cv2.imread(O+i+'_c.png').astype(np.float32)/255)**2.2; n=cv2.imread(O+i+'_n.png').astype(np.float32); o=cv2.resize(cv2.imread(O+i+'_o.png',0),(2048,2048),interpolation=cv2.INTER_LINEAR).astype(np.float32)/255; o=cv2.GaussianBlur(o,(0,0),1.6)
        m=(cv2.erode((c.sum(2)>1e-4).astype(np.uint8),np.ones((5,5),np.uint8))).astype(np.float32); lw=np.float32([.1,.6,.3]); lum=c@lw; mean=lum[m>0].mean()
        a=c/(.50+.50*o)[...,None]; mu=(a@lw)[m>0].mean(); col=a[m>0].mean(0); a=a*(.165/mu); lu=(a@lw)[...,None]; wb=(col/col.mean())**-.55; a=(lu+(a-lu)*.92)*wb; a=fill(np.clip(a,0,1).astype(np.float32),m); n=fill(n,m); o=fill(o[...,None].repeat(3,2),m)[...,0]; R=np.clip(.88-(lu[...,0]/.165-1)*.07,.45,1)
        cv2.imwrite(S+'tex/c%02d_a.png'%l,np.dstack([np.clip(a,0,1)**(1/2.2)*255,np.full((2048,2048),255.)]).astype(np.uint8)); cv2.imwrite(S+'tex/c%02d_n.png'%l,np.clip(np.dstack([R*255,n[...,1],n[...,2],o*255]),0,255).astype(np.uint8)); print(l,i,'mean',round(float(mean),3),flush=True)
# ---- meshes
f=open(S+'cliff_mesh.bin','wb'); MJ=[]; G=[]
for l,(i,ro) in enumerate(K):
    z=np.load(O+i+'.npz'); 
    for k in range(3):
        v,n,u,t=z['v%d'%k],z['n%d'%k],z['u%d'%k],z['i%d'%k]; P=np.column_stack([v[:,0],v[:,2],-v[:,1]]) ; N=np.column_stack([n[:,0],n[:,2],-n[:,1]])   # x right, y out of the rock, z down the slope
        # rim: 1 inside, 0 at the edge of the sheet
        e=np.sort(np.concatenate([t[:,[0,1]],t[:,[1,2]],t[:,[2,0]]]),1); q,c=np.unique(e,axis=0,return_counts=True); r=np.unique(q[c==1]); s=float(np.ptp(v[:,:2],0).max()); from scipy.spatial import cKDTree; d=cKDTree(v[r]).query(v)[0]/s if len(r) else np.ones(len(v)); rim=np.clip(d/.07,0,1); P[:,1]-=(1-rim)**2*s*.045      # the border bends into the ground
        C=np.column_stack([np.zeros(len(v)),np.ones(len(v)),rim,np.ones(len(v))]); U=np.column_stack([u[:,0],1-u[:,1]]); off=f.tell()
        for x in(P,N,U,np.column_stack([np.full(len(v),float(l)),np.full(len(v),s)]),C): f.write(np.ascontiguousarray(x,np.float32).tobytes())
        f.write(np.ascontiguousarray(t,np.int32).tobytes()); MJ.append(dict(n='cliff%02d_%d'%(l,k),off=off,nv=len(v),ni=int(t.size)))
        if k==0: G.append((np.ptp(v[:,0]),np.ptp(v[:,1]),float(np.percentile(v[:,2],97))))
f.close(); json.dump(dict(mesh=MJ,layers=len(K)),open(S+'cliff_mesh.json','w'))
# ---- places
n=4096; h=np.fromfile('out/land.bin',np.float32).reshape(n,n); rd=np.fromfile('out/rd.bin',np.float32).reshape(n,n); rock=np.load('out/rock.npy').astype(np.float32); scree=np.load('out/scree.npy').astype(np.float32); rock/=max(rock.max(),1e-6); scree/=max(scree.max(),1e-6); HO=np.load('out/houses.npy'); TUN=pickle.load(open('out/mesh.pkl','rb'))['TUN']; rng=np.random.default_rng(77)
def smp(a,x,z): u=np.clip((x+4096)/2-.5,0,n-1.01); v=np.clip((z+4096)/2-.5,0,n-1.01); i=u.astype(int); j=v.astype(int); p=u-i; q=v-j; return (a[j,i]*(1-p)+a[j,i+1]*p)*(1-q)+(a[j+1,i]*(1-p)+a[j+1,i+1]*p)*q
gy,gx=np.gradient(cv2.GaussianBlur(h,(0,0),2.0),2.0); ny=1/np.sqrt(1+gx*gx+gy*gy); print('rock share',float((rock>.45).mean()),'steep rock near roads',int(((rock>.45)&(ny<.82)&(rd<170)&(rd>2)).sum()))
tun=np.array([[t[0],t[2]] for t in TUN]); hs=HO[:,[1,3]]
cell={}; OUT=[]
def free(x,z,r):
    a=int((x+4096)//64);b=int((z+4096)//64)
    for i in range(a-2,a+3):
        for j in range(b-2,b+3):
            for o in cell.get((i,j),()):
                if (o[0]-x)**2+(o[1]-z)**2<(.60*(r+o[2]))**2: return False
    return True
def place(cand,kinds,rf,mode,lim):
    m=0
    for x,z in cand:
        if m>=lim: break
        d=float(smp(rd,np.array([x]),np.array([z]))[0]); r=rf(d)
        k=int(rng.choice(kinds)); w,hh,rel=G[k]; 
        for tr in range(5):
            if not free(x,z,r): r*=.72; continue
            # plane through the ground under the slab
            a=np.linspace(0,2*np.pi,12,endpoint=False); q=np.concatenate([[[0,0]],np.column_stack([np.cos(a),np.sin(a)])*.5,np.column_stack([np.cos(a),np.sin(a)])*.95])
            nn=np.array([-smp(gx,np.array([x]),np.array([z]))[0],1,-smp(gy,np.array([x]),np.array([z]))[0]]); nn/=np.linalg.norm(nn); c=np.array([x,float(smp(h,np.array([x]),np.array([z]))[0]),z])
            for it in range(3):
                dn=np.array([0,-1.,0])+nn*nn[1]; dn=np.array([1.,0,0]) if np.linalg.norm(dn)<.12 else dn; dn/=np.linalg.norm(dn); sd=np.cross(nn,dn); P=c+(q[:,:1]*sd+q[:,1:]*dn)*r; g=smp(h,P[:,0],P[:,2]); X=np.column_stack([np.ones(len(P)),P[:,0]-x,P[:,2]-z]); co=np.linalg.lstsq(X,g,rcond=None)[0]; nn=np.array([-co[1],1,-co[2]]); nn/=np.linalg.norm(nn); c[1]=co[0]
            dev=(g-(X@co))*nn[1]; 
            if dev.std()>r*(.16 if mode!='m' else .20): r*=.72; continue
            rr=smp(rd,P[:,0],P[:,2]); s=2*r/max(w,hh); out=rel*s*math.sqrt(max(1-nn[1]**2,0))
            if rr.min()<(1.4 if mode=='g' else 1.8)+out*.6 or smp(rock if mode!='g' else rock+scree,P[:,0],P[:,2]).mean()<(.42 if mode!='g' else .30): r*=.72; continue
            if len(hs) and np.hypot(hs[:,0]-x,hs[:,1]-z).min()<r+10: break
            if np.hypot(tun[:,0]-x,tun[:,1]-z).min()<r+9: break
            if r<2.4: break
            up=-dn; t=rng.uniform(-.22,.22) if mode!='g' else rng.uniform(0,6.283); ax=sd*math.cos(t)+dn*math.sin(t); az=-sd*math.sin(t)+dn*math.cos(t); sk=(.05 if mode!='g' else .03)*r+dev.std()*.55; o=c-nn*sk; s*=rng.uniform(.95,1.08); fl=1.
            B=np.column_stack([ax*s,nn*s*(1. if mode!='m' else .9),az*s]); OUT.append((k,B,o,r,d)); cell.setdefault((int((x+4096)//64),int((z+4096)//64)),[]).append((x,z,r)); m+=1; break
    return m
def cands(mask,step,dmin,dmax):
    J,I=np.nonzero(mask&(rd>dmin)&(rd<dmax)); s=rng.permutation(len(J)); s=s[:int(len(J)*step)]; x=(I[s]+rng.random(len(s)))*2-4096; z=(J[s]+rng.random(len(s)))*2-4096; o=np.argsort(rd[J[s],I[s]]+rng.uniform(0,9,len(s)),kind='stable'); return np.column_stack([x,z])[o]
W=[i for i,k in enumerate(K) if k[1]=='w']; Mm=[i for i,k in enumerate(K) if k[1]=='m']; Gg=[i for i,k in enumerate(K) if k[1]=='g']
steep=(rock>.45)&(ny<.84)
a=place(cands(steep,.5,2.5,34),[0,1,3,3,4,5,6,2,7],lambda d:rng.uniform(3.6,5.5)+d*.17,'w',4200); print('near walls',a)
b=place(cands(steep,.12,34,150),[2,3,4,7,7,6,1],lambda d:rng.uniform(8,13)+d*.07,'w',1700); print('walls',b)
c=place(cands((rock>.5)&(ny<.86),.004,110,1e9),Mm+[7],lambda d:rng.uniform(22,70),'m',1500); print('mountain sides',c)
e=place(cands(((rock+scree)>.45)&(ny>.62),.10,2.2,60),Gg,lambda d:rng.uniform(2.6,5.2)+d*.04,'g',1500); print('ground',e)
json.dump([0],open('/tmp/x.json','w')); C={}
for k,B,o,r,d in OUT: C.setdefault((k,int((o[0]+4096)//(512 if K[k][1]=='m' else 128)),int((o[2]+4096)//(512 if K[k][1]=='m' else 128))),[]).append((B,o,r,d))
f=open(S+'cliffs.bin','wb'); L=[]
for (k,i,j),q in sorted(C.items()):
    cs=512 if K[k][1]=='m' else 128; org=np.array([i*cs-4096+cs/2,0,j*cs-4096+cs/2]); A=np.array([[*np.column_stack([B,o-org]).ravel()] for B,o,_,_ in q],np.float32); L.append(dict(k=k,o=[org[0],org[2]],off=f.tell(),n=len(q),lo=np.round((np.array([o-r*1.4 for _,o,r,_ in q])).min(0)-org,1).tolist(),hi=np.round((np.array([o+r*1.4 for _,o,r,_ in q])).max(0)-org,1).tolist(),r=round(float(max(r for _,_,r,_ in q)),1))); f.write(A.tobytes())
f.close(); near=[[int(k),*[round(float(v),3) for v in np.column_stack([B,o]).ravel()]] for k,B,o,r,d in OUT if d-r<9]; json.dump(dict(roles=''.join(k[1] for k in K),cells=L),open('/home/claude/game/data/canyon_cliffs.json','w')); np.save('out/cliffs.npy',np.array([(k,*o,r,d) for k,B,o,r,d in OUT])); print('all',len(OUT),'groups',len(L),'close to the road',len(near),'tris lod0',sum(MJ[k*3]['ni']//3 for k,*_ in OUT))
