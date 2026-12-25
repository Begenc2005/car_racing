# tyre textures: u = once round the wheel, v 0..0.45 side wall (bead -> shoulder), 0.45..1 tread (outer shoulder -> inner shoulder)
import numpy as np, cv2, math
from PIL import Image,ImageDraw,ImageFont
W,H=4096,1024; O='/home/claude/game/assets/cars/tyre/'; import os; os.makedirs(O,exist_ok=True)
S=2; w,h=W*S//1,H*S
hm=np.zeros((h,w),np.float32); alb=np.full((h,w),0.5,np.float32)
sw=int(h*.45)
# --- side wall: concentric steps, fine radial knurling, lettering
r=np.linspace(0,1,sw,dtype=np.float32)[:,None]
base=0.35+0.10*np.exp(-((r-.10)/.03)**2)+0.16*np.exp(-((r-.20)/.012)**2)+0.10*np.exp(-((r-.93)/.03)**2)
hm[:sw]=base
u=np.arange(w,dtype=np.float32)[None,:]/w
kn=(np.sin(u*2*np.pi*720)>0).astype(np.float32)*.05
band=((r>.80)&(r<.90)).astype(np.float32)+((r>.235)&(r<.275)).astype(np.float32)
hm[:sw]+=kn*band
im=Image.new('L',(w,sw),0); d=ImageDraw.Draw(im); F='/home/claude/assets/fonts/'; fs=[f for f in os.listdir(F) if f.lower().endswith(('.ttf','.otf'))]; print(fs)
big=[f for f in fs if 'russo' in f.lower()] or fs; bf=ImageFont.truetype(F+big[0],int(sw*.30)); sf=ImageFont.truetype(F+big[0],int(sw*.105)); xs=ImageFont.truetype(F+big[0],int(sw*.06))
def put(txt,f,cx,cy,sx=1.0):
    b=d.textbbox((0,0),txt,font=f); t=Image.new('L',(b[2]-b[0]+8,b[3]-b[1]+8),0); ImageDraw.Draw(t).text((4-b[0],4-b[1]),txt,font=f,fill=255)
    t=t.resize((int(t.width*sx),t.height)).transpose(Image.FLIP_TOP_BOTTOM); im.paste(t,(int(cx-t.width/2),int(cy*sw-t.height/2)),t)     # outer rim of the tyre = larger v
for k in range(2):
    c=w*(k+.5)/2; put('MERIDIAN',bf,c-w*.075,.56,.66); put('APEX-R',bf,c+w*.062,.56,.66); put('285/30 ZR20 (99Y)',sf,c+w*.165,.62,.6); put('TUBELESS RADIAL',xs,c+w*.165,.46,.6); put('EXTRA LOAD   MADE IN MERIDIAN CITY',xs,c-w*.19 if k else c-w*.19+0,.50,.6)
L=np.asarray(im,np.float32)/255; L=cv2.GaussianBlur(L,(0,0),1.3); hm[:sw]+=L*.24; alb[:sw]+=L*.10
# --- tread
th=h-sw; N=60; pw=w/N; y=np.linspace(0,1,th,dtype=np.float32)[:,None]; x=(np.arange(w,dtype=np.float32)[None,:]%pw)/pw
t=np.ones((th,w),np.float32)
def groove(mask,depth): 
    global t; t=np.minimum(t,1-mask*depth)
def line(pos,half,soft=.004): return np.clip((half-np.abs(y-pos))/soft,0,1)
for p,hw in((.24,.020),(.50,.024),(.76,.020)): groove(np.repeat(line(p,hw),w,1),1.0)
def slant(y0,y1,sl,ph,hwid,curve=0.0):
    m=((y>y0)&(y<y1)).astype(np.float32); q=(x+ph+sl*(y-y0)+curve*(y-y0)**2)%1.0; q=np.minimum(q,1-q); return m*np.clip((hwid-q)/.03,0,1)
groove(slant(.00,.175,.9,.0,.085,1.2),.85); groove(slant(.825,1.0,-.9,.35,.085,1.2),.85)
groove(slant(.275,.42,1.6,.2,.055),.7); groove(slant(.58,.725,-1.6,.6,.055),.7)
groove(slant(.03,.15,.9,.5,.018,1.2),.45); groove(slant(.85,.97,-.9,.85,.018,1.2),.45); groove(slant(.30,.46,1.6,.7,.014),.45); groove(slant(.54,.70,-1.6,.1,.014),.45)
hm[sw:]=t*.62; alb[sw:]=.36+.20*t
rng=np.random.default_rng(3); n=rng.random((h//2,w//2),dtype=np.float32); n=cv2.resize(cv2.GaussianBlur(n,(0,0),1.2),(w,h)); hm+=(n-.5)*.03
# dust in the wall steps, worn clean tread
big=cv2.resize(rng.random((16,64),dtype=np.float32),(w,h),interpolation=cv2.INTER_CUBIC); alb+= (big-.5)*.07
hm=cv2.resize(hm,(W,H),interpolation=cv2.INTER_AREA); alb=cv2.resize(alb,(W,H),interpolation=cv2.INTER_AREA)
gx=(np.roll(hm,-1,1)-np.roll(hm,1,1))*3.2; gy=np.gradient(hm,axis=0)*2*3.2; nz=np.ones_like(hm); l=np.sqrt(gx*gx+gy*gy+1)
nm=np.dstack([(.5-.5*gx/l),(.5+.5*gy/l),(.5+.5*nz/l)]); cv2.imwrite(O+'tyre_n.png',(nm[:,:,::-1]*255+.5).astype(np.uint8))
a=np.clip(alb,0,1); c=np.dstack([a*62*1.02,a*62,a*62]).clip(0,255).astype(np.uint8); cv2.imwrite(O+'tyre_a.png',c)
rough=np.clip(.93-.20*L_ if False else np.full_like(hm,.86),0,1); rough[:int(H*.45)]=.74; rough[int(H*.45):]=np.where(hm[int(H*.45):]>.5,.88,.95)
orm=np.dstack([np.zeros_like(hm),rough,np.clip(.25+hm*1.25,0,1)]); cv2.imwrite(O+'tyre_orm.png',(orm*255).astype(np.uint8))
