import json,numpy as np,cv2
D='/home/claude/game/data/'; H=np.fromfile('/home/claude/game/build_src/land/height.bin',np.uint16).reshape(4096,4096).astype(np.float32)/65535*1600-150; T=json.load(open(D+'tracks.json')); B=json.load(open(D+'land_built.json')); L=json.load(open(D+'land.json')); hs=np.array([[h[1],h[3]] for h in B['houses']]); tun=[t for t in L['tun']]
def ht(x,z): u=np.clip((np.asarray(x)+4096)/2,0,4095).astype(int); v=np.clip((np.asarray(z)+4096)/2,0,4095).astype(int); return H[v,u]
for k in ('lake','coast','pinewood','serpentine','cliffs','summit','dust','rally','highlands'):
    t=T[k]; c=np.array(t['c']).reshape(-1,3); K=np.abs(np.array(t['k'])); n=len(c); d=np.roll(c,-1,0)-c; d/=np.linalg.norm(d,axis=1)[:,None]+1e-9; R=[]
    for i in range(0,n-60,4):
        j=(i+np.arange(-4,34))%n
        if K[j].max()>.006: continue
        p=c[(i+20)%n]; f=d[(i+20)%n]
        if np.hypot(*(hs-p[[0,2]]).T).min()<70: continue
        if ht(p[0],p[2])>p[1]+1.5: continue        # tunnel
        s=np.array([-f[2],f[0]]); r=np.array([25,45,70,110,160,240]); a=[p[1]-ht(p[0]+q*s[0]*r,p[2]+q*s[1]*r) for q in(-1,1)]
        far=np.array([ht(p[0]+np.cos(b)*np.arange(200,1500,50),p[2]+np.sin(b)*np.arange(200,1500,50)).max()-p[1] for b in np.linspace(0,6.28,24,endpoint=False)])
        drop=max(np.clip(a[0],-20,60).mean(),np.clip(a[1],-20,60).mean()); R.append((drop*1.0+np.percentile(far,90)*.10,i/n,int(p[1]),round(float(drop)),int(far.max()),K[(i+np.arange(34,60))%n].max()>.012))
    R.sort(reverse=True); o=[]
    for r in R:
        if all(abs(r[1]-q[1])>.06 for q in o): o.append(r)
        if len(o)>=6: break
    print(k,n*3,'m',[ (round(r[1],3),'y%d'%r[2],'drop%d'%r[3],'hi%d'%r[4],'curve' if r[5] else '') for r in o])
