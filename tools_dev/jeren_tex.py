# textures of the desert car: lettering and badges out, number plate of our own, paint mask for free colours
import cv2,numpy as np
from PIL import Image,ImageDraw,ImageFont
D='/home/claude/assets/raw/new/baja/'; O=D+'fix/'; G='/home/claude/game/assets/cars/skin/'
rd=lambda i: cv2.imread(D+'%d.png'%i,-1)
def lum(a): return a[...,:3].astype(np.float32)@np.float32([.114,.587,.299])
# --- body
a=rd(20)[...,:3]; m=np.zeros(a.shape[:2],np.uint8); L=lum(a)
for x0,x1,y0,y1 in((130,180,38,84),(150,188,94,160),(190,206,546,610),(360,394,650,718),(338,388,718,766),(404,422,798,836),(855,875,655,695),(0,0,0,0)):
    if x1>x0: r=L[y0:y1,x0:x1]; md=np.median(r); m[y0:y1,x0:x1]=np.where(r<md-5,255,0)
m=cv2.dilate(m,np.ones((3,3),np.uint8)); a=cv2.inpaint(a,m,5,cv2.INPAINT_TELEA)
f=a.astype(np.float32); g=f[...,1]-f[...,2]; L=lum(a); w=np.clip((g+7)/11,0,1)*np.clip((L-46)/16,0,1)*np.clip((118-L)/14,0,1); w=cv2.GaussianBlur(w,(0,0),.7); md=[float(np.median(f[...,k][w>.9])) for k in range(3)]; print('paint base bgr',md,'share',w.mean())
cv2.imwrite(G+'jeren_a.png',np.dstack([a,(w*255).astype(np.uint8)])); cv2.imwrite(G+'jeren_n.png',rd(22)[...,:3]); cv2.imwrite(G+'jeren_r.png',rd(21)[...,:3])
# --- wheels and spare wheel: tyre lettering
for ia,im,inn in((3,4,5),(9,10,11)):
    n=rd(inn)[...,:3].astype(np.int32); k=(np.abs(n-np.array([255,128,128])).max(2)>14).astype(np.uint8)*255; a=rd(ia)[...,:3]; L=lum(a)
    if ia==9:     # printed ring only: bright strokes on the black wall
        y,x=np.mgrid[0:1024,0:1024]; r=np.hypot(x-692,y-254); k=((r>86)&(r<135)&(L>34)).astype(np.uint8)*255
    else:
        for cx,cy in((388,404),(634,404),(388,860),(634,860)): y,x=np.mgrid[0:1024,0:1024]; r=np.hypot(x-cx,y-cy); k|=((r>40)&(r<58)&(L>np.median(L[(r>40)&(r<58)])+10)).astype(np.uint8)*255
    k=cv2.dilate(k,np.ones((3,3),np.uint8)); e=a.astype(np.int32); gr=(e[...,1]>e[...,2]+4)&(e[...,1]>e[...,0]+4); a=a.copy(); a[gr]=np.clip(lum(a)[gr][:,None]*np.array([1.12,1.02,.98])*.95,0,255).astype(np.uint8); cv2.imwrite(O+'%d.png'%ia,cv2.inpaint(a,k,4,cv2.INPAINT_TELEA)); cv2.imwrite(O+'%d.png'%im,cv2.inpaint(rd(im)[...,:3],k,4,cv2.INPAINT_TELEA)); nn=rd(inn)[...,:3].copy(); nn[k>0]=(255,128,128); cv2.imwrite(O+'%d.png'%inn,nn)
# --- number plate
a=rd(32)[...,:3]; L=lum(a); b=(L>110).astype(np.uint8); b[300:]=0; b[:,170:]=0; ys,xs=np.where(cv2.morphologyEx(b,cv2.MORPH_OPEN,np.ones((9,9),np.uint8))>0); x0,x1,y0,y1=xs.min(),xs.max(),ys.min(),ys.max(); print('plate',x0,x1,y0,y1)
h,wd=y1-y0+1,x1-x0+1; im=Image.new('RGB',(h*4,wd*4),(196,196,190)); d=ImageDraw.Draw(im); F='/home/claude/game/assets/fonts/'; import glob; fn=[x for x in glob.glob(F+'*.ttf') if 'Bold' in x][0]
d.rounded_rectangle((14,14,h*4-14,wd*4-14),22,outline=(30,30,34),width=7); t='AG 07'; ft=ImageFont.truetype(fn,int(wd*4*.62)); q=d.textbbox((0,0),t,font=ft); d.text(((h*4-q[2]-q[0])/2,(wd*4-q[3]-q[1])/2),t,font=ft,fill=(24,24,28))
p=cv2.cvtColor(np.array(im),cv2.COLOR_RGB2BGR); p=cv2.resize(p,(h,wd),interpolation=cv2.INTER_AREA); p=cv2.rotate(cv2.flip(cv2.rotate(p,cv2.ROTATE_90_COUNTERCLOCKWISE),0),cv2.ROTATE_180)
o=a[y0:y1+1,x0:x1+1].astype(np.float32); dirt=np.clip(cv2.GaussianBlur(np.where(lum(a[y0:y1+1,x0:x1+1])>110,lum(a[y0:y1+1,x0:x1+1]),190),(0,0),5)/190,0,1.05)[...,None]; a[y0:y1+1,x0:x1+1]=np.clip(p*dirt,0,255); cv2.imwrite(O+'32.png',a); nn=rd(34)[...,:3].copy(); nn[y0+3:y1-3,x0+3:x1-3]=(255,128,128); cv2.imwrite(O+'34.png',nn)
S=[cv2.imread(G+'jeren_a.png')[...,:3],cv2.cvtColor((w*255).astype(np.uint8),cv2.COLOR_GRAY2BGR),cv2.imread(O+'3.png'),cv2.imread(O+'9.png'),cv2.imread(O+'32.png')]; cv2.imwrite('/tmp/t.jpg',np.hstack([cv2.resize(s,(600,600),interpolation=cv2.INTER_AREA) for s in S]))
