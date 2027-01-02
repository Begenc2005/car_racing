# where the road mesh covers the ground beside the asphalt, loose things must lie on the mesh, not on the terrain: lift in cm, 2 m grid
import json,numpy as np,zstandard as zs
S='/home/claude/game/build_src/canyon/'; J=json.load(open(S+'mesh.json')); b=np.memmap(S+'mesh.bin','u1','r'); N=4096; H=np.fromfile('/home/claude/canyon/out/land.bin','<f4').reshape(N,N)
D=np.full(N*N,-1e9,np.float32); W=np.zeros(N*N,np.float32); mn=9
for e in J['mesh']:
    if e['kind']!='road': continue
    o=int(e['off']); nv=int(e['nv']); ni=int(e['ni']); g=lambda a,n,t: np.frombuffer(b[a:a+n*4].tobytes(),t)
    v=g(o,nv*3,'<f4').reshape(-1,3)+np.array(e['o'],'f4'); u2=g(o+nv*32,nv*2,'<f4').reshape(-1,2); ix=g(o+nv*56,ni,'<u4').reshape(-1,3); mn=min(mn,u2[:,0].min()); k=u2[ix][:,:,1]
    t=v[ix]; ed=u2[ix][:,:,0]
    # many points per triangle
    ar=np.linalg.norm(np.cross((t[:,1]-t[:,0])[:,[0,2]],(t[:,2]-t[:,0])[:,[0,2]])[:,None] if False else np.stack([(t[:,1,0]-t[:,0,0])*(t[:,2,2]-t[:,0,2])-(t[:,1,2]-t[:,0,2])*(t[:,2,0]-t[:,0,0])],1),axis=1)/2; n=np.clip(np.ceil(ar*4),1,400).astype(int); r=np.repeat(np.arange(len(t)),n); rng=np.random.default_rng(1); a=rng.random(len(r)); c=rng.random(len(r)); s=a+c>1; a[s]=1-a[s]; c[s]=1-c[s]
    p=t[r,0]+(t[r,1]-t[r,0])*a[:,None]+(t[r,2]-t[r,0])*c[:,None]; x=((p[:,0]+4096)/2-.5); z=((p[:,2]+4096)/2-.5); i=np.clip(x.astype(int),0,N-2); j=np.clip(z.astype(int),0,N-2); fx=x-i; fz=z-j; h=(H[j,i]*(1-fx)+H[j,i+1]*fx)*(1-fz)+(H[j+1,i]*(1-fx)+H[j+1,i+1]*fx)*fz; d=p[:,1]-h
    ok=(d>-.5)&(d<2.5); ii=np.round(x).astype(int).clip(0,N-1)+np.round(z).astype(int).clip(0,N-1)*N; np.add.at(W,ii[ok],1); D[D<-1e8]=0; np.add.at(D,ii[ok],d[ok])
m=W>0; Q=np.zeros(N*N,np.float32); Q[m]=D[m]/W[m]; print('verge to',mn,'covered',m.mean()*67,'km2','lift',np.percentile(Q[m],[5,50,95]))
q=np.where(m,np.clip(Q*100+30,1,255),0).astype('u1'); open('/home/claude/game/world/canyon/verge.zst','wb').write(zs.ZstdCompressor(level=19).compress(q.tobytes()))
