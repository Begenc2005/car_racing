import numpy as np,pickle,json,struct
S=pickle.load(open('stage2.pkl','rb')); M=S['M']; O='/home/claude/game/build_src/'
for k in list(M):
    if k[0]=='glass0' and ('glass1',k[1]) in M and len(M[('glass1',k[1])]['c'])==len(M[k]['c']): M[k]['c'][:,3]=np.clip(M[('glass1',k[1])]['c'][:,3]*1.25,0,1)
    if k[0]=='terrain':
        p=M[k]['p']; 
f=open(O+'city.bin','wb'); man=[]
for (nm,k),g in M.items():
    p,n=g['p'].astype('<f4'),g['n'].astype('<f4'); ln=np.linalg.norm(n,axis=1,keepdims=True); n=(n/np.maximum(ln,1e-6)).astype('<f4'); i=g['i'][:,[0,2,1]].astype('<i4')
    # drop degenerate
    a=p[i]; ar=np.linalg.norm(np.cross(a[:,1]-a[:,0],a[:,2]-a[:,0]),axis=1); i=i[ar>1e-7]
    if nm in('COLW','COLG','COLB'): 
        q=p[i].reshape(-1,3); man.append(dict(kind=nm,cx=0,cz=0,off=f.tell(),nv=len(q),ni=0)); f.write(q.astype('<f4').tobytes()); continue
    if nm=='terrain':
        import math
        c=g['c'].copy(); x,z=p[:,0],p[:,2]; c[:,2]=np.where((np.abs(x)<760)&(z>330)&(p[:,1]>2.2),1,0); g['c']=c
    e=dict(kind=nm,cx=int(k[0]),cz=int(k[1]),off=f.tell(),nv=len(p),ni=len(i)*3,sharp=0); f.write(p.tobytes()); f.write(n.tobytes()); f.write(g['u'].astype('<f4').tobytes()); f.write(g['w'].astype('<f4').tobytes()); f.write(np.clip(g['c'],0,1).astype('<f4').tobytes()); f.write(i.tobytes()); man.append(e)
f.close(); json.dump(man,open(O+'city.json','w')); print(len(man),'meshes')
sc=[1.25,1.2,1.2,1.1,3.6,3.0,3.0,3.0,2.5,1.5,2.0,2.4,2.4,2.4,1.5,3.0,2.0,3.0,2.0,2.0,2.0,2.5,4.0,1.0,2.0,2.0,3.0,6.0,1,1,1,1]
json.dump(sc,open('/home/claude/game/data/arch_scales.json','w'))
from collections import defaultdict
D=defaultdict(list)
for q in S['inst']: D[q[0]].append([round(float(v),3) for v in q[1:]])
json.dump(dict(inst=D,cars=[[c[0]]+[round(float(v),3) for v in c[1:]] for c in S['park_cars']],water=[[np.round(w[0],2).tolist(),w[1]] for w in S['WATER']],lamps=[[round(float(v),2) for v in l] for l in S['lamps']]),open('/home/claude/game/data/instances.json','w'))


json.dump([[int(b[0])]+[round(float(v),4) for v in b[1:]] for b in S['BIS']],open('/home/claude/game/data/fronts.json','w'),separators=(',',':')); print('fronts',len(S['BIS']))
