"""Place jump ramps only where the road stays straight for the whole flight and the landing."""
import json,numpy as np
from scipy.ndimage import gaussian_filter1d
F='/home/claude/game/data/tracks.json'; t=json.load(open(F)); T={'tunnel':(370,535),'tunnel_r':(432,597),'grand':(1354,1521),'grand_r':(288,453)}
clr=json.load(open('/tmp/clear.json'))
inst=json.load(open('/home/claude/game/data/instances.json'))['inst']; tl=np.array([i[:3] for i in inst.get('tl_arm',[])])
for k,v in t.items():
    c=np.array(v['c']).reshape(-1,3); n=len(c); w=np.array(v['w']); cv=np.array(v['k']); sm=gaussian_filter1d(cv,3,mode='wrap'); bad=np.abs(sm)>1/140.; idx=np.arange(n)
    nxt=np.array([np.argmax(bad[(i+idx)%n]) if bad.any() else n for i in range(n)])
    def dev(i):
        d=c[(i+2)%n]-c[(i-2)%n]; d=d[[0,2]]/np.hypot(d[0],d[2]); j=np.arange(i-10,i+40)%n; q=c[j][:,[0,2]]-c[i][[0,2]]
        return np.abs(q[:,0]*d[1]-q[:,1]*d[0]).max()
    def lights(i):   # traffic light arms hanging over the flight path
        m=c[np.arange(i+3,i+22)%n]; return len(tl)>0 and (np.hypot(m[:,None,0]-tl[None,:,0],m[:,None,2]-tl[None,:,2]).min()<9)
    sc=[]; B=np.zeros(n,bool); B[np.array(clr[k],int)]=True
    for i in range(45,n-50):
        if B[np.arange(i-2,i+42)%n].any(): continue
        W=w[np.arange(i-10,i+42)%n].min(); D=dev(i)
        if D>2.35 or W<5.2 or nxt[i]<62: continue
        if k in T and T[k][0]-80<i<T[k][1]+6: continue
        dy=np.diff(c[np.arange(i,i+46)%n][:,1]); 
        sc.append((D+(2.5 if lights(i) else 0)-min(nxt[i],90)*.012+abs(dy).max()*4,i))
    r=[]
    for s,i in sorted(sc):
        if len(r)<4 and all(min(abs(i-j),n-abs(i-j))>=115 for j in r): r.append(i)
    r.sort(); out=[[float(i),round(float((1 if (i//7)%2 else -1)*max(min(w[i]-3.9,2.6),0)*.5),2)] for i in r]
    print(k,n,'old',[a[0] for a in v['ramps']],'new',[(a,round(dev(int(a[0])),1),int(nxt[int(a[0])]),lights(int(a[0]))) for a in out]); v['ramps']=out
json.dump(t,open(F,'w'))
