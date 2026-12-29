# long drooping spruce boughs composed from scanned fir twigs: colour, normal, cavity
import cv2,numpy as np
A=cv2.imread('/home/claude/game/assets/tex/tF.png',-1).astype(np.float32); D=cv2.imread('/home/claude/game/assets/tex/tF_d.png',-1).astype(np.float32)[...,:3]
if D.shape[0]!=2048: D=cv2.resize(D,(2048,2048))
cells=[(0,0),(0,1),(1,2),(1,3),(2,0),(2,3),(3,0)]; # sprays with a clear direction
ang={(0,0):180,(0,1):180,(1,2):150,(1,3):180,(2,0):0,(2,3):0,(3,0):0} # where the stem comes from (deg, image space): approximated by trying both
rng=np.random.default_rng(4); W,H=1024,512; out=np.zeros((2048,2048,4),np.float32); dn=np.full((2048,2048,3),(255,128,128),np.float32) # BGR: b=cavity g=ny r=nx
def sprite(c):
    y,x=c; s=A[y*512:(y+1)*512,x*512:(x+1)*512]; n=D[y*512:(y+1)*512,x*512:(x+1)*512]; return s,n
def stamp(img,nr,dep,s,n,px,py,ang,sc,mir,shade):
    if mir: s=s[::-1]; n=n[::-1].copy(); n[...,1]=255-n[...,1]
    c,si=np.cos(ang),np.sin(ang); M=np.array([[c*sc,-si*sc,px-(c*256-si*256)*sc],[si*sc,c*sc,py-(si*256+c*256)*sc]],np.float32)
    a=cv2.warpAffine(s,M,(W,H),flags=cv2.INTER_AREA if sc<.7 else cv2.INTER_LINEAR); m=cv2.warpAffine(n,M,(W,H),flags=cv2.INTER_LINEAR,borderValue=(255,128,128))
    nx=m[...,2]/127.5-1; ny=-(m[...,1]/127.5-1); rx=nx*c-ny*si; ry=nx*si+ny*c; k=np.clip((a[...,3:]/255-.35)*3,0,1); img[...,:3]=img[...,:3]*(1-k)+a[...,:3]*shade*k; img[...,3:]=np.maximum(img[...,3:],a[...,3:]); nr[...,2:3]=nr[...,2:3]*(1-k)+((rx*.5+.5)*255)[...,None]*k; nr[...,1:2]=nr[...,1:2]*(1-k)+((-ry*.5+.5)*255)[...,None]*k; nr[...,0:1]=nr[...,0:1]*(1-k)+m[...,0:1]*(shade)*k
for v in range(8):
    img=np.zeros((H,W,4),np.float32); nr=np.full((H,W,3),(200,128,128),np.float32); n=24 if v<6 else 19
    # stem
    yy,xx=np.mgrid[0:H,0:W]; bend=lambda x:H/2+(x/W-.5)**2*30*(1 if v%2 else -1); st=np.abs(yy-bend(xx)); k=np.clip(5.5*(1-xx/W*.75)-st,0,1)*(xx<W*.93); img[...,:3]=np.array([38,54,72])*(k[...,None]); img[...,3]=k*255
    L=[]
    for i in range(n):
        t=(i+rng.uniform(-.3,.3))/n; 
        for sd in(-1,1): L.append((t,sd))
    L.sort(key=lambda q:-q[0]); 
    for lay,(sh,off) in enumerate(((.60,.0),(1.02,.5))):
        for t,sd in L:
            if rng.random()<(.22,.40)[lay]: continue
            x=40+(t+off/n)*W*.86; size=(1-t)**.80*.50+.13; size*=min(1,.40+t*3.0); sc=size*rng.uniform(.62,.85)*(1.15 if lay==0 else 1.); a=sd*np.radians(rng.uniform(34,58)*(1-.45*t)); c=cells[rng.integers(len(cells))]; s,nm=sprite(c); base=np.radians({(0,0):0,(0,1):0,(1,2):25,(1,3):15,(2,0):180,(2,3):180,(3,0):180}[c]); l=256*sc*.78; stamp(img,nr,None,s,nm,x+np.cos(a)*l,bend(x)+np.sin(a)*l*.95,a+base,sc,rng.random()<.5,sh*rng.uniform(.88,1.1))
    # tip
    s,nm=sprite((0,0)); stamp(img,nr,None,s,nm,W-150,bend(W-150),0,.42,False,1.)
    e=np.minimum(np.minimum(xx,W-1-xx),np.minimum(yy,H-1-yy)); img[...,3]*=np.clip((e-3)/6,0,1); r,c=divmod(v,2); out[r*H:(r+1)*H,c*W:(c+1)*W]=img; dn[r*H:(r+1)*H,c*W:(c+1)*W]=nr
# colour bleed under the transparent parts
a=out[...,3:]/255; col=out[...,:3]; b=col*a; w=a.copy()
for s in(3,9,27,81): bb=cv2.GaussianBlur(b,(0,0),s); ww=cv2.GaussianBlur(w,(0,0),s)[...,None]; fill=bb/np.maximum(ww,1e-3); col=np.where((a<.05)&(ww>.02),fill,col); 
hsv=cv2.cvtColor(np.clip(col,0,255).astype(np.uint8),cv2.COLOR_BGR2HSV).astype(np.float32); green=hsv[...,0]>24; hsv[...,0]=np.where(green,hsv[...,0]+9,hsv[...,0]); hsv[...,1]=np.clip(hsv[...,1]*.80,0,255); hsv[...,2]=np.clip(hsv[...,2]*.62,0,255); col=cv2.cvtColor(np.clip(hsv,0,255).astype(np.uint8),cv2.COLOR_HSV2BGR); col=np.clip(col*np.array([1.0,1.0,.90]),0,255)
O='/home/claude/game/assets/tex/'; cv2.imwrite(O+'tS.png',np.dstack([col,out[...,3]]).astype(np.uint8)); cv2.imwrite(O+'tS_d.png',np.clip(dn,0,255).astype(np.uint8)); bk=cv2.imread('/home/claude/game/assets/tex/tF_bark.jpg'); cv2.imwrite(O+'tS_bark.jpg',bk)
p=np.dstack([col,out[...,3]]); q=p[...,:3]*(p[...,3:]/255)+(1-p[...,3:]/255)*150; cv2.imwrite('/tmp/t.jpg',cv2.resize(q,(1400,1400),interpolation=cv2.INTER_AREA)); print('cover',(p[...,3]>115).mean())
