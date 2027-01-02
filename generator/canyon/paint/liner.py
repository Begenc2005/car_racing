# an old airliner that stood forty years in the desert: faded white over bare metal, two stripes, its own made-up airline name
import numpy as np,cv2
from PIL import Image,ImageDraw,ImageFont
from scipy.ndimage import gaussian_filter,map_coordinates
D='/home/claude/game/assets/decor/'; z=np.load('/tmp/al.npz'); P,N,U,I=[z[k] for k in 'PNUI']; n=2048
import os,shutil
if not os.path.exists('/home/claude/canyon/out/liner_a0.png'): shutil.copy(D+'airliner_a.png','/home/claude/canyon/out/liner_a0.png'); shutil.copy(D+'airliner_s.png','/home/claude/canyon/out/liner_s0.png')
A0=cv2.imread('/home/claude/canyon/out/liner_a0.png',-1); S0=cv2.resize(cv2.imread('/home/claude/canyon/out/liner_s0.png',-1),(n,n),interpolation=cv2.INTER_LINEAR)
pos=np.zeros((n,n,3),np.float32); nor=np.zeros((n,n,3),np.float32); cov=np.zeros((n,n),bool); px=U*n-.5
for t in I:
    a=px[t]; lo=np.maximum(np.floor(a.min(0)).astype(int)-2,0); hi=np.minimum(np.ceil(a.max(0)).astype(int)+3,n); X,Y=np.meshgrid(np.arange(lo[0],hi[0]),np.arange(lo[1],hi[1]))
    d=(a[1,1]-a[2,1])*(a[0,0]-a[2,0])+(a[2,0]-a[1,0])*(a[0,1]-a[2,1])
    if abs(d)<1e-9: continue
    u=((a[1,1]-a[2,1])*(X-a[2,0])+(a[2,0]-a[1,0])*(Y-a[2,1]))/d; v=((a[2,1]-a[0,1])*(X-a[2,0])+(a[0,0]-a[2,0])*(Y-a[2,1]))/d; w=1-u-v; e=1.6/max(np.abs(a-a.mean(0)).max(),1.); m=(u>-e)&(v>-e)&(w>-e); inn=(u>=0)&(v>=0)&(w>=0)
    m&=inn|~cov[Y,X]
    if not m.any(): continue
    y,x=Y[m],X[m]; q=np.stack([u[m],v[m],w[m]],1); pos[y,x]=q@P[t]; nor[y,x]=q@N[t]; cov[y,x]|=inn[m]
x,y,zz=pos[...,0],pos[...,1],pos[...,2]; nor/=np.linalg.norm(nor,axis=2,keepdims=True)+1e-6; used=np.abs(pos).sum(2)>0
rng=np.random.default_rng(4); V=[gaussian_filter(rng.standard_normal((96,96,192)),s,mode='wrap') for s in(1.,2.5)]; V=[(v-v.mean())/v.std() for v in V]
def ns(f,k=0,st=(1,1,1)): return map_coordinates(V[k],[(x*f*st[0])%96,(y*f*st[1])%96,(zz*f*st[2])%192],order=1,mode='wrap')
ss=lambda a,b,v:(lambda t:t*t*(3-2*t))(np.clip((v-a)/(b-a),0,1))
yc=5.6; r=np.hypot(x,y-yc); body=(r<3.05)&(zz>-32)&(np.abs(x)<3.0)&~((np.abs(x)<.45)&(y>8.35)); fin=(np.abs(x)<.7)&(y>8.2)&(zz<-18); wing=~body&~fin
alu=np.array([.50,.50,.49]); white=np.array([.735,.72,.675]); c=np.broadcast_to(alu,(n,n,3)).copy(); c*= (1+.06*ns(2.))[...,None]; met=np.full((n,n),.72); ro=np.full((n,n),.46)+.06*ns(3.)
# panels of slightly different metal, with their joints
pz=np.floor(zz/1.9+.0); ang=np.arctan2(x,y-yc); pa=np.floor(ang/.52); h=np.abs(np.sin(pz*127.1+pa*311.7)*43758.5)%1; c=np.where(body[...,None],c*(.90+.2*h)[...,None],c); pw=np.floor(x/1.6); pl=np.floor(zz/1.3); h2=np.abs(np.sin(pw*91.7+pl*47.3)*43758.5)%1; c=np.where(wing[...,None],c*(.92+.16*h2)[...,None],c)
paint=(body&(y>yc-.25))|fin; peel=ss(1.05,1.75,ns(1.1)+.55*ns(4.)+.5*ss(.3,1,nor[...,1])); k=paint*(1-peel)
c=c*(1-k[...,None])+white*(1+.035*ns(.7,1))[...,None]*k[...,None]; met=met*(1-k); ro=ro*(1-k)+(.62)*k
O=np.array([.50,.17,.055]); B=np.array([.17,.075,.045]); ten=lambda a,b:((y>a)&(y<b))
for a,b,co in((yc-.30,yc+.05,B),(yc+.08,yc+.42,O)):
    m=body&ten(a,b)&(np.abs(x)>1.2)&(peel<.5)&(ns(6.)+.4*ns(1.5)<1.35); c[m]=co*(1+.12*ns(1.2)[m])[:,None]
