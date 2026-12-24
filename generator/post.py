"""Remove anything solid that ended up on a race line after the city was regenerated."""
import json,numpy as np
G='/home/claude/game/data/'; J=json.load(open(G+'instances.json')); T=json.load(open(G+'tracks.json')); C=[];W=[]
for v in T.values(): c=np.array(v['c']).reshape(-1,3); C.append(c); W.append(np.array(v['w']))
C=np.concatenate(C); W=np.concatenate(W); from scipy.spatial import cKDTree; kd=cKDTree(C[:,[0,2]]); n=0
R={'treeA':1.,'treeB':1.,'treeC':1.2,'palm':.8,'pine':1.,'lamp1':.5,'lamp2':.5,'lamp3':.5,'tl_arm':.4,'tl_pole':.4,'bench':1.,'hydrant':.6,'ubox1':.9,'ubox2':1.,'bin':.7,'planter':.8,'cafe':1.}
def bad(p,r):
    for j in kd.query_ball_point([p[0],p[2]],9.):
        if abs(C[j,1]-p[1])<7 and np.hypot(C[j,0]-p[0],C[j,2]-p[2])<W[j]+r-.6: return True
    return False
for k,r in R.items():
    a=J['inst'].get(k,[]); b=[q for q in a if not bad(q,r)]; n+=len(a)-len(b); J['inst'][k]=b
a=J['cars']; J['cars']=[c for c in a if not bad(c[1:4],.2)]; print('removed',n,'props',len(a)-len(J['cars']),'cars'); json.dump(J,open(G+'instances.json','w'))
