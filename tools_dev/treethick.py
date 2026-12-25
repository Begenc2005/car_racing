import numpy as np,sys
from embreex import rtcore_scene as rtcs; from embreex.mesh_construction import TriangleMesh
for d in sys.argv[1:]:
    z=np.load(d+'/raw.npz'); L=~z['leaf']; t=z['t']; m=z['m']; T=np.full(len(t),9.,'f4')
    for i in np.unique(m[L]):
        s=np.where(m==i)[0]
        if len(s)>2000000: continue
        q=t[s]; n=np.cross(q[:,1]-q[:,0],q[:,2]-q[:,0]); n/=np.maximum(np.linalg.norm(n,axis=1,keepdims=True),1e-12); sc=rtcs.EmbreeScene(); v=q.reshape(-1,3).astype('f4'); TriangleMesh(sc,v,np.arange(len(v)).reshape(-1,3).astype('i4')); c=q.mean(1); best=np.full(len(s),9.)
        for sg in(-1,1):
            r=sc.run((c+n*sg*1e-3).astype('f4'),(n*sg).astype('f4'),output=1); best=np.minimum(best,np.where(r['primID']>=0,r['tfar'],9.))
        T[s]=best; print(d,z['mats'][i],len(s),np.percentile(best,[5,25,50,75,95]).round(3))
    np.save(d+'/thick.npy',T)
