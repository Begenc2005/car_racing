import matplotlib; matplotlib.use('Agg'); import matplotlib.pyplot as plt,sys
from fit import *
f,ax=plt.subplots(4,7,figsize=(28,13)); 
for i,n in enumerate(C):
    s=Cab(n); a=ax[(i//7)*2,i%7]; a.imshow(np.where(s.k>.5,np.nan,s.r).T,aspect='auto',vmin=0,vmax=1.2,extent=[s.z[0],s.z[-1],s.half[-1],s.half[0]]); a.set_title(n); b=ax[(i//7)*2+1,i%7]
    for z in (s.zb+.1,s.zb+.35,s.e[2]-.35,s.e[2],s.z[-1]-.1): r=s.rr(np.full(300,z),np.linspace(-62,242,300))-.03; t=np.radians(np.linspace(-62,242,300)); b.plot(np.cos(t)*r,s.ax+np.sin(t)*r)
    b.plot([s.e[0]],[s.e[1]],'ko'); b.axis('equal')
f.tight_layout(); f.savefig('/tmp/x.png',dpi=70)
