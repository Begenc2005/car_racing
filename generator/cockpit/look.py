import cv2,numpy as np,sys
from car import *
S=150; rows=[]
def col(m):
    if m.startswith('glass'): return (255,200,60) if m!='glass_dark' else (255,90,40)
    if 'interior' in m or m in('seat_t','dash','console','steer_t'): return (60,60,230)
    return (95,95,95)
C=[]
for n in IDS:
    V,T,M,_=load(n,('body','bodyglass','steer')); P=[]
    for ax,(u,v,w,h) in {'side':(2,1,5.6,2.4),'top':(2,0,5.6,2.4)}.items():
        im=np.full((int(h*S),int(w*S),3),25,np.uint8); a=V[T]; U=(a[:,:,u]+w/2)*S; W=(h-.08-a[:,:,v])*S if v==1 else (a[:,:,v]+h/2)*S; 
        dep=(-np.abs(a[:,:,0]).mean(1)) if v==1 else a[:,:,1].mean(1)
        if v==1: dep=np.abs(a[:,:,0]).mean(1); 
        for k in np.argsort(dep): cv2.fillConvexPoly(im,np.stack([U[k],W[k]],1).astype(np.int32),col(M[k]))
        for q in np.arange(-2.5,2.6,.5): cv2.putText(im,'%g'%q,(int((q+w/2)*S)-8,im.shape[0]-4),0,.35,(255,255,255),1); cv2.line(im,(int((q+w/2)*S),0),(int((q+w/2)*S),im.shape[0]-16),(70,70,70) ,1)
        if v==1:
            for q in np.arange(0,2.3,.25): cv2.line(im,(0,int((h-.08-q)*S)),(8,int((h-.08-q)*S)),(255,255,255),1); cv2.putText(im,'%g'%q,(10,int((h-.08-q)*S)+4),0,.33,(255,255,255),1)
        P.append(im)
    cv2.putText(P[0],n,(300,22),0,.7,(255,255,255),2); C.append(np.vstack(P)); print(n,sorted(set(M))[:40] if n in('sovereign','samum','jeren') else '')
for q in range(0,16,4): cv2.imwrite('/tmp/ck%d.jpg'%(q//4),np.hstack(C[q:q+4]))
