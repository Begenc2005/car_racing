import cv2,numpy as np
a=cv2.imread('/home/claude/assets/raw/sky/k07_4k.hdr',-1).astype(np.float32); h,w=a.shape[:2]; a=np.roll(a,int(round((130/360+.5-.5996)*w)),1)
el=(90-(np.arange(h)+.5)/h*180)[:,None]; l=a.mean(-1); f=(np.maximum(l,.02)/.31)**.85   # more depth between cloud and open sky
b=a*f[...,None]/.31*.0098; g=b.mean(-1,keepdims=True); b=g+(b-g)*1.25; b*=np.array([1.12,1.0,.86])   # BGR: cooler
glow=np.exp(-np.maximum(el,0)/7.5)[...,None]*np.array([.0060,.0066,.0088])*(.75+.5*np.clip(cv2.GaussianBlur(l,(0,0),25)/.31,0,1.6)[...,None]); b=b+glow
b=np.minimum(b,6.)
hz=b[h//2-10:h//2].mean((0,1)); t=np.clip(-el/6.,0,1)[...,None]; b=b*(1-t)+np.array([.0135,.0105,.0085])*t
cv2.imwrite('/home/claude/game/assets/hdri/sky_night.hdr',np.maximum(b,0).astype(np.float32)); print(b[:h//2].mean((0,1))[::-1],b.max(), 'old',cv2.imread('/home/claude/build/sky_night_old.hdr',-1)[:768].mean((0,1))[::-1])
v=np.clip(b*1.5*3.4*1.1,0,None); v=v/(1+v*.6); cv2.imwrite('/tmp/c.jpg',cv2.resize(np.clip(v,0,1)**(1/2.2)*255,(1800,900),interpolation=cv2.INTER_AREA))
