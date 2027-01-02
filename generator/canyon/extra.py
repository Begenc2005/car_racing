# tunnel map (with the range of heights, spirals lie above each other), height pyramid, the real horizon with its photograph
import numpy as np,json,pickle,cv2,meshoptimizer as mo
O='/home/claude/game/build_src/canyon/'; LV=1194.4
d=pickle.load(open('out/roads.pkl','rb')); X=d['X']; M=2048; T=np.zeros((M,M,4),np.uint8)
for n,x in X.items():
    st_=(x['st']==1); ix_=np.where(st_)[0]; cut={}      # the mask ends with the tunnel: nothing in front of a portal counts as inside
    for a in ix_:
        if (a==0 or not st_[a-1]) and a+1<len(st_):
            o=x['p'][a]-x['p'][min(a+2,len(st_)-1)]; o=o/max(np.hypot(*o),1e-6)
            for b in range(a,min(a+7,len(st_))): cut.setdefault(b,[]).append((x['p'][a],o))
        if (a==len(st_)-1 or not st_[a+1]) and a>0:
            o=x['p'][a]-x['p'][max(a-2,0)]; o=o/max(np.hypot(*o),1e-6)
            for b in range(max(a-6,0),a+1): cut.setdefault(b,[]).append((x['p'][a],o))
    for a in ix_:
        p=x['p'][a]; w=x['hw']+(24 if n=='x1a' and 585<a*3<825 else 1.6); y=int(round((x['z'][a]+150)/1600*255)); c=((p+4096)/4).astype(int); r=int(np.ceil(w/4))+1
        for j in range(-r,r+1):
            for k in range(-r,r+1):
                q=(c+[k,j]+.5)*4-4096
                if np.hypot(*(q-p))<=w+1.5 and not any((q-e_)@o_>-1.0 for e_,o_ in cut.get(a,())) and 0<=c[1]+j<M and 0<=c[0]+k<M: t=T[c[1]+j,c[0]+k]; T[c[1]+j,c[0]+k]=(255,min(t[1],y) if t[0] else y,max(t[2],y),255)
T.tofile(O+'tun.bin'); print('tunnel texels',int((T[...,0]>0).sum()))
h=np.fromfile('out/land.bin',np.float32).reshape(4096,4096); q=h.reshape(128,32,128,32); np.stack([q.min((1,3)),q.max((1,3))],-1).astype(np.float32).tofile(O+'mm.bin')
B=np.load('src/farh.npy')-LV; W=np.load('src/wideh.npy')-LV; c4=h.reshape(1024,4,1024,4).mean((1,3)); B[1536:2560,1536:2560]=c4; B.astype(np.float32).tofile('out/h4096.bin')
# photographs with most of their shade taken out
def delight(H,px,P,k=.8):
    g=cv2.GaussianBlur(H,(0,0),.8); gz,gx=np.gradient(g,px); az,el=np.radians(196.),np.radians(50.); s=np.array([np.sin(az)*np.cos(el),np.sin(el),-np.cos(az)*np.cos(el)]); q=1/np.sqrt(1+gx*gx+gz*gz); E=np.maximum((-gx*s[0]+s[1]-gz*s[2])*q,.0)+.35; a=(P.astype(np.float32)/255)**2.2; l=a.mean(2); L=cv2.GaussianBlur(l,(0,0),12); a*=((s[1]+.35)/E)[...,None]**k; l=a.mean(2); f=np.clip((L*.80)/np.maximum(l,.004),1,3.2); a*=f[...,None]; m=a.mean(2,keepdims=True); a=m+(a-m)*1.22; return a
r=np.median(np.load('out/alb1.npy',mmap_mode='r')[::64,::64].reshape(-1,3).astype(np.float32)/255,0)**2.2
for nm,H,px,P in(('farp',B,8.,np.load('src/farp.npy')),('widep',cv2.resize(W,(2048,2048),interpolation=cv2.INTER_LINEAR),64.,np.load('src/widep.npy'))):
    a=delight(H,px,P); k=r/np.median(a[::8,::8].reshape(-1,3),0) if nm=='farp' else k; a*=k; cv2.imwrite(O+nm+'.png',np.clip(np.clip(a,0,1)**(1/2.2)*255+.5,0,255).astype(np.uint8))
