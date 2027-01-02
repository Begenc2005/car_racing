import sys
from full import *
n=sys.argv[1]; s=Full(n); 
def rep(k):
    p,nn,u,c,mt,t=s.m.arr(); a=p[t]; e=np.linalg.norm(a-np.roll(a,1,1),axis=2).max(1); w=np.where(e>.25)[0]; w=w[w>=rep.n]; rep.n=len(t); print(k,'tris',len(t),'long',len(w), 'x',np.round(p[:,0].min(),2),np.round(p[:,0].max(),2)); 
    for q in w[:3]: print('   ',np.round(a[q],2).tolist(),mt[t[q]])
rep.n=0
s.shell(); rep('shell'); s.dash(); rep('dash'); s.cluster(); rep('clu'); s.wheel(); rep('wheel'); s.stack(); rep('stack'); s.console(); rep('console'); s.seat(-s.e[0]); rep('seat'); s.small(); rep('small')
import matplotlib; matplotlib.use('Agg'); import matplotlib.pyplot as plt
Z,A,h,P,zf=s.Pdoor; f,ax=plt.subplots(1,3,figsize=(18,6)); ax[0].imshow(s.r.T,aspect='auto',vmin=.3,vmax=1.3); ax[1].plot(s.z,s.belt); ax[1].plot(s.z,s.hw(s.z,np.interp(s.z,s.z,s.belt)-.1)); ax[2].plot(P[40,:,0],P[40,:,1]); ax[2].plot(P[90,:,0],P[90,:,1]); ax[2].axis('equal'); f.savefig('/tmp/x.png')
