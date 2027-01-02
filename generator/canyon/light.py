# light of the open sky for every time of day: hemisphere averages and small mirror panoramas (open country, woods, narrow valley)
import cv2,numpy as np,json,re,struct
P=dict(day=(214.3,48.,(1.,.955,.88),3.1,1.,0),golden=(218.5,11.,(1.,.74,.50),2.7,.78,1.15),overcast=(212.5,42.,(.9,.95,1.),.55,.8,0),dusk=(217.4,9.,(1.,.66,.56),.5,.42,.62),night=(130.,42.,(.55,.68,1.),.16,1.5,0))
def knee(c,k):
    if k<=0: return c
    m=np.maximum(c.max(-1,keepdims=True),1e-4); s=k*1.15; f=(k+s*(1-np.exp((k-m)/s)))/m; t=np.clip((m-k)/(8*k),0,1); t=t*t*(3-2*t); return np.where(m<=k,c,c*f*((1-t)+t*np.array([1.12,.80,.56])))
def fb(a,seed,n=256):
    r=np.random.default_rng(seed); o=np.zeros_like(a)
    for f in(3,7,15,31,67): o+=np.sin(a*f+r.uniform(0,6.28))*r.uniform(.6,1)/f**.75
    return o
J={}; O='/home/claude/game/build_src/canyon/'
S=128; u=(np.arange(S)+.5)/S; U,V=np.meshgrid(u,u); e=np.stack([U,V],-1); e=((e-.00390625)/.9921875)*2-1; y=1-np.abs(e).sum(-1); neg=y<0; ex=np.where(neg,(1-np.abs(e[...,1]))*np.where(e[...,0]>=0,1,-1),e[...,0]); ez=np.where(neg,(1-np.abs(e[...,0]))*np.where(e[...,1]>=0,1,-1),e[...,1]); D=np.stack([ex,y,ez],-1); D/=np.linalg.norm(D,axis=-1,keepdims=True)
for t,(az,el,sc,se,sky_e,kn) in P.items():
    im=cv2.imread('/home/claude/game/assets/hdri/sky_%s.hdr'%t,cv2.IMREAD_UNCHANGED)[...,::-1].astype(np.float32); im=cv2.resize(im,(1024,512),interpolation=cv2.INTER_AREA); K=np.maximum(knee(im,kn),0)*sky_e
    v=(np.arange(512)+.5)/512; th=(.5-v)*np.pi; w=np.cos(th)*np.maximum(np.sin(th),0); w=w[:,None]*np.ones((1,1024)); up=(np.minimum(K,30)*w[...,None]).sum((0,1))/w.sum()
    a=(np.arange(1024)+.5)/1024*2*np.pi; dx,dz=np.sin(a),-np.cos(a); hh=np.minimum(K[200:256],12).mean(0); lum=hh.mean(-1); m=np.array([(lum*dx).sum(),(lum*dz).sum()])/lum.sum(); k=np.hypot(*m); dr=m/max(k,1e-6); eld=.35; DR=[dr[0]*np.cos(eld),np.sin(eld),dr[1]*np.cos(eld)]
    sun=np.array(sc)*se*np.sin(np.radians(el)); alb=np.array([.270,.170,.110]); gnd=alb*(up+sun*.80)
    J[t]=dict(up=up.round(4).tolist(),gnd=gnd.round(4).tolist(),dir=[round(float(q),3) for q in DR]+[round(float(min(k*1.6,.6)),3)]); print(t,J[t])
    # mirrors
    phi=np.arctan2(D[...,0],-D[...,2])%(2*np.pi); lat=np.arcsin(np.clip(D[...,1],-1,1)); px=phi/(2*np.pi)*1024; py=(.5-lat/np.pi)*512; Kb=cv2.GaussianBlur(np.minimum(K,40),(0,0),1.2); sk=cv2.remap(Kb,px.astype(np.float32),py.astype(np.float32),cv2.INTER_LINEAR,borderMode=cv2.BORDER_WRAP)
    hz=cv2.GaussianBlur(np.minimum(K,6),(0,0),14)[235]; hzc=np.stack([np.interp(px,np.arange(1024),hz[:,c]) for c in range(3)],-1)
    L=[]
    for typ,(base,amp,col,sof,hazek) in enumerate([(.060,.045,(.200,.118,.076),.008,.45),(.55,.30,(.060,.062,.030),.10,.0),(.62,.20,(.215,.115,.070),.014,.08)]):
        h=base+amp*fb(phi,typ+3)*.45; near=np.clip((lat-h)/sof+.5,0,1)[...,None]; lit=np.array(col)*(up*.9+sun*(.45 if typ!=1 else .22)*(1+.8*(-(D[...,0]*np.sin(np.radians(az))-D[...,2]*np.cos(np.radians(az))))[...,None])/2/np.sin(np.radians(max(el,14)))); hill=lit*(1-hazek)+hzc*hazek*.9
        if typ==1: r=np.random.default_rng(5); nz=cv2.GaussianBlur(r.random((S,S)).astype(np.float32),(0,0),1.1); nz=(nz-nz.min())/(nz.max()-nz.min()); hill=hill*(.5+1.1*nz[...,None]); near=np.maximum(near,np.clip((lat-.35)/.6,0,1)[...,None]*np.clip((nz[...,None]-.42)*7,0,1)*.8)
        road=np.array([.060,.060,.058])*(up+sun*(.8 if typ!=1 else .3)); g=np.array([.250,.158,.100])*(up+sun*(.8 if typ!=1 else .25)); dn=np.clip((-lat)/.10,0,1)[...,None]; along=np.clip(1-np.abs(np.sin(phi))*1.7,0,1)[...,None]; gr=g*(1-along)+road*along; c=np.where(lat[...,None]>0,sk*near+hill*(1-near),hill*(1-dn)+gr*dn); L.append(c.astype(np.float32))
    np.stack(L).tofile(O+'refl_%s.f32'%t)
    prev=np.hstack([cv2.resize(np.clip((q[...,::-1]*(1.2/max(up.mean(),.02)*.35))**(1/2.2),0,1)*255,(384,384)) for q in L]).astype(np.uint8); cv2.imwrite('/tmp/refl_%s.png'%t,prev)
json.dump(J,open('/home/claude/game/data/canyon_light.json','w'))
