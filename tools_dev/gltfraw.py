import json,numpy as np,sys,os
f,out=sys.argv[1:3]; os.makedirs(out,exist_ok=True); j=json.load(open(f)); d=os.path.dirname(f); bufs=[np.memmap(d+'/'+b['uri'],mode='r',dtype='u1') for b in j['buffers']]
def acc(i):
    a=j['accessors'][i]; v=j['bufferViews'][a['bufferView']]; dt={5126:'f4',5125:'u4',5123:'u2',5121:'u1'}[a['componentType']]; c={'SCALAR':1,'VEC2':2,'VEC3':3,'VEC4':4}[a['type']]; o=v.get('byteOffset',0)+a.get('byteOffset',0); sz=np.dtype(dt).itemsize*c; assert v.get('byteStride',sz)==sz; return np.frombuffer(bufs[v['buffer']],dt,a['count']*c,o).reshape(-1,c)
print([ (n.get('name'),n.get('mesh'),n.get('translation'),n.get('scale'),n.get('rotation')) for n in j['nodes']]); mats=[m['name'] for m in j['materials']]; print(mats,[i['uri'] for i in j['images']])
pick=sys.argv[3].split(',') if len(sys.argv)>3 else None; T=[];U=[];M=[];N=[]
for n in j['nodes']:
    if 'mesh' not in n or (pick and n['name'] not in pick): continue
    for p in j['meshes'][n['mesh']]['primitives']:
        A=p['attributes']; I=acc(p['indices']).reshape(-1,3); P=acc(A['POSITION']); print(n['name'],mats[p['material']],len(I),P.min(0),P.max(0)); 
        T.append(P[I][:,:,[0,2,1]]*np.array([1,-1,1],'f4')); u=acc(A['TEXCOORD_0'])[I].copy(); u[...,1]=1-u[...,1]; U.append(u); N.append(acc(A['NORMAL'])[I][:,:,[0,2,1]]*np.array([1,-1,1],'f4')); M.append(np.full(len(I),p['material']))
if T:
    M=np.concatenate(M); leaf=np.array([any(k in m for k in('twig','leaf','leaves','needle')) for m in mats])[M]; np.savez(out+'/raw.npz',t=np.concatenate(T),u=np.concatenate(U),m=M,n=np.concatenate(N),leaf=leaf,mats=np.array(mats)); print('leaf',leaf.sum(),'of',len(M))
