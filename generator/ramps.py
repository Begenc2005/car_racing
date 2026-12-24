import json,numpy as np
from scipy.ndimage import gaussian_filter1d
F='/home/claude/game/data/tracks.json'; t=json.load(open(F)); T={'tunnel':(370,535),'tunnel_r':(432,597),'grand':(1354,1521),'grand_r':(288,453)}
for k,v in t.items():
    cv=np.array(v['k']); n=len(cv); w=np.array(v['w']); sm=gaussian_filter1d(cv,3,mode='wrap'); st=np.abs(gaussian_filter1d(cv,6,mode='wrap'))<1/420.; bad=np.abs(sm)>1/140.; idx=np.arange(n); nxt=np.array([np.argmax(bad[(i+idx)%n]) if bad.any() else n for i in range(n)]); prv=np.array([np.argmax(bad[(i-idx)%n]) if bad.any() else n for i in range(n)])
    ok=[]; 
    for i in range(60,n-20):
        if not st[np.arange(i-10,i+12)%n].all() or nxt[i]<78 or prv[i]<20 or w[i]<5.5: continue
        if k in T and T[k][0]-78<i<T[k][1]+4: continue
        ok.append(i)
    r=[]; last=-999
    for i in ok:
        if i-last>=165 and len(r)<4: r.append([float(i),round(float(np.random.default_rng(i).choice([-1,1])*max(w[i]-3.9,0)*.5),2)]); last=i
    print(k,n,'old',[a[0] for a in v['ramps']],'new',r,'dist',[int(nxt[int(a[0])]) for a in r]); v['ramps']=r
json.dump(t,open(F,'w'))
