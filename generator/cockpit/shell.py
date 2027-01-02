import numpy as np,cv2
from scipy import ndimage as nd
from car import load
from ray import Ray
from cfg import C,GL
TH=np.radians(np.linspace(-62,242,609)); DZ=.01
def fill(r,ax):
    """no skin in some direction (open floor, wheel arch): walls go on straight down to the floor, small holes take their neighbour"""
    r=r.copy(); d=np.degrees(TH); ok=r>np.where((d>20)&(d<160),.012,.25)[None]; fl=max(ax-.17,.3)
    for i in range(len(r)):
        for sg in(0,1):
            idx=np.where(d<=20)[0][::-1] if sg==0 else np.where(d>=160)[0]; v=ok[i,idx]; k=np.where(~v)[0]
            # first long gap below the sill
            st=None
            for q in k:
                if not v[q:q+14].any(): st=q; break
            if st is not None and st>2: j=idx[st-3]; x0=abs(np.cos(TH[j])*r[i,j]); q=idx[st-2:]; r[i,q]=np.minimum(x0/np.maximum(np.abs(np.cos(TH[q])),.05),fl/np.maximum(-np.sin(TH[q]),.05)); ok[i,q]=True
            elif st is not None: q=idx[st:]; r[i,q]=np.nan
    bad=~ok|np.isnan(r)
    if bad.any(): ix=nd.distance_transform_edt(bad,return_distances=False,return_indices=True); r=r[ix[0],ix[1]]
    return np.clip(r,.012,1.35)
class Shell:
    def __init__(s,n):
        s.n=n; c=s.c=C[n]; s.V,s.T,s.M,s.N=load(n); s.g=np.isin(s.M,GL); s.z=np.arange(c['z'][0],c['z'][1]+1e-6,DZ); s.ax=c['ax']; s.th=TH
        # the outer skin: rays from outside towards the axis of the cabin; things that stick out (mirrors, wipers, roof rails) are looked through
        keep=~np.isin(s.M,('mirror','plate')); T=s.T[keep]; s.R=Ray(s.V,T); G=s.g[keep]; Z,A=np.meshgrid(s.z,TH,indexing='ij'); d=np.stack([np.cos(A),np.sin(A),0*A],-1); o=np.stack([0*Z,0*Z+s.ax,Z],-1)+d*1.6; t,i=s.R.cast(o.reshape(-1,3),-d.reshape(-1,3),1.58); t=t.reshape(Z.shape); i=i.reshape(Z.shape); r=1.6-t; r[i<0]=np.nan; gl=(i>=0)&G[np.maximum(i,0)]
        s.r0=r.copy(); s.g0=gl
        # anything that stands more than 2.5 cm proud of its surroundings is not the skin
        f=np.where(np.isnan(r),0,r); m=nd.grey_opening(f,size=(61,31) if n=='alabay' else (33,25)); pr=(f-m)>.028
        o2=np.stack([0*Z,0*Z+s.ax,Z],-1)+d*(m+.018)[...,None]; t2,i2=s.R.cast(o2.reshape(-1,3),-d.reshape(-1,3),.6); t2=t2.reshape(Z.shape); i2=i2.reshape(Z.shape); r2=m+.018-t2; r=np.where(pr&(i2>=0),r2,f); gl=np.where(pr&(i2>=0),G[np.maximum(i2,0)],gl); s.r1=r
        r=fill(r,s.ax); r=nd.median_filter(r,size=(15,11) if n!='akhal' else (41,25)); a=nd.gaussian_filter(r,(3.,2.)); b=nd.gaussian_filter(r,(8.,7.)); w=np.clip((np.abs(np.degrees(TH)-90)-44)/14,0,1)[None]; w=1-w*w*(3-2*w); w=np.maximum(w,.999 if n=='akhal' else 0); s.r=a*(1-w)+b*w; k=gl.astype('f4'); k=nd.binary_closing(np.pad(gl,12),structure=np.ones((3,3)))[12:-12,12:-12]; k=nd.binary_opening(np.pad(k,12),structure=np.ones((5,5)))[12:-12,12:-12]
        inv,q=nd.label(~k); sz=nd.sum(~k,inv,range(1,q+1))
        for j in range(q):
            if sz[j]<420: k[inv==j+1]=True
        lab,q=nd.label(k); sz=nd.sum(k,lab,range(1,q+1)); 
        for j in range(q):
            if sz[j]<900: k[lab==j+1]=False
        s.mask=nd.gaussian_filter(k.astype('f4'),3.0); s.win=s.mask>.5
if __name__=='__main__':
    R=[]
    for n in C:
        s=Shell(n); h=np.clip((s.r-.3)/1.0,0,1); im=cv2.applyColorMap((h*255).astype(np.uint8),cv2.COLORMAP_BONE); im[s.win]=(im[s.win]*.4+np.array([255,170,40])*.6).astype(np.uint8); ez=int((s.c['eye'][2]-s.z[0])/DZ); im[max(ez,0):ez+2]=(0,0,255)
        im=cv2.resize(im[:, ::1],(609,len(s.z))); im=cv2.copyMakeBorder(im,18,290-len(s.z) if len(s.z)<290 else 2,2,2,cv2.BORDER_CONSTANT)[:400]; im=cv2.copyMakeBorder(im,0,400-im.shape[0],0,0,cv2.BORDER_CONSTANT); cv2.putText(im,n,(5,14),0,.5,(255,255,255),1); R.append(im)
    while len(R)%4: R.append(np.zeros_like(R[0]))
    cv2.imwrite('/tmp/x.jpg',np.vstack([np.hstack(R[i:i+4]) for i in range(0,len(R),4)]))
