"""look along every circuit for pin holes: small patches of sky completely surrounded by city geometry (back faces do not count, the engine culls them)"""
import pickle,json,numpy as np,cv2,sys
from embreex import rtcore_scene as rtcs
from embreex.mesh_construction import TriangleMesh
S=pickle.load(open('/home/claude/city/stage2.pkl','rb'))['M']; KD=['arch0','terrain','road','fac','glass0','rail','sign']; T=[];K=[]
for k,g in S.items():
    if k[0] in KD: t=g['p'][g['i']]; T.append(t); K.append(np.full(len(t),KD.index(k[0])))
T=np.concatenate(T).astype(np.float32); K=np.concatenate(K); N=np.cross(T[:,1]-T[:,0],T[:,2]-T[:,0]); N/=np.linalg.norm(N,axis=1,keepdims=True)+1e-9; sc=rtcs.EmbreeScene(); TriangleMesh(sc,T); two=np.isin(K,[KD.index('rail')])
W,H=384,216; f=np.tan(np.radians(62/2)); y,x=np.mgrid[0:H,0:W]; D0=np.stack([(x+.5-W/2)/(H/2)*f,-(y+.5-H/2)/(H/2)*f,-np.ones_like(x,float)],-1).reshape(-1,3); D0/=np.linalg.norm(D0,axis=1,keepdims=True)
def view(o,yaw,pitch):
    c,s=np.cos(yaw),np.sin(yaw); cp,sp=np.cos(pitch),np.sin(pitch); d=D0.copy(); d=np.stack([d[:,0],d[:,1]*cp-d[:,2]*sp,d[:,1]*sp+d[:,2]*cp],-1); d=np.stack([d[:,0]*c+d[:,2]*s,d[:,1],-d[:,0]*s+d[:,2]*c],-1).astype(np.float32)
    P=np.tile(np.asarray(o,np.float32),(len(d),1)); hit=np.full(len(d),-1); act=np.arange(len(d)); 
    for _ in range(6):
        r=sc.run(P[act],d[act],output=1); p=r['primID']; t=r['tfar']; ok=p>=0; bk=np.zeros(len(act),bool); bk[ok]=(np.einsum('ij,ij->i',N[p[ok]],d[act][ok])>0)&~two[p[ok]]; hit[act[ok&~bk]]=p[ok&~bk]; nx=act[bk]; 
        if not len(nx): break
        P[nx]=P[nx]+d[nx]*(t[bk][:,None]+.02); act=nx
    return hit.reshape(H,W),d
J=json.load(open('/home/claude/game/data/tracks.json')); R=[]; seen={}
for k,v in J.items():
    c=np.array(v['c']).reshape(-1,3); n=len(c); st=int(sys.argv[1]) if len(sys.argv)>1 else 12
    for i in range(0,n,st):
        a=c[i]; b=c[(i+4)%n]; dv=b-a; yaw=np.arctan2(-dv[0],-dv[2]); o=a+np.array([0,2.4,0]); q=tuple(np.round(o/12).astype(int))+(int(round(yaw/.5)),)
        if q in seen: continue
        seen[q]=1; h,d=view(o,yaw,.02); m=(h<0).astype(np.uint8); nb,lab,st_,cen=cv2.connectedComponentsWithStats(m,connectivity=4)
        for j in range(1,nb):
            x0,y0,w,hh,ar=st_[j]
            if ar>=2 and ar<900 and x0>0 and y0>0 and x0+w<W and y0+hh<H:
                ring=cv2.dilate((lab==j).astype(np.uint8),np.ones((3,3),np.uint8))-(lab==j); kk=np.bincount(K[h[(ring>0)&(h>=0)]],minlength=7)
                if kk[1]+kk[2]<.5*kk.sum(): continue     # only holes in ground, hills and roads
                px=int(cen[j][1])*W+int(cen[j][0]); e=np.argwhere((ring>0)&(h>=0)); pt=T[h[tuple(e.T)]].mean(1); dist=np.median(np.linalg.norm(pt-o,axis=1)); R.append((int(ar),k,i,round(i/n,3),(int(cen[j][0]*5),int(cen[j][1]*5)),round(float(dist)),np.round(np.median(pt,0),1).tolist(),dict(zip(KD,kk.tolist()))))
print('views',len(seen),'holes',len(R)); R.sort(key=lambda q:-q[0]); done=[]
for r in R:
    if any(np.linalg.norm(np.array(r[6])-np.array(q))<25 for q in done): continue
    done.append(r[6]); print(r[:7],{a:b for a,b in r[7].items() if b})
    if len(done)>40: break
