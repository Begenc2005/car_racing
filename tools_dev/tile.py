# tile.py OUT COLS W H files...
import sys,os,cv2,numpy as np
if os.path.exists(sys.argv[1]): os.remove(sys.argv[1])
sys.argv=sys.argv[:5]+[f for f in sys.argv[5:] if os.path.exists(f)]
o,c,w,h=sys.argv[1],*map(int,sys.argv[2:5]); a=[cv2.resize(cv2.imread(f),(w,h),interpolation=cv2.INTER_AREA) for f in sys.argv[5:]]
while len(a)%c: a.append(np.zeros((h,w,3),np.uint8))
cv2.imwrite(o,np.vstack([np.hstack(a[i:i+c]) for i in range(0,len(a),c)]))
