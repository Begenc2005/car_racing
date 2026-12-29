# where rock, scree, forest, meadow and fields lie; canopy; control textures
import numpy as np,cv2,pickle
from scipy.ndimage import gaussian_filter,distance_transform_edt,zoom,maximum_filter
n=4096; h=np.fromfile('out/land.bin',np.float32).reshape(n,n); rd=np.fromfile('out/rd.bin',np.float32).reshape(n,n); sed=np.fromfile('out/sed.bin',np.float32).reshape(n,n); flow=np.fromfile('out/flow.bin',np.float32).reshape(n,n); cut=np.fromfile('out/cut.bin',np.float32).reshape(n,n)
gy,gx=np.gradient(h,2.); sl=np.hypot(gx,gy); sls=gaussian_filter(sl,2); curv=gaussian_filter(h,6)-gaussian_filter(h,1.5)
rng=np.random.default_rng(11)
def fb(scales,seed):
    r=np.random.default_rng(seed); o=np.zeros((n,n),np.float32); t=0
    for s,a in scales: m=max(int(8192/s),4); q=r.standard_normal((m+3,m+3)).astype(np.float32); q=cv2.resize(q,(n+int(3*n/m),n+int(3*n/m)),interpolation=cv2.INTER_CUBIC)[:n,:n]; o+=q*a; t+=a*a
    return o/np.sqrt(t)
ss=lambda a,b,x:(lambda t:t*t*(3-2*t))(np.clip((x-a)/(b-a),0,1))
N1=fb(((900,1),(420,.8),(190,.6),(90,.45),(40,.3)),1); N2=fb(((600,1),(240,.7),(110,.5),(45,.35),(18,.25)),2); N3=fb(((120,1),(50,.7),(22,.5),(10,.35)),3)
rock=np.clip(ss(.94,1.30,sls+N3*.10+np.clip(curv*-.05,0,.2)),0,1); rock=np.maximum(rock,ss(1.2,3.2,cut)*ss(.55,.85,sl)); rock=np.maximum(rock,ss(820,1150,h+N1*60)*ss(.35,.7,sls)*.9)
shore=ss(3.2,.8,h)*(rd>2); rock=np.maximum(rock,ss(.30,.55,sls)*ss(9,1,h)*(h>-6))
lake=(np.hypot((np.arange(n)[None]*2-4095+980)/800,(np.arange(n)[:,None]*2-4095+130)/440)<1.25)
scree=ss(.4,.75,sls)*(1-rock)*ss(-.2,.9,N3*.6+N2*.4+gaussian_filter(rock,8)*1.6-.5); scree=np.maximum(scree,ss(3.0,7.,np.log1p(gaussian_filter(flow,1.))) *.8*ss(.05,.25,sls)); scree=np.maximum(scree,ss(1.6,.2,np.maximum(rd,0))*.0)
moist=np.clip(.5+.22*N2+ss(0,2.5,np.log1p(gaussian_filter(flow,3)))*.25-ss(.3,.9,sls)*.2+ss(220,20,h)*.12-ss(500,900,h)*.2,0,1)
# fields on the valley floor: long parcels with different crops
flat=ss(.24,.11,gaussian_filter(sl,8))*(h>28.6)*(h<165)*(rd>7); X,Z=np.meshgrid(np.arange(n)*2-4095.,np.arange(n)*2-4095.); a=.32+.12*np.sin(X/900)+.10*np.cos(Z/700); U=X*np.cos(a)+Z*np.sin(a); W=-X*np.sin(a)+Z*np.cos(a); iu=np.floor(U/170+.35*np.sin(W/310)); iw=np.floor(W/85+.3*np.sin(iu*2.1)); hs=np.modf(np.abs(np.sin(iu*127.1+iw*311.7)*43758.5453))[0]; fu=np.abs((U/170+.35*np.sin(W/310))-iu-.5)*2; fw=np.abs((W/85+.3*np.sin(iu*2.1))-iw-.5)*2; edge=np.minimum((1-fu)*85,(1-fw)*42)
fld=flat*ss(2.,5.,edge)*(~cv2.dilate((h<28.4).astype(np.uint8),np.ones((9,9))).astype(bool)); kind=np.where(hs<.30,0,np.where(hs<.55,1,np.where(hs<.72,2,np.where(hs<.86,3,4)))) # meadow, wheat, plough, vines, lavender
fld=np.where(kind==0,0,fld); fld*=ss(-.35,.15,gaussian_filter(N2,20)*1.6+gaussian_filter(N1,30)*.8+ss(110,40,h)*.35)*ss(.30,.18,sls)
# forest
dens=ss(-.55,.55,N1*.75+N2*.45+(moist-.5)*1.1+.18); dens*=ss(1.36,.98,sls)*ss(1020,780,h+N2*60)*ss(4.5,9,h); dens*=1-ss(.02,.3,flat*ss(-.7,.1,gaussian_filter(N2,20)*1.6+gaussian_filter(N1,30)*.8+ss(110,40,h)*.45))*.95; dens*=ss(.62,.3,rock); clear=ss(5.5,13+5*np.clip(N3,-1,1),rd); dens*=clear; dens*=(h>29.5)|~lake

