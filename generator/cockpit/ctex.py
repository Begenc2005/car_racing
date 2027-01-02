import sys; sys.path.insert(0,'/home/claude/canyon')
import tex,cv2,numpy as np,os
tex.O='/home/claude/game/build_src/cab/tex/'; os.makedirs(tex.O,exist_ok=True); tex.PRE='k'; O=tex.O
for i,t in ((0,('leather_white',.2)),(1,('scuba_suede',.2)),(5,('poly_wool_herringbone',.2)),(6,('dirty_carpet',.3)),(7,('waffle_pique_cotton',.2)),(8,('black_walnut_veneer_01',1.))): tex.layer(i,*t)
n=2048; rng=np.random.default_rng(3)
def nrm(h,k): 
    gx=(np.roll(h,-1,1)-np.roll(h,1,1))*k; gy=(np.roll(h,-1,0)-np.roll(h,1,0))*k; l=np.sqrt(gx*gx+gy*gy+1); return np.stack([-gx/l,gy/l,1/l],-1)*.5+.5       # y up
def noise(s):
    f=np.fft.fft2(rng.standard_normal((n,n))); x=np.fft.fftfreq(n)*n; r=np.hypot(*np.meshgrid(x,x)); a=np.real(np.fft.ifft2(f*np.exp(-(r/(n/s))**2))); return (a-a.mean())/a.std()
srgb=lambda x:np.where(x<=.0031308,x*12.92,1.055*np.maximum(x,1e-9)**(1/2.4)-.055)
def put(i,lum,h,nn,r,ao):
    a=np.clip(srgb(np.clip(lum,0,1)),0,1); a=a if a.ndim==3 else np.repeat(a[...,None],3,2); cv2.imwrite(O+'k%02d_a.png'%i,(np.dstack([a[...,::-1],np.clip(h,0,1)])*255+.5).astype(np.uint8)); cv2.imwrite(O+'k%02d_n.png'%i,(np.dstack([r,nn[...,1],nn[...,0],ao])*255+.5).clip(0,255).astype(np.uint8))
# 2: moulded grain: flat islands between fine valleys, as on every dashboard
from scipy import ndimage as nd
p=rng.random((5200,2))*n; lab=np.zeros((n,n),np.int32); im=np.ones((n,n),bool); ij=p.astype(int)%n; im[ij[:,0],ij[:,1]]=False; im3=np.tile(im,(3,3)); d,ix=nd.distance_transform_edt(im3,return_indices=True); ix=(ix[0]%n)*n+ix[1]%n; e=np.zeros_like(ix,bool); e[:,1:]|=ix[:,1:]!=ix[:,:-1]; e[1:]|=ix[1:]!=ix[:-1]; dd=nd.distance_transform_edt(~e)[n:2*n,n:2*n]; h=1-np.exp(-dd/5.5); h=nd.gaussian_filter(h,1.,mode='wrap')+.03*noise(6); put(2,.20*(.86+.16*h),h*.9,nrm(h,3.0),.60-.10*h,.72+.28*h)
# 3: carbon, 2 x 2 twill under clear lacquer
y,x=np.mgrid[0:n,0:n]; c=n//16; u=x//c; v=y//c; warp=((u-v)%4)<2; fx=(x%c)/c-.5; fy=(y%c)/c-.5; fib=np.where(warp,np.sin(x*2*np.pi/(c/22)),np.sin(y*2*np.pi/(c/22))); per=np.where(warp,((y/c+ -u)%4)/2%1,((x/c-v+2)%4)/2%1); 
ph=np.where(warp,((y/c-u+4)%4),((x/c-v+2)%4)); bow=np.sin(np.clip(ph/2,0,1)*np.pi); nx=np.where(warp,fx*.9,0)+0; h=np.where(warp,1-(fx*2)**4*.5,1-(fy*2)**4*.5)*(.6+.4*bow); tx=np.where(warp,fx*1.1,-np.cos(np.clip(ph/2,0,1)*np.pi)*.42); ty=np.where(warp,np.cos(np.clip(ph/2,0,1)*np.pi)*.42,-fy*1.1); l=np.sqrt(tx*tx+ty*ty+1); nn=np.stack([tx/l,ty/l,1/l],-1)*.5+.5; put(3,.20*(1+.10*fib*.6)*(.8+.3*h),h,nn,np.where(warp,.34,.36)+.02*fib,np.ones((n,n))*.98)
# 4: brushed metal: long fine scratches
a=rng.standard_normal((n,n)); f=np.fft.fft2(a); kx=np.fft.fftfreq(n)*n; KX,KY=np.meshgrid(kx,kx); a=np.real(np.fft.ifft2(f*np.exp(-(KX/5)**2-(KY/520)**2))); a/=a.std(); put(4,.20*(1+.07*a),.5+.15*a,nrm(a*.06,3.),.34+.045*a,np.ones((n,n)))
import glob
t=[cv2.resize(cv2.imread(O+'k%02d_a.png'%i),(440,440)) for i in range(9)]+[cv2.resize(cv2.imread(O+'k%02d_n.png'%3),(440,440))]; cv2.imwrite('/tmp/x.jpg',np.vstack([np.hstack(t[:5]),np.hstack(t[5:])]))
