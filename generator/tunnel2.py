# second part of the tunnel light: bounce on the ceiling, lamps and lit walls in the reflection pictures
import numpy as np,pickle
exec(open('tunnel.py').read().split("for n in ('g','p','v')")[0].replace("print(","(lambda *a:None)("))
V=np.fromfile('out_v.bin',np.float32).reshape(-1,5,3); nq_=len(Pq); s=np.flatnonzero(inside(Pq)&(Pq[:,0]>-240)&(Pq[:,0]<259)); ny=Nq[s,1]; k=np.where(ny<-.9,1.,np.where(ny<-.25,.85,0.)); F=.075
col=np.array([1.,.93,.82]); add=(k[:,None,None]*K[None,:,None]*F*col).astype(np.float32); cur=V[s][:,0,1].copy(); V[s]=np.where(add>0,np.maximum(V[s],0)+add,V[s]); V.tofile('out_v2.bin'); print('ceiling verts',(k>0).sum(),cur[k>0].mean())
m=pickle.load(open('meta.pkl','rb')); Pr=m['Pr']; n=len(Pr); r=np.fromfile('out_r0.bin',np.float32).reshape(5,n,128,128,3)
u=(np.arange(128)+.5)/64-1; U,W=np.meshgrid(u,u); y=1-np.abs(U)-np.abs(W); X=np.where(y<0,(1-np.abs(W))*np.sign(U),U); Z=np.where(y<0,(1-np.abs(U))*np.sign(W),W); L=np.sqrt(X*X+y*y+Z*Z); D=np.dstack([X,y,Z])/L[...,None]
i_=np.flatnonzero((Pr[:,2]<-903)&(Pr[:,0]>-226)&(Pr[:,0]<250)&(Pr[:,1]>38)&(Pr[:,1]<50)); dy=D[...,1]; side=1-np.abs(D[...,0])**2
a=np.where(dy>.45,.0055+.004*(1-np.clip((dy-.45)/.5,0,1)),np.where(dy>-.12,.019*side+.004,.0075))
import cv2; a=cv2.GaussianBlur(a.astype(np.float32),(0,0),1.2)
for i in i_:
    lamp=r[4,i].max(-1)>2.
    for t in range(5):
        q=r[t,i]; bright=np.clip(q.max(-1)/.05,0,1)[...,None]; q=q+(a*K[t])[...,None]*np.array([1.,.93,.80])*(1-bright); q=np.where(lamp[...,None],7.*np.array([1.,.955,.88]),q); r[t,i]=q
r.astype(np.float32).tofile('out_r.bin'); print('refl',len(i_))
