import json,struct,numpy as np
D='/home/claude/game/assets/cars/hero/'; IDS="kestrel vulcan sovereign gaplan toygar alabay meltem nocturne jeren falcone vesper basilisk solaris akhal samum yildirim".split()
def load(n,names=('body','bodyglass')):
    """triangles of the body in car space (x right, y up, z back) with a material name each"""
    b=open(D+n+'.glb','rb').read(); l=struct.unpack('<I',b[12:16])[0]; g=json.loads(b[20:20+l]); B=b[28+l:]
    def acc(i):
        a=g['accessors'][i]; v=g['bufferViews'][a['bufferView']]; t={5126:'<f4',5123:'<u2',5125:'<u4',5121:'u1'}[a['componentType']]; k={'SCALAR':1,'VEC2':2,'VEC3':3,'VEC4':4}[a['type']]; return np.frombuffer(B,t,a['count']*k,v.get('byteOffset',0)+a.get('byteOffset',0)).reshape(-1,k)
    V=[];T=[];M=[];N=[];o=0;mats=[m.get('name') for m in g['materials']]
    for nd in g['nodes']:
        if nd.get('name') not in names or 'mesh' not in nd: continue
        t=np.array(nd.get('translation',[0,0,0]),'f4'); assert 'matrix' not in nd
        R=np.eye(3)
        if 'rotation' in nd: x,y,z,w=nd['rotation']; R=np.array([[1-2*(y*y+z*z),2*(x*y-z*w),2*(x*z+y*w)],[2*(x*y+z*w),1-2*(x*x+z*z),2*(y*z-x*w)],[2*(x*z-y*w),2*(y*z+x*w),1-2*(x*x+y*y)]])
        s=np.array(nd.get('scale',[1,1,1]))
        for p in g['meshes'][nd['mesh']]['primitives']:
            v=(acc(p['attributes']['POSITION'])*s)@R.T+t; n=acc(p['attributes']['NORMAL'])@R.T if 'NORMAL' in p['attributes'] else np.zeros_like(v); i=acc(p['indices']).astype('i4').reshape(-1,3)+o; V.append(v);N.append(n);T.append(i);M+= [mats[p['material']]]*len(i);o+=len(v)
    return np.concatenate(V).astype('f4'),np.concatenate(T),np.array(M),np.concatenate(N).astype('f4')