d=(zz+24)*.62+(y-8.4)*-.55; m=fin&(peel<.6); c[m&(np.abs(d%3.2-.8)<.62)&(y<15.6)]=O; c[m&(np.abs(d%3.2-1.85)<.30)&(y<15.6)]=B
# windows, doors, cockpit
side=np.abs(x)>1.6; wy=yc+.80; wz=(zz%.52)-.26; W=body&side&(zz>-19.5)&(zz<25.5)&(np.abs(y-wy)<.20)&(np.abs(wz)<.125)&~((np.abs(zz-2.)<.9)); glass=W.copy()
rim=body&side&(zz>-19.5)&(zz<25.5)&(np.abs(y-wy)<.245)&(np.abs(wz)<.165)&~W&~((np.abs(zz-2.)<.9)); c[rim]=c[rim]*.82
for dz in(26.6,2.,-20.6):
    a,b=np.abs(zz-dz),np.abs(y-(yc+.35)); e=body&side&(np.maximum(a/.46,b/.98)<1.)&(np.maximum(a/.425,b/.955)>1.); c[e]*=.30
g=(y>yc+.62)&(y<yc+1.28)&(zz>28.0)&(zz<30.6)&body; fr=((ang*3.2)%1.<.09); glass|=g&~fr&(nor[...,1]<.9)
c[glass]=[.020,.022,.026]; met[glass]=0; ro[glass]=.22+.2*ss(-.5,1.5,ns(1.5))[glass]
# faded name over the windows, readable on both sides
H=110; f=ImageFont.truetype('/home/claude/game/assets/fonts/Rajdhani-Bold.ttf',150); im=Image.new('L',(1500,220)); dr=ImageDraw.Draw(im); dr.text((20,20),'MERIDIAN AIRWAYS',font=f,fill=255); bb=im.getbbox(); T=np.asarray(im.crop(bb))/255.; L=13.5; hh=.95; z0=22.0
u=np.where(x>0,z0-zz,zz-(z0-L))/L; 
pass; v=(yc+1.28+hh-y)/hh; ok=body&(np.abs(x)>.9)&(u>0)&(u<1)&(v>0)&(v<1); tx=map_coordinates(T,[np.clip(v,0,1)*(T.shape[0]-1),np.clip(u,0,1)*(T.shape[1]-1)],order=1); k=ok*tx*(1-.8*ss(.5,1.3,ns(2.2)+.5*ns(7.))); c=c*(1-k[...,None])+B*k[...,None]
# age: rain streaks under windows and joints, rust, dirt below
st=ns(5.,0,(1,.06,1)); dirt=body*ss(.2,1.8,st)*ss(yc+.9,yc-.4,y)*.55+ss(.6,2.,ns(1.3))*.25+wing*ss(.5,1.8,ns(3.,0,(1,1,.10)))*.35; c=c*(1-.55*dirt[...,None])+np.array([.26,.135,.07])*(.55*dirt[...,None]); ro=np.clip(ro+.25*dirt,0,1); met*=1-.7*np.clip(dirt,0,1)
j1=body&(np.abs((zz/1.9)%1-.5)>.494); c[j1]*=.62; j2=wing&((np.abs((x/1.6)%1-.5)>.490)|(np.abs((zz/1.3)%1-.5)>.490)); c[j2]*=.72
old=A0[...,:3].max(2)>45; tyre=wing&(y<1.1); c[tyre]=np.array([.05,.047,.045])*(1+.2*ns(2.))[tyre][:,None]; met[tyre]=0; ro[tyre]=.95
c=np.clip(c,0,1); srgb=np.where(c<.0031308,c*12.92,1.055*c**(1/2.4)-.055); out=A0.copy(); out[...,:3]=np.where(used[...,None],srgb[...,::-1]*255,out[...,:3]).astype(np.uint8); s=S0.copy(); s[...,0]=np.where(used,np.clip(ro,0,1)*255,s[...,0]); s[...,3]=np.where(used,np.clip(met,0,1)*255,s[...,3])
cv2.imwrite(D+'airliner_a.png',out); cv2.imwrite(D+'airliner_s.png',cv2.resize(s,(1024,1024),interpolation=cv2.INTER_AREA)); cv2.imwrite('/tmp/x.jpg',out[500:1100,280:800,:3]); print('painted',used.mean().round(3))
