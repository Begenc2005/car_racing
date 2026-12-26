# more street lamps after the bake: direct light and first bounce come from bake_add, added to the untouched bake
import numpy as np,shutil,os
NF=np.array([0.,0.,0.,.75,1.],np.float32)   # day golden overcast dusk night
for n,k in(('g',1),('p',6),('v',1)):
    a='out_%s0.bin'%n; b='out_%s00.bin'%n
    if not os.path.exists(b): shutil.copy(a,b)
    Z=np.fromfile(b,np.float32).reshape(-1,5,k,3); A=np.fromfile('add_%s.bin'%n,np.float32).reshape(-1,k,3); m=len(A); A[A.max((1,2))<.006]=0; Z[:m]+=A[:,None]*NF[None,:,None,None]; Z.tofile(a); print(n,Z.shape,A.shape,'max',A.max(),'lit share',(A.max((1,2))>.02).mean().round(3))
