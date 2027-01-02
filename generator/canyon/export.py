# meshes cut into 256 m cells for the engine
import numpy as np,pickle,json
d=pickle.load(open('out/mesh.pkl','rb')); O='/home/claude/game/build_src/canyon/'; f=open(O+'mesh.bin','wb'); J=dict(mesh=[],coll=[],tun=d['TUN'])
C=256.
for k,v in d['V'].items():
    if not len(v['p']): continue
    T=v['i'].astype(np.int64); cen=v['p'][T].mean(1); key=(np.floor((cen[:,0]+4096)/C).astype(int)*100+np.floor((cen[:,2]+4096)/C).astype(int))
    for q in np.unique(key):
        t=T[key==q]; u,inv=np.unique(t,return_inverse=True); inv=inv.reshape(-1,3); p=v['p'][u]; o=(p.min(0)+p.max(0))/2; o[1]=0
        e=dict(kind=k,off=f.tell(),nv=len(u),ni=inv.size,o=np.round(o,2).tolist())
        f.write((p-o).astype(np.float32).tobytes()); f.write(v['n'][u].astype(np.float32).tobytes()); f.write(v['uv'][u].astype(np.float32).tobytes()); f.write(v['uv2'][u].astype(np.float32).tobytes()); f.write(v['c'][u].astype(np.float32).tobytes()); f.write(inv.astype(np.int32).tobytes())
        if k=='road': e['grav']=int(2.5<np.median(v['uv2'][u][:,1])<3.5)
        J['mesh'].append(e)
# barrier collision: all strips of a cell in one soup
S={}
for G,ix,s in d['COLL']:
    tri=G[ix]; cen=tri.mean(1); key=(np.floor((cen[:,0]+4096)/C).astype(int)*100+np.floor((cen[:,2]+4096)/C).astype(int))
    for q in np.unique(key): S.setdefault((int(q),s),[]).append(tri[key==q])
for (q,s),L in S.items(): a=np.concatenate(L).astype(np.float32).reshape(-1,3); J['coll'].append(dict(off=f.tell(),n=len(a),s=s)); f.write(a.tobytes())
f.close(); json.dump(J,open(O+'mesh.json','w')); print(len(J['mesh']),'meshes',len(J['coll']),'coll')
