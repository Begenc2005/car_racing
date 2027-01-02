# small stones from scans (shape only) and the distance to the next road, for what lies about beside it
import json,numpy as np,struct,zstandard as zs,ctypes,sys
sys.path.insert(0,'/home/claude/canyon'); P='/home/claude/assets/ph/models/'; O='/home/claude/game/world/canyon/'
from meshoptimizer import simplify,generate_vertex_remap,remap_vertex_buffer,remap_index_buffer
def load(k):
    g=json.load(open(P+k+'/'+k+'.gltf')); B=[open(P+k+'/'+b['uri'],'rb').read() for b in g['buffers']]; out=[]
    def acc(i):
        a=g['accessors'][i]; v=g['bufferViews'][a['bufferView']]; t={5126:'<f4',5123:'<u2',5125:'<u4'}[a['componentType']]; n={'SCALAR':1,'VEC2':2,'VEC3':3,'VEC4':4}[a['type']]; o=v.get('byteOffset',0)+a.get('byteOffset',0); return np.frombuffer(B[v['buffer']],t,a['count']*n,o).reshape(-1,n)
    for m in g['meshes']:
        V=[];I=[];o=0
        for p in m['primitives']: v=acc(p['attributes']['POSITION']); V.append(v); I.append(acc(p['indices']).ravel()+o); o+=len(v)
        out.append((np.concatenate(V).astype('f4'),np.concatenate(I).astype('u4')))
    return out
def weld(v,i):
    u,inv=np.unique(np.round(v,5),axis=0,return_inverse=True); i=inv.ravel()[i].astype('u4').reshape(-1,3); i=i[(i[:,0]!=i[:,1])&(i[:,1]!=i[:,2])&(i[:,0]!=i[:,2])]; return u.astype('f4'),i.ravel()
def nrm(v,i):
    t=i.reshape(-1,3); f=np.cross(v[t[:,1]]-v[t[:,0]],v[t[:,2]]-v[t[:,0]]); n=np.zeros_like(v); [np.add.at(n,t[:,q],f) for q in range(3)]; return n/np.maximum(np.linalg.norm(n,axis=1,keepdims=True),1e-9)
S=[]
for k in ('namaqualand_stones_01','stone_01','namaqualand_rocks_01'):
    for v,i in load(k):
        v,i=weld(v,i); v=v-(v.min(0)+v.max(0))/2; ax=np.argsort(np.ptp(v,axis=0)); 
        if ax[0]!=1: v=v[:,[ax[1],ax[0],ax[2]]]*np.array([1,1,1 if np.linalg.det(np.eye(3)[[ax[1],ax[0],ax[2]]])>0 else -1],'f4')      # flat side down
        v=(v/np.ptp(v,axis=0).max()).astype('f4'); S.append((v,i)); print(k,len(i)//3,np.round(np.ptp(v,axis=0),2))
S=S[:9]; f=open(O+'stones.bin','wb'); f.write(struct.pack('<i',len(S)))
for v,i in S:
    for T in (260,90,34):
        d=np.zeros(len(i),'u4'); n=simplify(d,i.astype('u4'),v,target_index_count=T*3,target_error=.6); j=d[:n]; u,inv=np.unique(j,return_inverse=True); w=v[u].copy(); inv=inv.astype('<u4').ravel(); nn=nrm(w,inv); f.write(struct.pack('<ii',len(w),len(inv))); f.write(w.astype('<f4').tobytes()); f.write(nn.astype('<f4').tobytes()); f.write(inv.astype('<i4').tobytes()); print(len(w),len(inv)//3,end=' ')
f.close(); print()
rd=np.fromfile('out/rd.bin','<f4').reshape(4096,4096); print('rd',rd.min(),rd.max(),(rd<0).mean(),(rd==0).mean()); q=np.clip(rd*8+8,0,255).astype('u1'); open(O+'rd.zst','wb').write(zs.ZstdCompressor(level=19).compress(q.tobytes()))
