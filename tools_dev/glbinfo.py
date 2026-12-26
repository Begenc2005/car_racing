import json,struct,sys,numpy as np
f=open(sys.argv[1],'rb'); f.read(12); n,_=struct.unpack('<II',f.read(8)); j=json.loads(f.read(n))
nodes=j['nodes']; W={}
def m(nd):
    if 'matrix' in nd: return np.array(nd['matrix'],float).reshape(4,4).T
    M=np.eye(4)
    if 'scale' in nd: M=np.diag(nd['scale']+[1.])
    if 'rotation' in nd:
        x,y,z,w=nd['rotation']; R=np.eye(4); R[:3,:3]=[[1-2*(y*y+z*z),2*(x*y-z*w),2*(x*z+y*w)],[2*(x*y+z*w),1-2*(x*x+z*z),2*(y*z-x*w)],[2*(x*z-y*w),2*(y*z+x*w),1-2*(x*x+y*y)]]; M=R@M
    if 'translation' in nd: T=np.eye(4); T[:3,3]=nd['translation']; M=T@M
    return M
def walk(i,P,name):
    M=P@m(nodes[i]); nm=nodes[i].get('name','')
    if 'mesh' in nodes[i]:
        for k,p in enumerate(j['meshes'][nodes[i]['mesh']]['primitives']):
            a=j['accessors'][p['attributes']['POSITION']]; lo,hi=np.array(a['min']),np.array(a['max'])
            c=np.array([[*(np.where([b&1,b&2,b&4],hi,lo)),1] for b in range(8)])@M.T; t=j['accessors'][p['indices']]['count']//3 if 'indices' in p else a['count']//3
            mt=j['materials'][p['material']] if 'material' in p else {}
            print(f"{(name+'/'+nm)[-46:]:46s} {mt.get('name','-')[:20]:20s} {str([round(x,2) for x in mt.get('pbrMetallicRoughness',{}).get('baseColorFactor',[1,1,1,1])]):26s} {t:8d}", np.round(c[:,:3].min(0),2),np.round(c[:,:3].max(0),2))
    for c in nodes[i].get('children',[]): walk(c,M,nm)
for r in j['scenes'][0]['nodes']: walk(r,np.eye(4),'')