import os
if os.path.exists('out/houses.npy'):
    Q=np.load('out/houses.npy'); m=np.ones((n,n),np.uint8); m[np.clip(((Q[:,3]+4096)/2).astype(int),0,n-1),np.clip(((Q[:,1]+4096)/2).astype(int),0,n-1)]=0; hd=cv2.distanceTransform(m,cv2.DIST_L2,5)*2.; dens*=ss(13,30+12*np.clip(N3,-1,1),hd); fld*=ss(16,24,hd)
dens[h<4]=0; dens=np.clip(dens,0,1); canopy=np.clip(gaussian_filter(dens,2.5)*1.05,0,1)
ctrl=np.dstack([rock,np.clip(gaussian_filter(dens,1.5)*1.15,0,1),np.clip(scree,0,1),moist]); c8=(np.clip(ctrl,0,1)*255+.5).astype(np.uint8)
veg=np.dstack([np.where(fld>.35,kind,0)*50,np.clip(fld,0,1)*255,np.clip((np.mod(a,np.pi))/np.pi,0,1)*255,np.clip(canopy,0,1)*255]).astype(np.uint8)
dens.astype(np.float32).tofile('out/dens.bin'); canopy.astype(np.float32).tofile('out/canopy.bin'); fld.astype(np.float32).tofile('out/fld.bin'); np.save('out/kind.npy',kind.astype(np.uint8)); np.save('out/moist.npy',moist.astype(np.float32)); np.save('out/rock.npy',rock.astype(np.float32)); np.save('out/scree.npy',scree.astype(np.float32))
b=lambda a:a.reshape(1024,4,1024,4).mean((1,3))
sf=np.zeros((1024,1024),np.uint8); D_=b(dens); sf[D_>.35]=1; sf[b(np.where(fld>.35,1.,0.))>.5]=1; sf[b(scree.astype(np.float32))>.45]=2; sf[b(rock.astype(np.float32))>.5]=4; sf[(b(h)<3.2)&(b(sls)<.45)]=3; sf[(b(h)>930)&(b(sls)<.8)]=5
import os; T='/home/claude/game/build_src/land/'; os.makedirs(T,exist_ok=True); c8.tofile(T+'ctrl.bin'); sf.tofile(T+'surf.bin'); veg.tofile(T+'veg.bin')
lo,hi=-150.,1450.; H16=np.clip((h-lo)/(hi-lo)*65535+.5,0,65535).astype(np.uint16); H16.tofile(T+'height.bin')
nr=np.dstack([-gx,-gy,np.ones_like(gx)]); nr/=np.linalg.norm(nr,axis=2,keepdims=True); (np.clip(nr[...,:2]*.5+.5,0,1)*255+.5).astype(np.uint8).tofile(T+'nrm.bin')
im=np.full((n,n,3),(60,110,90),np.float32); im=im*(1-ctrl[...,1:2])+np.array((35,60,35))*ctrl[...,1:2]; im=im*(1-ctrl[...,2:3])+np.array((120,130,140))*ctrl[...,2:3]; im=im*(1-ctrl[...,0:1])+np.array((150,155,165))*ctrl[...,0:1]
P=np.array([(60,110,90),(70,180,210),(50,75,105),(50,120,70),(170,90,130)],np.float32); f=fld[...,None]; im=im*(1-f)+P[kind]*f; im[rd<0]=(50,50,50); im[(h<0)]=(130,80,20); im[lake&(h<27)]=(140,100,40)
s=np.clip(nr@np.array([-.5,-.5,.7]),0,1)[...,None]; cv2.imwrite('/tmp/l.jpg',cv2.resize(np.clip(im*(.4+.95*s),0,255).astype(np.uint8),(1640,1640),interpolation=cv2.INTER_AREA)); print('forest km2 %.1f fields %.2f rock %.1f'%((dens.sum()*4e-6),(fld>.5).sum()*4e-6,(rock>.5).sum()*4e-6))
