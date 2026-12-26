import sys,json,numpy as np,cv2; sys.path.insert(0,'/home/claude/tools')
from gear import Glb
T=["sedan10","hatch","suv","compact95","sedan80","taxi","police","boxtruck","boxpickup","pickup","sedan83","bus","suvhd","van","wagon","sedan86","ambulance","pickup2"]; D='/home/claude/game/assets/cars/traffic/'; out={}
rows=[]
for t in T:
    g=Glb(D+t+'.glb'); P=[];U=[];I=[];b=0
    for m in g.j['meshes']:
        for p in m['primitives']:
            v=g.arr(p['attributes']['POSITION']); u=g.arr(p['attributes']['TEXCOORD_0']); i=g.arr(p['indices']).reshape(-1,3); P.append(v);U.append(u);I.append(i+b);b+=len(v)
    P=np.concatenate(P).astype(float);U=np.concatenate(U).astype(float);I=np.concatenate(I); m=cv2.imread(D+t+'_m.png',-1)[...,3]/255.; a=cv2.imread(D+t+'_a.png',-1)[...,:3][...,::-1]/255.; h,w=m.shape
    tri=P[I]; uv=U[I]; ar=np.linalg.norm(np.cross(tri[:,1]-tri[:,0],tri[:,2]-tri[:,0]),axis=1)/2; rng=np.random.default_rng(0); n=600000; q=rng.choice(len(I),n,p=ar/ar.sum()); r=rng.random((n,2)); r=np.where((r.sum(1)>1)[:,None],1-r,r); f=lambda A:A[q,0]+(A[q,1]-A[q,0])*r[:,:1]+(A[q,2]-A[q,0])*r[:,1:]
    p=f(tri); x=f(uv); px=np.clip(((x[:,0]%1)*w).astype(int),0,w-1); py=np.clip(((x[:,1]%1)*h).astype(int),0,h-1); L=m[py,px]>.55; c=a[py,px]; red=(c[:,0]-c[:,1:].max(1))>.3; amb=((c[:,1]-c[:,2])>.22)&(c[:,1]<=c[:,0])&~red; zl=P[:,2].min(),P[:,2].max(); e={}
    for nm,s in(('head',L&(p[:,2]<zl[0]*.55)&~red&~amb&(c.mean(1)>.35)),('tail',L&(p[:,2]>zl[1]*.6)&red)):
        s&=np.abs(p[:,0])>.25; k=p[s]; e[nm]=(np.round([np.median(np.abs(k[:,0])),np.median(k[:,1]),np.median(k[:,2])],2).tolist(),int(s.sum())) if s.sum()>15 else None
    out[t]=e; print(t,np.round(zl,2),e)
    for r_,nm in((0,'head'),(1,'tail')):
        im=cv2.imread('/tmp/tl_%s_%d.jpg'%(t,r_)); 
        for y in np.arange(.2,2.4,.2): cv2.line(im,(0,int(240-(y-1.2)*200)),(640,int(240-(y-1.2)*200)),(90,90,90) if round(y*10)%10 else (0,200,200),1)
        for xx in np.arange(-1.4,1.5,.2): cv2.line(im,(int(320+xx*200),0),(int(320+xx*200),480),(90,90,90) if abs(xx)>.01 else (0,200,200),1)
        if e[nm]:
            for sg in(1,-1): cv2.circle(im,(int(320+sg*e[nm][0][0]*200),int(240-(e[nm][0][1]-1.2)*200)),16,(0,255,0),2)
        cv2.putText(im,t+' '+nm,(6,24),0,.8,(0,255,255),2); rows.append(im)
json.dump(out,open('/tmp/lamps.json','w'))
for k in range(2): R=rows[k*18:(k+1)*18]; cv2.imwrite('/tmp/c%d.jpg'%k,cv2.resize(np.vstack([np.hstack(R[i:i+6]) for i in range(0,18,6)]),None,fx=.6,fy=.6,interpolation=cv2.INTER_AREA))
