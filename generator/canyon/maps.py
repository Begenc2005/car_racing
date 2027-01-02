# canyon: normals in 1 m detail, ground classes out of the photograph and the laser relief, tyre map, water
import numpy as np,cv2,os
from scipy.ndimage import gaussian_filter
T='/home/claude/game/build_src/canyon/'; n=4096; h=np.fromfile('out/land.bin',np.float32).reshape(n,n); core=np.fromfile('out/core.bin',np.float32).reshape(n,n); rd=np.fromfile('out/rd.bin',np.float32).reshape(n,n); cut=np.fromfile('out/cut.bin',np.float32).reshape(n,n)
ss=lambda a,b,x:(lambda t:t*t*(3-2*t))(np.clip((x-a)/(b-a),0,1)); G=lambda a,s:cv2.GaussianBlur(a,(0,0),s)
lev=float(np.load('out/level.npy').reshape(-1)[0]) if os.path.exists('out/level.npy') else 0.
# --- normals: the carved ground plus what the laser saw below the 2 m grid
d1=np.load('src/dem1.npy',mmap_mode='r'); N=np.zeros((8192,8192,2),np.uint8); rough=np.zeros((n,n),np.float32); q=1024; m=16
Hp=np.pad(h,8,mode='edge'); Cp=np.pad(core,8,mode='edge'); Rp=np.pad(rd,8,mode='edge')
def up(a,z,x): s=a[z//2+8-m//2:(z+q)//2+8+m//2,x//2+8-m//2:(x+q)//2+8+m//2]; return cv2.resize(s,(q+2*m,q+2*m),interpolation=cv2.INTER_CUBIC)
for z in range(0,8192,q):
    for x in range(0,8192,q):
        d=np.array(d1[z+256-m:z+256+q+m,x+256-m:x+256+q+m],np.float32); d=np.where(np.isfinite(d),d,np.nanmedian(d)); hf=G(d,.6)-G(d,2.4); k=ss(1.5,7.,up(Rp,z,x)); a=up(Hp,z,x)+np.clip(hf,-1.2,1.2)*k; gz=cv2.Sobel(a,cv2.CV_32F,0,1,scale=.125); gx=cv2.Sobel(a,cv2.CV_32F,1,0,scale=.125); l=1/np.sqrt(1+gx*gx+gz*gz); N[z:z+q,x:x+q]=(np.clip(np.stack([-gx*l,-gz*l],-1)*.5+.5,0,1)*255+.5).astype(np.uint8)[m:-m,m:-m]
        r=np.sqrt(G(hf*hf,2.5))[m:-m,m:-m]; rough[z//2:(z+q)//2,x//2:(x+q)//2]=r.reshape(q//2,2,q//2,2).mean((1,3))
N.tofile(T+'nrm.bin'); del N
alb=np.load('out/alb1.npy',mmap_mode='r'); A=np.zeros((n,n,3),np.float32); dark=np.zeros((n,n),np.float32)
for z in range(0,8192,2048): b=np.array(alb[z:z+2048],np.float32)/255; A[z//2:z//2+1024]=b.reshape(1024,2,n,2,3).mean((1,3)); dark[z//2:z//2+1024]=b.mean(2).reshape(1024,2,n,2).min((1,3))
ir=np.load('src/naip1.npy',mmap_mode='r'); ND=np.zeros((n,n),np.float32)
for z in range(0,8192,2048): b=np.array(ir[z+256:z+256+2048,256:-256],np.float32); r=b[...,2];i=b[...,3]; v=(i-r)/np.maximum(i+r,20); ND[z//2:z//2+1024]=v.reshape(1024,2,n,2).mean((1,3))
lum=A.mean(2); sat=(A.max(2)-A.min(2))/np.maximum(A.max(2),.05); gy,gx=np.gradient(h,2.); sl=np.hypot(gx,gy); sls=G(sl,1.2); water=h<-.3
print('ndvi',np.round(np.percentile(ND,[5,25,50,75,95,99]),2),'rough',np.round(np.percentile(rough,[25,50,75,95]),3),'sat',np.round(np.percentile(sat,[10,50,90]),2),'lum',np.round(np.percentile(lum,[10,50,90]),2),'water %.1f%%'%(water.mean()*100))
rock=ss(.85,1.35,sls); rock=np.maximum(rock,ss(1.,3.5,cut)*ss(.6,1.,sl)); rgh=ss(.16,.42,G(rough,1.5)); scree=rgh*(1-rock)*ss(.12,.4,sls); ndg=G(ND,1.); base=float(np.median(ND))
D_=np.load('/tmp/aux.npy',mmap_mode='r')[0]; D_=np.array(D_[256:-256,256:-256],np.float32).reshape(n,2,n,2).mean((1,3))/255; lit=ss(.25,.45,cv2.erode(D_,np.ones((3,3)))); green=ss(base+.07,base+.24,ND)*lit; riv=ss(26,8,h)*ss(-.5,.6,h); green=np.where(h<40,green,green*.9); slick=ss(.36,.24,sat)*ss(.50,.62,G(lum,1.2))*(1-rock)*ss(base+.08,base+.02,ndg)*(h>20); sand=(1-rgh)*ss(.20,.07,G(sl,3))*(1-slick)*ss(.44,.56,G(lum,2)); sand=np.maximum(sand,ss(9,2,h)*ss(.3,.15,sls)*(1-green))
c=(np.clip(np.dstack([rock,slick,scree,sand]),0,1)*255+.5).astype(np.uint8); c.tofile(T+'ctrl.bin')
np.save('out/rock.npy',rock.astype(np.float32)); np.save('out/scree.npy',scree.astype(np.float32)); np.save('out/green.npy',green.astype(np.float32)); np.save('out/sand.npy',sand.astype(np.float32)); np.save('out/slick.npy',slick.astype(np.float32)); np.save('out/dark.npy',(G(lum,6)-dark).astype(np.float32)); np.zeros((n,n),np.float32).tofile('out/fld.bin'); np.save('out/moist.npy',green.astype(np.float32)); np.save('out/kind.npy',np.zeros((n,n),np.uint8)); np.zeros((n,n),np.float32).tofile('out/dens.bin')
if not os.path.exists('out/canopy.bin'): np.zeros((n,n),np.float32).tofile('out/canopy.bin')
# grass: sparse dry bunches on the soil, thick green along the river
gr=(.16+.30*ss(base+.01,base+.10,ndg))*(1-rock)*(1-slick*.9)*(1-scree*.5)*(1-sand*.75)*ss(.9,.6,sls); gr=np.maximum(gr,green*riv*1.0)*ss(.25,.8,h)*np.clip((rd-.9)/1.8+.3,0,1); gr=np.where(water,0,gr); v=np.zeros((n,n,4),np.uint8); v[...,3]=(np.clip(gr,0,1)*255).astype(np.uint8); v.tofile(T+'veg.bin')
b=lambda a:a.reshape(1024,4,1024,4).mean((1,3)); sf=np.full((1024,1024),1,np.uint8); sf[b(scree)>.35]=2; sf[b(sand)>.5]=3; sf[(b(slick)>.5)|(b(rock)>.5)]=4; sf.tofile(T+'surf.bin')
np.clip((h+150)/1600*65535+.5,0,65535).astype(np.uint16).tofile(T+'height.bin')
im=A*255*.9; im=im*(1-c[...,1:2]/255.)+np.array((235,235,235))*(c[...,1:2]/255.); im=im*(1-c[...,3:4]/255.)+np.array((60,220,250))*(c[...,3:4]/255.); im=im*(1-c[...,2:3]/255.*.8)+np.array((200,60,160))*(c[...,2:3]/255.*.8); im=im*(1-c[...,0:1]/255.)+np.array((40,40,40))*(c[...,0:1]/255.); g=(green[...,None]*.9); im=im*(1-g)+np.array((30,190,30))*g; cv2.imwrite('/tmp/l.jpg',cv2.resize(np.clip(im,0,255).astype(np.uint8),(1500,1500),interpolation=cv2.INTER_AREA))
