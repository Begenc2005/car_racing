# rocks must never reach into the space above a road, tunnel mouths included: lists offenders (and removes them with "fix")
import json,numpy as np,sys
from scipy.spatial import cKDTree
G='/home/claude/game/'; j=json.load(open(G+'data/canyon_cliffs.json')); S=G+'build_src/canyon/'; buf=bytearray(open(S+'cliffs.bin','rb').read()); J=json.load(open(S+'cliff_mesh.json')); M=J['mesh'] if isinstance(J,dict) else J; f=open(S+'cliff_mesh.bin','rb'); me={}
for e in M:
    if e['n'].endswith('_2'):
        f.seek(int(e['off'])); nv=e['nv']; v=np.frombuffer(f.read(nv*12),np.float32).reshape(-1,3); f.seek(int(e['off'])+nv*(12+12+8+8+16)); I=np.frombuffer(f.read(e['ni']*4),np.int32).reshape(-1,3); t=v[I]; a,b=np.meshgrid((np.arange(5)+.33)/5,(np.arange(5)+.33)/5); m=a+b<1; a,b=a[m],b[m]; me[e['n']]=(t[:,None,0]*(1-a-b)[None,:,None]+t[:,None,1]*a[None,:,None]+t[:,None,2]*b[None,:,None]).reshape(-1,3)
names=sorted(me); T=json.load(open(G+'data/tracks.json')); P=[];W=[]
for k,t in T.items():
    if t.get('land') and not k.endswith('_r'): c=np.array(t['c']).reshape(-1,3); w=np.array(t['w']); P.append(c); W.append(np.broadcast_to(w if w.size==len(c) else w.reshape(-1)[:1],(len(c),)) if w.size!=2*len(c) else w.reshape(-1,2).max(1))
P=np.concatenate(P); W=np.concatenate(W); print('road samples',len(P),'half width',W.min(),W.max()); tr=cKDTree(P[:,[0,2]]); bad=[]
for ci,c in enumerate(j['cells']):
    v=me[names[int(c['k'])]]; o=int(c['off']); a=np.frombuffer(bytes(buf[o:o+int(c['n'])*48]),np.float32).reshape(-1,3,4)
    for i,m in enumerate(a):
        ce=m[:,3]+np.array([c['o'][0],0,c['o'][1]]); r=float(np.linalg.norm(v@m[:,:3].T,axis=1).max())
        if tr.query(ce[[0,2]])[0]>r+8: continue
        p=v@m[:,:3].T+ce; d,ix=tr.query(p[:,[0,2]],distance_upper_bound=9.); ok=np.isfinite(d); q=ok.copy(); q[ok]=(d[ok]<W[ix[ok]]*.5+.8 if W.max()>8 else d[ok]<W[ix[ok]]+.8)&(p[ok,1]>P[ix[ok],1]-.4)&(p[ok,1]<P[ix[ok],1]+5.)
        if q.sum()>0: bad.append((ci,i,int(q.sum()),[round(float(x)) for x in ce],round(r,1)))
print('offenders',len(bad),bad[:20])
if 'fix' in sys.argv:
    for ci,i,_,_,_ in bad: o=int(j['cells'][ci]['off'])+i*48; m=np.frombuffer(bytes(buf[o:o+48]),np.float32).reshape(3,4).copy(); m[:,:3]*=1e-4; m[1,3]-=400.; buf[o:o+48]=m.astype(np.float32).tobytes()
    open(S+'cliffs.bin','wb').write(bytes(buf)); open(G+'world/land/cliffs.bin','wb').write(bytes(buf)); print('removed')