f=open(O+'far.bin','wb'); J=[]
def ring(H,px,half,inner,tri,sink,cs):
    S=H.shape[0]; xs=(np.arange(S)+.5)*px-half; GX,GZ=np.meshgrid(xs,xs); inn=np.maximum(np.abs(GX),np.abs(GZ)); g=H-sink*np.clip((inner+px*3-inn)/(px*3),0,1); g=np.maximum(g,-60); P=np.stack([GX,g,GZ],-1).reshape(-1,3).astype(np.float32); i=np.arange((S-1)*S).reshape(S-1,S)[:,:-1].ravel(); I=np.stack([i,i+1,i+S,i+1,i+S+1,i+S],1).reshape(-1,3); c=P[I].mean(1); I=I[np.maximum(np.abs(c[:,0]),np.abs(c[:,2]))>inner-px*.9]
    gz,gx=np.gradient(H,px); N=np.stack([-gx,np.ones_like(gx),-gz],-1); N/=np.linalg.norm(N,axis=-1,keepdims=True); N=N.reshape(-1,3).astype(np.float32); idx=I.astype(np.uint32).ravel(); dst=np.zeros_like(idx); er=np.zeros(1,np.float32); n=mo.simplify(dst,idx,P,target_index_count=int(tri*3),target_error=.02,options=1,result_error=er); I=dst[:n].reshape(-1,3).astype(np.int64); print('far tris',len(I),er); c=P[I].mean(1); key=np.floor((c[:,0]+half)/cs).astype(int)*100+np.floor((c[:,2]+half)/cs).astype(int)
    for k in np.unique(key):
        t=I[key==k]; u,v=np.unique(t,return_inverse=True); v=v.reshape(-1,3); a=P[u]; fn=np.cross(a[v[:,1]]-a[v[:,0]],a[v[:,2]]-a[v[:,0]]); v=v[:,::-1] if fn[:,1].mean()>0 else v; J.append(dict(off=f.tell(),nv=len(u),ni=int(v.size))); f.write(a.astype(np.float32).tobytes()); f.write(N[u].tobytes()); f.write(np.ascontiguousarray(v,np.int32).tobytes())
ring(B.reshape(1024,4,1024,4).mean((1,3)),32.,16384.,4096.,230000,10.,8192.); ring(W,128.,65536.,16384.,120000,40.,32768.)
json.dump(J,open(O+'far.json','w')); f.close(); m=pickle.load(open('out/mesh.pkl','rb')); pl=lambda n,st:[round(float(v),2) for q,z in zip(X[n]['p'][::st],X[n]['z'][::st]) for v in(q[0],z,q[1])]
q=X['x1a']; L_=np.r_[0,np.cumsum(np.hypot(*np.diff(q['p'],axis=0).T))]; tt=np.gradient(q['p'],axis=0); tt/=np.hypot(*tt.T)[:,None]; cave=[]
for s_ in np.arange(600.,811.,3.): u_=np.clip((s_-610)/190,0,1); I=lambda a:float(np.interp(s_,L_,a)); cave.append([round(v,3) for v in(I(q['p'][:,0]),I(q['z']),I(q['p'][:,1]),-I(tt[:,1]),I(tt[:,0]),float(np.sin(np.pi*u_)**.55),q['hw'])])
gt=lambda n,e:(lambda P,Z:[round(float(v),3) for v in(P[14][0],Z[14],P[14][1],*((P[22]-P[6])/np.hypot(*(P[22]-P[6]))))])(X[n]['p'] if e==0 else X[n]['p'][::-1],X[n]['z'] if e==0 else X[n]['z'][::-1])
json.dump(dict(gates=dict(land=gt('k1a',0),city=gt('d2',1)),hid={n:pl(n,3) for n in('x1a','x1b','x2','x3a','x3b')},trail=pl('t1a',4),cave=cave,tun=m['TUN'],wood=m['WOOD'],nodes={k:[float(v[0]),float(v[1])] for k,v in d['N'].items()}),open('/home/claude/game/data/canyon.json','w')); print('portals',len(m['TUN']))
