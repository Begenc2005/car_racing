import numpy as np,cv2,sys
from scipy.ndimage import gaussian_filter
x0,z0,x1,z1,k=[float(v) for v in sys.argv[1:6]]; st=int(sys.argv[6]) if len(sys.argv)>6 else 20
ph=np.load('src/naip1.npy',mmap_mode='r'); dem=np.load('src/dem1.npy',mmap_mode='r')
a=slice(int(z0+4352),int(z1+4352)); b=slice(int(x0+4352),int(x1+4352)); im=np.array(ph[a,b,:3]); d=np.array(dem[a,b])
im=np.clip(im*1.5,0,255).astype(np.uint8) if len(sys.argv)>7 else im
g=gaussian_filter(d,1.); gz,gx=np.gradient(g); sl=np.hypot(gx,gz); im=cv2.resize(im,None,fx=k,fy=k,interpolation=cv2.INTER_CUBIC)
s=np.clip(1-sl*.9,0,1); s=cv2.cvtColor((cv2.resize(s,None,fx=k,fy=k)*255).astype(np.uint8),cv2.COLOR_GRAY2BGR); lv=float(d.min()) 
for q in(im,s):
    for m in range(0,int(x1-x0),st): cv2.putText(q,str(int(x0)+m),(int(m*k),10),0,.35,(0,0,255),1)
    for m in range(0,int(z1-z0),st): cv2.putText(q,str(int(z0)+m),(0,int(m*k)+4),0,.35,(0,0,255),1)
L=float(np.load('out/level.npy').reshape(-1)[0]) if False else 0
for j in range(20,int(z1-z0)-5,40):
    for i in range(20,int(x1-x0)-5,40): cv2.putText(s,'%d'%(d[j,i]-1000),(int(i*k),int(j*k)),0,.35,(200,60,0),1)
cv2.imwrite('/tmp/sh.jpg',np.hstack([im,s]))
