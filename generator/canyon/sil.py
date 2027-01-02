# outlines of every plant and rock as the sun sees them: kinds x 8 turns, soft in proportion to the distance to the ground
import numpy as np,cv2,sys,os
from multiprocessing import Pool
SUN=dict(day=(214.3,48.),golden=(218.5,11.),dusk=(217.4,9.),night=(130.,42.)); G='/home/claude/game/assets/tex/'; T='/home/claude/game/build_src/canyon/tex/'
KIND=[['juniper','juniper'],['pinyon','juniper'],['oak','silver'],['silver','maple'],['silver','maple'],['juniper','juniper'],['juniper','juniper'],['juniper','juniper']]; WT=lambda n:(n,'tS' if n=='cypress_0' else 'palm' if n=='palm_0' else 'w_'+n)
SC='nboulder02 nboulder03 nboulder04 nboulder05 nboulder06 nrocks boulder rock07 deadtreetrunk deadtreetrunk02 searsiaburchelliia searsiaburchelliib searsialucida wildrooibosbusha wildrooibosbushb dideltaspinosa othonnacerarioidesa drybranchesmedium'.split(); import json as _j
SJ={e['n']:e for e in _j.load(open('/home/claude/game/build_src/canyon/scan_mesh.json'))['mesh']}
K=[WT(q[0]) for q in KIND]+[('scan:'+n,'s' if 10<=i<17 else 0) for i,n in enumerate(SC)]+[('x%d'%i,0) for i in range(18)]+[WT(q[1]) for q in KIND]
def load(n):
    if n.startswith('scan:'):
        n=n[5:]; e=SJ[n+('_0' if 'sea' in n or 'wild' in n or 'did' in n or 'oth' in n or 'dry' in n else '_1')]; f=open('/home/claude/game/build_src/canyon/scan_mesh.bin','rb'); f.seek(e['off']); nv,ni=e['nv'],e['ni']; v=np.fromfile(f,np.float32,nv*3).reshape(-1,3); f.seek(nv*12,1); u=np.fromfile(f,np.float32,nv*2).reshape(-1,2); u2=np.fromfile(f,np.float32,nv*2).reshape(-1,2); c=np.fromfile(f,np.float32,nv*4).reshape(-1,4); load.lay=int(u2[0,0]); return v,u,c,np.fromfile(f,np.int32,ni).reshape(-1,3)
    if n[0]=='x': return np.zeros((3,3),np.float32),np.zeros((3,2),np.float32),np.zeros((3,4),np.float32),np.array([[0,1,2]])
    if n.startswith('house'):
        import json; e=[q for q in json.load(open('/home/claude/game/build_src/canyon/struct.json'))['mesh'] if q['n']==n][0]; f=open('/home/claude/game/build_src/canyon/struct.bin','rb'); f.seek(e['off']); nv,ni=e['nv'],e['ni']; v=np.fromfile(f,np.float32,nv*3).reshape(-1,3); f.seek(nv*12,1); u=np.fromfile(f,np.float32,nv*2).reshape(-1,2); f.seek(nv*8,1); c=np.fromfile(f,np.float32,nv*4).reshape(-1,4)*0; i=np.fromfile(f,np.int32,ni).reshape(-1,3); v=v.copy(); v[:,1]=np.maximum(v[:,1],-.6); return v,u,c,i
    if os.path.exists('/home/claude/build/wood/out/%s_0.npz'%n): z=np.load('/home/claude/build/wood/out/%s_0.npz'%n); return z['p'],z['u'],z['c'],z['i']
    b=open('/tmp/sil_%s.bin'%n,'rb').read(); nv,ni=np.frombuffer(b,np.uint32,2); o=8; v=np.frombuffer(b,np.float32,nv*3,o).reshape(-1,3); o+=nv*12; u=np.frombuffer(b,np.float32,nv*2,o).reshape(-1,2); o+=nv*8; c=np.frombuffer(b,np.float32,nv*4,o).reshape(-1,4); o+=nv*16; i=np.frombuffer(b,np.int32,ni,o).reshape(-1,3); return v,u,c,i
