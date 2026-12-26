import sys; sys.argv,A=[sys.argv[0]],sys.argv[1:]
from grade import *
O=[]
for f in A:
    x=crop(cv2.imread(f)); h,w=x.shape[:2]; N=7; b=sc(x); D=np.zeros((N,N)); bl=cv2.GaussianBlur(x,(0,0),28)
    for i in range(N):
        for j in range(N):
            m=np.zeros((h,w),np.float32); a,c=int(h*(i-.25)/N),int(w*(j-.25)/N); m[max(0,a):int(h*(i+1.25)/N),max(0,c):int(w*(j+1.25)/N)]=1; m=cv2.GaussianBlur(m,(0,0),6)[...,None]; D[i,j]=sc((x*(1-m)+bl*m).astype(np.uint8))-b
    print(f.split('/')[-1],'%.2f'%b,'\n',np.round(D,1),flush=True)
    H=cv2.resize(D.astype(np.float32),(w,h),interpolation=cv2.INTER_CUBIC); v=np.clip(H/1.5,-1,1)[...,None]; y=x*.75; y=np.where(v>0,y+v*np.array([0,0,110]),y-v*np.array([0,110,0])); y=np.ascontiguousarray(y.clip(0,255).astype(np.uint8)); cv2.putText(y,'%.1f'%b,(10,40),0,1.2,(255,255,255),2); O.append(cv2.resize(np.hstack([x,y]).clip(0,255).astype(np.uint8),(960,480)))
while len(O)%2: O.append(np.zeros_like(O[0]))
cv2.imwrite('/tmp/occ.jpg',np.vstack([np.hstack(O[i:i+2]) for i in range(0,len(O),2)]))
