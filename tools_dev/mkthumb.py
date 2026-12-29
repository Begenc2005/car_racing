import cv2,numpy as np
import sys
for id in (sys.argv[1:] or "kestrel vulcan sovereign meltem akhal nocturne falcone toygar vesper basilisk solaris samum alabay gaplan jeren".split()):
    rd=lambda k: np.mean([cv2.imread(f'/tmp/th_{id}_{k}_{j}.png').astype(np.float32) for j in range(9)],0); b=rd(0); w=rd(1); d=(w-b).max(-1); a=1-np.clip(d/max(d[5,5],1),0,1); a=np.where(a<.03,0,a); c=np.clip(b/np.maximum(a,.05)[...,None],0,255)
    c=255*np.clip(c/255*1.12,0,1)**.86; ys,xs=np.where(a>.1); x0,x1,y0,y1=xs.min()-8,xs.max()+8,ys.min()-6,ys.max()+6; W=x1-x0; h0=y1-y0; W2=max(W,int(h0/.40)); xc=(x0+x1)//2; pad=max(0,W2-1280)//2+2; a=np.pad(a,((0,0),(pad,pad))); c=np.pad(c,((0,0),(pad,pad),(0,0))); x0=xc+pad-W2//2; x1=x0+W2; W=W2; H=int(W*.40); cy=(y0+y1)//2; y0=max(cy-H//2,0); y1=y0+H
    o=np.dstack([c,a*255])[y0:y1,x0:x1]; pm=o.copy(); pm[...,:3]*=o[...,3:]/255; r=cv2.resize(pm,(420,168),interpolation=cv2.INTER_AREA); r[...,:3]=r[...,:3]/np.maximum(r[...,3:]/255,.02); cv2.imwrite(f'/home/claude/game/assets/ui/car_{id}.png',np.clip(r,0,255).astype(np.uint8))
    g=np.full((168,420,3),40,np.float32); al=r[...,3:]/255; cv2.imwrite(f'/tmp/tv_{id}.png',g*(1-al)+np.clip(r[...,:3],0,255)*al)
