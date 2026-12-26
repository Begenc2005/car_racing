# treebark2.py DIR TRIS0 TRIS1 'mat|mat' Tmin0 Tmin1 [scale] : trunk and limbs of a flattened tree -> two light meshes, reduced by visible error
import sys,numpy as np; A=sys.argv[1:]; sys.argv=['x']; exec(open('/home/claude/tools/gear.py').read().split('# ---------- file access')[0])
from scipy.sparse import coo_matrix; from scipy.sparse.csgraph import connected_components
d=A[0]; z=np.load(d+'/raw.npz'); mats=list(z['mats']); keep=[i for i,m in enumerate(mats) if m in A[3].split('|')]; s=np.isin(z['m'],keep); t0=z['t'][s].astype(float); T=np.load(d+'/thick.npy')[s]
def weld(t,e): q=np.round(t.reshape(-1,3)/e).astype(np.int64); _,ix,inv=np.unique(q,axis=0,return_index=True,return_inverse=True); f=inv.ravel().reshape(-1,3); f=f[(f[:,0]!=f[:,1])&(f[:,1]!=f[:,2])&(f[:,0]!=f[:,2])]; return t.reshape(-1,3)[ix],f
for k in(0,1):
    P,f=weld(t0,3e-4); n=len(P); tm=float(A[4+k]); Tv=np.zeros(n); q=np.round(t0.reshape(-1,3)/3e-4).astype(np.int64); _,inv=np.unique(q,axis=0,return_inverse=True); np.maximum.at(Tv,inv.ravel(),np.repeat(np.where(T>5,0,T),3))
    # thickness of a place = median over its ring, so that a limb is cut once and stays in one piece
    for _ in range(6): a=np.concatenate([f[:,0],f[:,1],f[:,2],f[:,1],f[:,2],f[:,0]]); b=np.concatenate([f[:,1],f[:,2],f[:,0],f[:,0],f[:,1],f[:,2]]); S=np.bincount(a,Tv[b],minlength=n); c=np.bincount(a,minlength=n); Tv=Tv*.4+.6*S/np.maximum(c,1)
    g=f[Tv[f].min(1)>tm]; _,l=connected_components(coo_matrix((np.ones(len(g)*2),(np.r_[g[:,0],g[:,1]],np.r_[g[:,1],g[:,2]])),shape=(n,n)),directed=False); ar=np.linalg.norm(np.cross(P[g[:,1]]-P[g[:,0]],P[g[:,2]]-P[g[:,0]]),axis=1)/2; Ac=np.bincount(l[g[:,0]],ar,minlength=n); g=g[Ac[l[g[:,0]]]>(.02 if k==0 else .25)]
    fn=np.cross(P[g[:,1]]-P[g[:,0]],P[g[:,2]]-P[g[:,0]]); N=np.zeros((n,3)); [np.add.at(N,g[:,i],fn) for i in range(3)]; N/=np.linalg.norm(N,axis=1)[:,None]+1e-12
    u,h,e=simp(P,N,g,float(A[1+k]),.25 if k==0 else .1,False,err=.2 if k==0 else 1.); Q=P[u]; M=N[u]; print('BARK',k,'in',len(g),'out',len(h),'err',round(e,4)); np.savez(d+'/bark%d.npz'%k,t=Q[h].astype('f4'),n=M[h].astype('f4'),u=np.zeros((len(h),3,2),'f4'))