R0=.0625; W=256
def one(a):
    t,k=a; az,el=np.radians(SUN[t]); s=np.array([np.sin(az)*np.cos(el),np.sin(el),-np.cos(az)*np.cos(el)]); sh=np.array([np.sin(az),0,-np.cos(az)]); r=np.array([-sh[2],0,sh[0]]); up=np.array([0,1.,0])*np.cos(el)-sh*np.sin(el)
    n,tx=K[k]; v,u,c,i=load(n); rng=np.random.default_rng(k); A=v[i[:,0]];B=v[i[:,1]];C=v[i[:,2]]; ar=.5*np.linalg.norm(np.cross(B-A,C-A),axis=1); small=8<=k<44; q=(.07 if n.startswith('house') else .03 if small else .055); N=np.maximum((ar/(q*q)*1.6),3).astype(int); idx=np.repeat(np.arange(len(i)),N); x=rng.random((2,len(idx))); f=x.sum(0)>1; x[:,f]=1-x[:,f]; w=np.stack([1-x[0]-x[1],x[0],x[1]],1).astype(np.float32); P=(v[i[idx]]*w[...,None]).sum(1)
    leaf=c[i[:,0],0][idx]>.5
    if tx:
        im=cv2.imread(G+tx+'.png',-1) if tx!='s' else cv2.imread(T+'s%02d_a.png'%load.lay,-1); al=im[...,3]; U=(u[i[idx]]*w[...,None]).sum(1)%1.; ok=(~leaf)|(al[np.clip((U[:,1]*al.shape[0]).astype(int),0,al.shape[0]-1),np.clip((U[:,0]*al.shape[1]).astype(int),0,al.shape[1]-1)]>105); P=P[ok]
    H=max(np.linalg.norm(v[:,[0,2]],axis=1).max(),.05); top=max(v[:,1].max(),.05); ext=max(H*1.02,.4); bmax=top*np.cos(el)+H*np.sin(el); bmin=-H*np.sin(el)-.1; res=max(2*ext/W,.02); NB=int(np.ceil((bmax-bmin)/res/8)*8)+8; OUT=[]
    NR=64 if n.startswith('house') else 8
    for j in range(NR):
        an=(j+.5)*2*np.pi/NR; co,si=np.cos(an),np.sin(an); Q=np.stack([P[:,0]*co+P[:,2]*si,P[:,1],-P[:,0]*si+P[:,2]*co],1)   # same sense as Basis(UP, angle)
        a_=Q@r; b_=Q@up; X=((a_+ext)/res).astype(int); Y=((b_-bmin)/res).astype(int); m=(X>=0)&(X<W)&(Y>=0)&(Y<NB); g=np.zeros((NB,W),np.float32); np.add.at(g,(Y[m],X[m]),1) if False else None; g=np.bincount(Y[m]*W+X[m],minlength=NB*W).reshape(NB,W); g=(g>0).astype(np.float32); g=cv2.morphologyEx(g,cv2.MORPH_CLOSE,np.ones((3,3),np.uint8)) if small else g
        hb=np.clip((np.arange(NB)+.5)*res+bmin,0,None)/np.cos(el); sg=np.clip(.0023*hb/np.sin(el),.085,None)/res   # height of what throws the shade
        L=[.085/res*1.35**e for e in range(12)]; Bl=[cv2.GaussianBlur(g,(0,0),max(l,.3)) for l in L]; e=np.clip(np.log(sg/L[0])/np.log(1.35),0,10.99); i0=e.astype(int); fr=(e-i0)[:,None]; B_=np.array(Bl); fine=B_[i0,np.arange(NB)]*(1-fr)+B_[i0+1,np.arange(NB)]*fr; soft=cv2.GaussianBlur(g,(0,0),.85/res) if not small else cv2.GaussianBlur(g,(0,0),.6/res)
        OUT.append(np.stack([fine,soft],-1))
    o=(np.clip(np.array(OUT),0,1)*255).astype(np.uint8); return dict(n=n,ext=ext,bmin=bmin,res=res,NB=NB,W=W,top=top,rad=H,o=o,NR=NR)
if __name__=='__main__':
    for t in SUN:
        with Pool(2) as p: D=p.map(one,[(t,k) for k in range(len(K))])
        with open('out/sil_%s.bin'%t,'wb') as f:
            np.array([len(D)],np.int32).tofile(f)
            for d in D: np.array([d['W'],d['NB'],d['NR']],np.int32).tofile(f); np.array([d['ext'],d['bmin'],d['res'],d['top'],d['rad']],np.float32).tofile(f); d['o'].tofile(f)
        if t in('day','golden'): cv2.imwrite('/tmp/sil_%s.jpg'%t,np.hstack([255-cv2.resize(np.vstack([d['o'][0,::-1,:,0]]),(200,400)) for d in D[:8]+D[8:13]]))
        print(t,[(d['n'],d['NB'],round(d['ext'],1)) for d in D][:3])
