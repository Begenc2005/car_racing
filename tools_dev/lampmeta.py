import sys,json,glob,numpy as np; sys.path.insert(0,'/home/claude/tools')
from gear import Glb
for f in sorted(glob.glob('/home/claude/game/data/hero/*.json')):
    d=json.load(open(f)); c=d['id']; g=Glb('/home/claude/game/assets/cars/hero/%s.glb'%c); acc={'head':[],'tail':[]}
    def world(n,M,out):
        T=np.eye(4)
        if 'matrix' in n: T=np.array(n['matrix']).reshape(4,4).T
        else:
            if 'scale' in n: T=np.diag(list(n['scale'])+[1.])@T
            if 'rotation' in n: x,y,z,w=n['rotation']; R=np.array([[1-2*(y*y+z*z),2*(x*y-z*w),2*(x*z+y*w)],[2*(x*y+z*w),1-2*(x*x+z*z),2*(y*z-x*w)],[2*(x*z-y*w),2*(y*z+x*w),1-2*(x*x+y*y)]]); Q=np.eye(4); Q[:3,:3]=R; T=Q@T
            if 'translation' in n: Q=np.eye(4); Q[:3,3]=n['translation']; T=Q@T
        M=M@T
        if 'mesh' in n:
            for p in g.j['meshes'][n['mesh']]['primitives']:
                mt=g.j['materials'][p['material']]['name'] if 'material' in p else ''
                for k in acc:
                    if mt.startswith('lamp_'+k): v=g.arr(p['attributes']['POSITION']).astype(float); i=g.arr(p['indices']).reshape(-1,3); v=(np.c_[v,np.ones(len(v))]@M.T)[:,:3]; acc[k].append(v[i])
        for q in n.get('children',[]): world(g.j['nodes'][q],M,out)
    for q in g.j['scenes'][0]['nodes']: world(g.j['nodes'][q],np.eye(4),None)
    r={}
    for k,z in(('head',-1),('tail',1)):
        if not acc[k]: r[k]=None; continue
        t=np.concatenate(acc[k]); a=np.linalg.norm(np.cross(t[:,1]-t[:,0],t[:,2]-t[:,0]),axis=1); m=t.mean(1); s=(m[:,2]*z>d['size'][1]*.25)&(np.abs(m[:,0])>.25); 
        if not s.any(): r[k]=None; continue
        x=np.abs(m[s,0]); w=a[s]; r[k]=[round(float(np.average(x,weights=w)),3),round(float(np.average(m[s,1],weights=w)),3),round(float(np.average(m[s,2],weights=w)),3)]
    print(c,d['size'],r); d['lh']=r['head'] or [d['size'][0]*.36,.62,-d['size'][1]*.44]; d['lt']=r['tail'] or [d['size'][0]*.36,.72,d['size'][1]*.47]; json.dump(d,open(f,"w"),indent=1)
