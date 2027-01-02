# where the road strip lies above the land underneath, grass and plants stand on the strip: lift in the angle channel of the crop map (0..3 m, only outside fields)
import json,numpy as np
G='/home/claude/game/build_src/canyon/'; J=json.load(open(G+'mesh.json')); H=np.fromfile(G+'height.bin',np.uint16).reshape(4096,4096).astype(np.float32)/65535*1600-150; f=open(G+'mesh.bin','rb'); S=np.zeros(4096*4096); C=np.zeros(4096*4096)
for e in J['mesh']:
    if e['kind']!='road': continue
    nv=e['nv']; f.seek(e['off']); v=np.frombuffer(f.read(nv*12),np.float32).reshape(-1,3).astype(float)+np.array(e['o']); f.seek(e['off']+nv*56); I=np.frombuffer(f.read(e['ni']*4),np.int32).reshape(-1,3); t=v[I]
    ln=np.maximum(np.linalg.norm(t[:,1]-t[:,0],axis=1),np.linalg.norm(t[:,2]-t[:,0],axis=1)); k=np.clip(np.ceil(ln/.45).astype(int),1,40)
    for q in np.unique(k):
        T=t[k==q]; a,b=np.meshgrid((np.arange(q)+.5)/q,(np.arange(q)+.5)/q); m=(a+b)<1.; a,b=a[m] if m.any() else np.array([.33]),b[m] if m.any() else np.array([.33]); P=(T[:,None,0]*(1-a-b)[None,:,None]+T[:,None,1]*a[None,:,None]+T[:,None,2]*b[None,:,None]).reshape(-1,3); x=np.round((P[:,0]+4096)/2-.5).astype(int); z=np.round((P[:,2]+4096)/2-.5).astype(int); o=(x>=0)&(x<4096)&(z>=0)&(z<4096); n=(z*4096+x)[o]; np.add.at(S,n,P[o,1]); np.add.at(C,n,1)
m=C>0; L=np.zeros(4096*4096,np.float32); d_=S[m]/C[m]-H.reshape(-1)[m]; L[m]=np.where(d_<1.4,np.clip(d_,0,3.),0.); L=L.reshape(4096,4096); np.save('out/lift.npy',L); v=np.fromfile(G+'veg.bin',np.uint8).reshape(4096,4096,4); w=v[...,1]<6; v[...,2]=np.where(w,np.round(L*85).astype(np.uint8),v[...,2]); v.tofile(G+'veg.bin'); print('lift nodes',(L>.02).sum(),'median',np.median(L[L>.02]),'max',L.max())
