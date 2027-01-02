# the glass of the outside mirrors: flat patches of the real body that look backwards, left and right of the driver
import numpy as np
from car import *
from scipy.sparse import coo_matrix
from scipy.sparse.csgraph import connected_components
def find(n,eye,verbose=0):
    V,T,M,N=load(n); P=V[T]; c=P.mean(1); g=np.cross(P[:,1]-P[:,0],P[:,2]-P[:,0]); A=np.linalg.norm(g,axis=1)/2; g/=np.maximum(2*A,1e-12)[:,None]; nn=N[T].mean(1); nn/=np.maximum(np.linalg.norm(nn,axis=1),1e-9)[:,None]; g*=np.sign((g*nn).sum(1)+1e-9)[:,None]
    s=(abs(c[:,0])>.62)&(c[:,1]>eye[1]-.50)&(c[:,1]<eye[1]+.22)&(c[:,2]>eye[2]-1.35)&(c[:,2]<eye[2]-.15)&(nn[:,2]>.80); ix=np.where(s)[0]; out=[]
    if len(ix)==0: return out
    key=np.round(V*400).astype(int); _,inv=np.unique(key,axis=0,return_inverse=True); inv=inv.ravel(); tv=inv[T[ix]]; k=len(ix); m=coo_matrix((np.ones(3*k),(np.repeat(np.arange(k),3),tv.ravel())),shape=(k,inv.max()+1)).tocsr(); nc,lab=connected_components(m@m.T,directed=False)
    for l in range(nc):
        q=ix[lab==l]; a=A[q].sum()
        if a<.004: continue
        # flat part: round the mean direction
        d=(g[q]*A[q][:,None]).sum(0); d/=np.linalg.norm(d); w=q[(g[q]@d)>.985]; p=V[T[w]].reshape(-1,3); h=p@d; md=np.median(h); w=w[abs(c[w]@d-md)<.012]
        if len(w)==0 or A[w].sum()<.004: continue
        p=V[T[w]].reshape(-1,3); out.append((A[w].sum(),w,d,p.min(0),p.max(0),np.unique(M[w])))
    out.sort(key=lambda o:-o[0]); return V,T,out
if __name__=='__main__':
    import sys
    from cfg import *
    import cfg, full
    for n in sys.argv[1:] or IDS:
        e={'jeren':(-.317,1.435,.13),'yildirim':(-.003,.752,.085)}.get(n) or next(getattr(cfg,k)[n]['eye'] for k in dir(cfg) if isinstance(getattr(cfg,k),dict) and n in getattr(cfg,k) and isinstance(getattr(cfg,k)[n],dict) and 'eye' in getattr(cfg,k)[n])
        r=find(n,e); print(n,e)
        for o in (r[2][:5] if r else []): print('   %.0f cm2'%(o[0]*1e4),len(o[1]),o[2].round(2),o[3].round(2),o[4].round(2),list(o[5]))
