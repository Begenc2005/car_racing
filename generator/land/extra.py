# tunnel map, min/max pyramid for the quad tree, far ranges, tunnel portals, track + lane data
import numpy as np,json,pickle,cv2,meshoptimizer as mo
from scipy.ndimage import gaussian_filter
O='/home/claude/game/build_src/land/'
d=pickle.load(open('out/roads.pkl','rb')); X=d['X']; M=2048; T=np.zeros((M,M,2),np.uint8)
for n,x in X.items():
    st_=(x['st']==1); i=np.where(st_)[0]; cut={}      # the mask ends with the tunnel: nothing in front of a portal counts as inside
    for a in i:
        if (a==0 or not st_[a-1]) and a+1<len(st_):
            o=x['p'][a]-x['p'][min(a+2,len(st_)-1)]; o=o/max(np.hypot(*o),1e-6)
            for b in range(a,min(a+7,len(st_))): cut.setdefault(b,[]).append((x['p'][a],o))
        if (a==len(st_)-1 or not st_[a+1]) and a>0:
            o=x['p'][a]-x['p'][max(a-2,0)]; o=o/max(np.hypot(*o),1e-6)
            for b in range(max(a-6,0),a+1): cut.setdefault(b,[]).append((x['p'][a],o))
    for a in i:
        p=x['p'][a]; w=x['hw']+1.6; y=int(round((x['z'][a]+150)/1600*255)); c=((p+4096)/4).astype(int); r=int(np.ceil(w/4))+1
        for j in range(-r,r+1):
            for k in range(-r,r+1):
                q=(c+[k,j]+.5)*4-4096
                if np.hypot(*(q-p))<=w+1.5 and not any((q-e_)@o_>-1.0 for e_,o_ in cut.get(a,())) and 0<=c[1]+j<M and 0<=c[0]+k<M: T[c[1]+j,c[0]+k]=(255,y)
T.tofile(O+'tun.bin'); print('tunnel texels',int((T[...,0]>0).sum()))
h=np.fromfile('out/land.bin',np.float32).reshape(4096,4096); q=h.reshape(128,32,128,32); np.stack([q.min((1,3)),q.max((1,3))],-1).astype(np.float32).tofile(O+'mm.bin')
B=np.fromfile('out/h4096.bin',np.float32).reshape(4096,4096); S=8; g=B.reshape(512,S,512,S).mean((1,3)); xs=(np.arange(512)+.5)*64-16384; GX,GZ=np.meshgrid(xs,xs)
inn=np.maximum(np.abs(GX),np.abs(GZ)); g=np.where(inn<4096+200,g-14*np.clip((4296-inn)/200,0,1),g); g=np.maximum(g,-60)
P=np.stack([GX,g,GZ],-1).reshape(-1,3).astype(np.float32); i=np.arange(511*512).reshape(511,512)[:,:-1].ravel(); I=np.stack([i,i+1,i+512,i+1,i+513,i+512],1).reshape(-1,3); c=P[I].mean(1); keep=(np.maximum(np.abs(c[:,0]),np.abs(c[:,2]))>3950)&~((P[I][:,:,1].max(1)<-20)); I=I[keep]
gy,gx=np.gradient(B.reshape(1024,4,1024,4).mean((1,3)),32.); gx=gx[::2,::2];gy=gy[::2,::2]; N=np.stack([-gx,np.ones_like(gx),-gy],-1); N/=np.linalg.norm(N,axis=-1,keepdims=True); N=N.reshape(-1,3).astype(np.float32)
f=open(O+'far.bin','wb'); J=[]
idx=I.astype(np.uint32).ravel(); dst=np.zeros_like(idx); er=np.zeros(1,np.float32); n=mo.simplify(dst,idx,P,target_index_count=int(110000*3),target_error=.02,options=1,result_error=er); I=dst[:n].reshape(-1,3).astype(np.int64); print('far tris',len(I),'err',er)
c=P[I].mean(1); key=np.floor((c[:,0]+16384)/8192).astype(int)*10+np.floor((c[:,2]+16384)/8192).astype(int)
for k in np.unique(key):
    t=I[key==k]; u,v=np.unique(t,return_inverse=True); v=v.reshape(-1,3); a=P[v and 0] if False else P[u]; fn=np.cross(a[v[:,1]]-a[v[:,0]],a[v[:,2]]-a[v[:,0]]); 
    if fn[:,1].mean()>0: v=v[:,::-1]
    J.append(dict(off=f.tell(),nv=len(u),ni=v.size)); f.write(a.astype(np.float32).tobytes()); f.write(N[u].tobytes()); f.write(v.astype(np.int32).tobytes())
json.dump(J,open(O+'far.json','w')); f.close()
m=pickle.load(open('out/mesh.pkl','rb')); json.dump(dict(tun=m['TUN'],nodes={k:[float(v[0]),float(v[1])] for k,v in d['N'].items()}),open('/home/claude/game/data/land.json','w'))
