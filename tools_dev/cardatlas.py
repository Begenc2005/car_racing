# 16 meadow cards -> one colour and one normal/shade sheet; colour bleeds outwards under the transparent parts
import cv2,numpy as np
D='/home/claude/build/gcards/'; O='/home/claude/game/assets/tex/'; A=np.zeros((1024,2048,4),np.float32); N=np.zeros((1024,2048,3),np.float32)
for r in range(4):
    for c in range(4):
        R=lambda k: cv2.imread(D+'c%d_%d_%d.png'%(r,c,k),-1).astype(np.float32)/255
        a,n,o=R(0),R(1),R(2); al=a[...,3:]; f=lambda x: cv2.resize(x,(512,256),interpolation=cv2.INTER_AREA); pm=f(np.dstack([a[...,:3]*al,al])); nn=f(n[...,:3]*al); oo=f(o[...,:1]*al)
        if pm.ndim==2: pm=pm[...,None]
        w=pm[...,3:]; col=pm[...,:3]; b=col.copy(); bw=w.copy(); bn=np.dstack([nn,oo.reshape(256,512,1)]); 
        for s in (2,4,8,16,40):
            k=cv2.GaussianBlur(w,(0,0),s)[...,None]; g=cv2.GaussianBlur(col,(0,0),s); gn=cv2.GaussianBlur(np.dstack([nn,oo.reshape(256,512,1)]),(0,0),s); q=np.clip(1-bw*4,0,1)*(k>1e-4); b+=g*q*.02; bw+=k*q*.02; bn+=gn*q*.02
        cc=b/np.maximum(bw,1e-4); m=bn/np.maximum(bw,1e-4); y,x=r*256,c*512
        e=np.clip(np.minimum(np.arange(512),511-np.arange(512))/22.,0,1)[None,:,None]; t=np.clip(np.arange(256)/10.,0,1)[:,None,None]
        A[y:y+256,x:x+512]=np.dstack([cc,np.clip(w*1.12,0,1)*e*t]); N[y:y+256,x:x+512]=np.dstack([m[...,3],m[...,1]*0+.5,m[...,2]])     # bgr: b = shade, r = sideways part of the normal
L=((A[...,:3]+.055)/1.055)**2.4; w=A[...,3]>.6; mean=[float(L[...,k][w].mean()) for k in (2,1,0)]; print('MEAN linear rgb',mean,'cover',w.mean())
cv2.imwrite(O+'meadow.png',(np.clip(A,0,1)*255).round().astype(np.uint8)); cv2.imwrite(O+'meadow_n.png',(np.clip(N,0,1)*255).round().astype(np.uint8))
s=open('/home/claude/build/land_card.tmpl').read().replace('CARDM','%.4f, %.4f, %.4f'%tuple(mean)); open('/home/claude/game/shaders/land_card.gdshader','w').write(s)
bg=np.array([.35,.45,.55]); v=L*A[...,3:]+(1-A[...,3:])*bg; cv2.imwrite('/tmp/t.jpg',(np.clip(v,0,1)**.4545*255).astype(np.uint8))
