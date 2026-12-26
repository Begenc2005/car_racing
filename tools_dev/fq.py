# fq.py in.npz out.npz ratio : quadric reduction that keeps open borders where they are
import sys,numpy as np,pyfqmr
z=np.load(sys.argv[1]); v,f=z['v'].astype(np.float64),z['f'].astype(np.int32); q=np.round(v/2e-5).astype(np.int64); u,ix,inv=np.unique(q,axis=0,return_index=True,return_inverse=True); f=inv.ravel()[f]; v=v[ix]; f=f[(f[:,0]!=f[:,1])&(f[:,1]!=f[:,2])&(f[:,0]!=f[:,2])]
s=pyfqmr.Simplify(); s.setMesh(v,f); s.simplify_mesh(target_count=max(24,int(len(f)*float(sys.argv[3]))),aggressiveness=4,preserve_border=True,verbose=0,max_iterations=220); V,F,N=s.getMesh(); np.savez(sys.argv[2],v=V.astype(np.float32),f=F.astype(np.int32))
