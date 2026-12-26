# take the tailor's dummies out of the two shop fronts: vertices stay (the baked light is stored per vertex), their triangles go
import json,numpy as np,pickle,shutil
from scipy.sparse import coo_matrix; from scipy.sparse.csgraph import connected_components
O='/home/claude/game/build_src/'; man=json.load(open(O+'fronts.json')); src=open('/home/claude/build/fronts_440.bin','rb').read(); out=open(O+'fronts.bin','wb')
BX={'shopA':[(1.2,2.35),(3.45,4.3),(5.45,6.5),(12.1,13.25)],'shopB':[(.93,2.05),(3.2,4.0),(5.18,6.2),(11.85,12.95)]}
for e in man:
    s=e['nv']*(12+12+8+8+16+(16 if e['tan'] else 0)); a=src[e['off']:e['off']+s] ; I=np.frombuffer(src,'<i4',e['ni'],e['off']+s).reshape(-1,3)
    if e['name'] in BX and e['lod']<2:
        p=np.frombuffer(src,'<f4',e['nv']*3,e['off']).reshape(-1,3); q,inv=np.unique(np.round(p,3),axis=0,return_inverse=True); inv=inv.ravel(); t=inv[I]; n=len(q); c,lab=connected_components(coo_matrix((np.ones(len(t)*2),(np.r_[t[:,0],t[:,1]],np.r_[t[:,1],t[:,2]])),(n,n)),False)
        lo=np.full((c,3),9e9); hi=-lo; np.minimum.at(lo,lab,q); np.maximum.at(hi,lab,q); kill=np.zeros(c,bool)
        for x0,x1 in BX[e['name']]: kill|=(lo[:,0]>x0)&(hi[:,0]<x1)&(lo[:,1]>1.2)&(hi[:,1]<3.62)&(hi[:,2]<-.25)
        k=kill[lab[t[:,0]]]; print(e['name'],e['lod'],'triangles out',k.sum(),'of',len(I),'parts',kill.sum()); I=I[~k]
    e['off']=out.tell(); e['ni']=int(I.size); out.write(a); out.write(I.astype('<i4').tobytes())
out.close(); json.dump(man,open(O+'fronts.json','w'))
