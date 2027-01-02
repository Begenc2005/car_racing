# ground colour out of the aerial photograph: sun, shadows and sky light of the day it was taken are divided out
import numpy as np,cv2,gc
from scipy.ndimage import distance_transform_edt
n=8704; h=np.array(np.load('src/dem1.npy',mmap_mode='r'),np.float32); bad=~np.isfinite(h)
if bad.any(): i=distance_transform_edt(bad,return_distances=False,return_indices=True); h=h[i[0],i[1]]; del i
az,el=np.radians(196.),np.radians(50.); sx,sz=np.sin(az),-np.cos(az); k=sx/sz; te=np.tan(el)*np.hypot(1,k)   # drop of the shadow per row
SH=np.zeros((n,n),np.float32); xs=np.arange(n,dtype=np.float32); W=n+int(abs(k)*n)+4; off=int(abs(k)*n)+2 if k>0 else 2; cur=np.full(W,-1e9,np.float32); ci=np.arange(W,dtype=np.float32)
for z in range(n-1,-1,-1):        # the sun stands in the south: its shadows run north
    o=z*k+(-k*n if k<0 else 0)*0; cx=xs-o; base=cx[0]; 
    # column c belongs to x = c + o
    c0=ci-off+0.; x=c0+o; hr=np.interp(x,xs,h[z]).astype(np.float32); SH[z]=np.interp(xs,x,cur); cur=np.maximum(cur,hr)-te
vis=np.clip((h-SH)/1.2+.5,0,1); del SH; gc.collect()
vis=cv2.GaussianBlur(vis,(0,0),1.0); hs=cv2.GaussianBlur(h,(0,0),1.2); gx=cv2.Sobel(hs,cv2.CV_32F,1,0,scale=.125); gz=cv2.Sobel(hs,cv2.CV_32F,0,1,scale=.125); q=1/np.sqrt(1+gx*gx+gz*gz); s=np.array([sx*np.cos(el),np.sin(el),sz*np.cos(el)]); ndl=np.maximum((-gx*s[0]+s[1]-gz*s[2])*q,0); up=q
lo=cv2.resize(h,(n//8,n//8),interpolation=cv2.INTER_AREA); op=np.zeros_like(lo)
for r in(3,8,20,45): op+=np.clip((cv2.GaussianBlur(lo,(0,0),r)-lo)/(r*8*1.1),0,1)
sky=np.clip(1-cv2.resize(op,(n,n))*.55,.25,1)*(.5+.5*up)
p=np.load('src/naip1.npy',mmap_mode='r'); direct=ndl*vis; del vis,ndl,q,gc; import gc
lin=lambda a:np.where(a<.04045,a/12.92,((a+.055)/1.055)**2.4)
lut=lin(np.arange(256)/255.).astype(np.float32)
# sky light against sunlight, per colour: compare both sides of every shadow edge
flat=up>.93; S=(direct<.03)&flat; G=(direct>.5)&flat; K=[]; blk=64; m=n//blk
cs=lambda a:a[:m*blk,:m*blk].reshape(m,blk,m,blk).sum((1,3),dtype=np.float64)
nS,nG=cs(S),cs(G); ok=(nS>250)&(nG>250); R=[]
for c in range(3):
    a=lut[p[...,c]]; r=(cs(a*S)/np.maximum(nS,1))/(cs(a*G)/np.maximum(nG,1)); d=cs(direct*G)/np.maximum(nG,1); sk=cs(sky*S)/np.maximum(nS,1); sg=cs(sky*G)/np.maximum(nG,1); v=np.median(r[ok]); den=sk-r*sg; x=(r*d/np.maximum(den,.02))[ok&(den>.1)]; K.append(float(np.median(x))); R.append(float(v))
print('blocks',ok.sum(),'shadow/sun',np.round(R,3),'sky/sun BGR',np.round(K,3)); 
np.save('/tmp/aux.npy',np.stack([np.clip(q*255+.5,0,255).astype(np.uint8) for q in(direct,sky,up)])); np.save('/tmp/K.npy',np.r_[K,s])
