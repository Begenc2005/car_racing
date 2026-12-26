# storm clouds for the rain, a burning sky for the dusk: same light on the street as before, far more to look at
import cv2,numpy as np
R='/home/claude/assets/raw/sky/'; B='/home/claude/build/'; G='/home/claude/game/assets/hdri/'
def irr(a): h,w=a.shape[:2]; el=np.pi/2-(np.arange(h)+.5)/h*np.pi; k=np.clip(np.sin(el),0,None)*np.cos(el); return (np.minimum(a,60).mean(1)*k[:,None]).sum(0)/k.sum()
def make(t,src,az,contrast,tint,keep):
    a=cv2.imread(R+src+'_4k.hdr',-1).astype(np.float32); o=cv2.imread(B+'sky_%s_old.hdr'%t,-1).astype(np.float32); h,w=a.shape[:2]
    if az is not None: l=cv2.GaussianBlur(np.minimum(a.mean(-1)[:h//2+20],50),(0,0),40); u=np.unravel_index(l.argmax(),l.shape)[1]/w; a=np.roll(a,int(round((az/360-u)*w)),1); print('bright at',u)
    l=a.mean(-1,keepdims=True); m=np.median(l[:h//2]); a=a*(l/m)**contrast; i0=irr(a); i1=irr(o); s=i1.mean()/i0.mean(); g=a.mean(-1,keepdims=True); sat=1+(tint-1)*np.clip(1.5-g*s/2.,0,1)-.35*np.clip(g*s/6.-.3,0,1); a=np.maximum(g+(a-g)*sat,g*.25)*s*keep; c=(i1/i1.mean())/(irr(a)/irr(a).mean()); a*=1+(c-1)*.45
    el=(90-(np.arange(h)+.5)/h*180)[:,None,None]; hz=np.median(a[h//2-60:h//2-8].reshape(-1,3),0); t_=np.clip(-el/5.,0,1); a=a*(1-t_)+hz*.45*t_; a=np.maximum(a,0).astype(np.float32); cv2.imwrite(G+'sky_%s.hdr'%t,a); print(t,'irr old',i1,'new',irr(a)); return a,o
for t,src,az,co,ti,ke,ex in(('overcast','overcast_soil_puresky',212.5,.55,1.05,.92,.8*1.3),('dusk','belfast_sunset_puresky',217.4,.12,1.22,1.,.42*2.05)):
    a,o=make(t,src,az,co,ti,ke); r=[]
    for q in(o,a): v=np.clip(q*ex*1.1,0,None); v=v/(1+v*.55); r.append(cv2.resize((np.clip(v,0,1)**(1/2.2)*255).astype(np.uint8),(1800,900),interpolation=cv2.INTER_AREA)[:500])
    cv2.imwrite('/tmp/sk_%s.jpg'%t,np.vstack(r))
