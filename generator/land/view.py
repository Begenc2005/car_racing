import numpy as np,cv2,sys
def shade(h,dx,az=315,el=40,z=1.0):
    gy,gx=np.gradient(h*z,dx); n=np.stack([-gx,np.ones_like(h),-gy],-1); n/=np.linalg.norm(n,axis=-1,keepdims=True); a,e=np.radians(az),np.radians(el); l=np.array([np.sin(a)*np.cos(e),np.sin(e),-np.cos(a)*np.cos(e)]); return np.clip((n@l),0,1)
def col(h,dx):
    s=shade(h,dx); g=np.clip(h/900,0,1)[...,None]; c=np.array([70,120,80])*(1-g)+np.array([170,165,160])*g; c=np.where(h[...,None]<0,np.array([150,90,30]),c); 
    return np.clip(c*(0.35+0.9*s[...,None]),0,255).astype(np.uint8)
if __name__=='__main__':
    N=int(sys.argv[1]); h=np.fromfile('out/h%d.bin'%N,np.float32).reshape(N,N); im=cv2.resize(col(cv2.resize(h,(1024,1024),interpolation=cv2.INTER_AREA),32),(1000,1000)); q=int(1000*8.192/32.768); cv2.rectangle(im,(500-q//2,500-q//2),(500+q//2,500+q//2),(0,0,255),1)
    c=h[N//2-N//8:N//2+N//8,N//2-N//8:N//2+N//8]; dx=32768/N; im2=cv2.resize(col(c,dx),(1000,1000)); cv2.imwrite('/tmp/l.jpg',np.hstack([im,im2])); print(c.min(),c.max(),np.percentile(c,[10,25,50,75,90]))
