import sys,cv2,numpy as np
o,c,w=sys.argv[1],int(sys.argv[2]),int(sys.argv[3]); ims=[cv2.imread(f) for f in sys.argv[4:]]; ims=[cv2.resize(i,(w,int(i.shape[0]*w/i.shape[1])),interpolation=cv2.INTER_AREA) for i in ims if i is not None]
while len(ims)%c: ims.append(ims[0]*0)
cv2.imwrite(o,np.vstack([np.hstack(ims[i:i+c]) for i in range(0,len(ims),c)]))
