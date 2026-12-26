# the reflection pictures get the new night sky wherever they show the old one
import numpy as np,pickle,cv2,sys
m=pickle.load(open('meta.pkl','rb')); n=len(m['Pr']); r=np.fromfile('out_r.bin',np.float32).reshape(5,n,128,128,3)
def load(p): return cv2.imread(p,-1)[...,::-1].astype(np.float32)
G='/home/claude/game/assets/hdri/'; O=load('/home/claude/build/sky_night_old.hdr'); D0=load(G+'sky_day.hdr'); N=load(G+'sky_night.hdr')
def samp(im,sc):
    a=np.zeros((128,128,3))
    for i in range(4):
        u=(np.arange(128)+(i%2+.5)/2)/64-1; v=(np.arange(128)+(i//2+.5)/2)/64-1; U,V=np.meshgrid(u,v); y=1-np.abs(U)-np.abs(V); X=np.where(y<0,(1-np.abs(V))*np.where(U>=0,1,-1),U); Z=np.where(y<0,(1-np.abs(U))*np.where(V>=0,1,-1),V); L=np.sqrt(X*X+y*y+Z*Z); X,Y,Z=X/L,y/L,Z/L; H,W=im.shape[:2]
        uu=(np.arctan2(X,-Z)/(2*np.pi)+.5)%1; vv=np.arccos(np.clip(Y,-1,1))/np.pi; q=cv2.blur(im,(9,9)); a+=q[np.clip((vv*H).astype(int),0,H-1),np.clip((uu*W).astype(int),0,W-1)]
    return a/4*sc,y
so,y=samp(O,1.5); sd,_=samp(D0,1.); sn,_=samp(np.minimum(N,2.),1.5); up=y>.1
q=(r[4]/so)[:,up][...,2]; h,_=np.histogram(q,bins=30,range=(0,3)); print('night ratio',h//1000); q=(r[0]/np.maximum(sd,1e-3))[:,up][...,2]; h,_=np.histogram(q,bins=30,range=(0,3)); print('day ratio',h//1000)
w4=np.clip(1.6-np.abs(r[4]/so-1).max(-1)/.18,0,1); w0=np.clip(1.6-np.abs(r[0]/np.maximum(sd,1e-3)-1).max(-1)/.30,0,1); w=((w4*w0)*(y>-.02)).astype(np.float32); w=np.stack([np.maximum(q,cv2.medianBlur(q,3)) for q in w]); print('sky share',w[:,up].mean())
if len(sys.argv)>1: r[4]=r[4]*(1-w[...,None])+sn*w[...,None]; r.tofile('out_r.bin'); print('written')
cv2.imwrite('/tmp/c.jpg',np.vstack([np.hstack([np.clip(r[4,i]*6,0,1)**.45*255 for i in range(0,400,50)]),np.hstack([np.repeat(w[i][...,None],3,2)*255 for i in range(0,400,50)])])[...,::-1])
