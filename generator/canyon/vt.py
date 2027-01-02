import numpy as np,pickle,cv2,sys
from scipy.ndimage import gaussian_filter
n=sys.argv[1]; X=pickle.load(open('out/roads.pkl','rb'))['X']
p=X[n]['p'][:,:2]; zz=X[n]['z']
h=np.fromfile('out/core.bin',np.float32).reshape(4096,4096)
a=np.maximum(((p.min(0)+4096)/2-30).astype(int),0); b=np.minimum(((p.max(0)+4096)/2+30).astype(int),4095)
if len(sys.argv)>2: a=((np.array([float(sys.argv[2]),float(sys.argv[3])])+4096)/2).astype(int); b=((np.array([float(sys.argv[4]),float(sys.argv[5])])+4096)/2).astype(int)
H=h[a[1]:b[1],a[0]:b[0]]; gz,gx=np.gradient(H,2.); s=np.clip(.55-gx*.4-gz*.4,0,1); k=max(1,min(8,1100/max(H.shape))); im=cv2.cvtColor((cv2.resize(s,None,fx=k,fy=k)*255).astype(np.uint8),cv2.COLOR_GRAY2BGR)
q=((p+4096)/2-a)*k; cv2.polylines(im,[np.round(q*8).astype(np.int32)],False,(0,0,255),1,cv2.LINE_AA,3)
for i in range(0,len(q),max(1,len(q)//70)): cv2.putText(im,str(i),tuple(q[i].astype(int)),0,.33,(0,140,255),1)
cv2.imwrite('/tmp/vt.jpg',im); print(im.shape,len(p),a*2-4096)
