"""make every piece of a car face outwards: free path along +normal against -normal, voted per connected piece"""
import bpy,bmesh,numpy as np
from mathutils import Vector
from mathutils.bvhtree import BVHTree
def islands(me):
    n=len(me.vertices); co=np.empty(n*3,np.float32); me.vertices.foreach_get('co',co); co=np.round(co.reshape(-1,3)*20000).astype(np.int64)
    _,w=np.unique(co,axis=0,return_inverse=True); w=w.ravel(); m=len(me.polygons); lv=np.empty(len(me.loops),np.int32); me.loops.foreach_get('vertex_index',lv); lt=np.empty(m,np.int32); me.polygons.foreach_get('loop_total',lt)
    f=np.repeat(np.arange(m),lt); v=w[lv]; lab=np.arange(m)
    for _ in range(4000):
        vm=np.full(w.max()+1,m,np.int64); np.minimum.at(vm,v,lab[f]); nl=lab.copy(); np.minimum.at(nl,f,vm[v])
        # pointer jumping speeds the spreading up
        nl=nl[nl]
        if (nl==lab).all(): break
        lab=nl
    return lab
def run(obs,log=True):
    V=[];F=[]
    for o in obs:
        b=len(V); V+=[v.co[:] for v in o.data.vertices]; F+=[[b+i for i in p.vertices] for p in o.data.polygons]
    T=BVHTree.FromPolygons(V,F); rng=np.random.default_rng(1); tot=0
    for o in obs:
        me=o.data; m=len(me.polygons)
        if not m: continue
        lab=islands(me); c=np.empty(m*3,np.float32); me.polygons.foreach_get('center',c); c=c.reshape(-1,3); nr=np.empty(m*3,np.float32); me.polygons.foreach_get('normal',nr); nr=nr.reshape(-1,3); ar=np.empty(m,np.float32); me.polygons.foreach_get('area',ar)
        flip=np.zeros(m,bool); order=np.argsort(lab,kind='stable'); ul,st=np.unique(lab[order],return_index=True); st=list(st)+[m]
        for k in range(len(ul)):
            idx=order[st[k]:st[k+1]]; A=ar[idx]
            if A.sum()<=0: continue
            q=rng.choice(idx,size=min(48,max(6,len(idx))),p=A/A.sum()); s=[0.,0.]
            for i in q:
                n=Vector(nr[i]); p=Vector(c[i])
                for t in range(2):
                    j=Vector(rng.normal(size=3)*(.0 if t==0 else .45)); 
                    for w,sg in((0,1),(1,-1)):
                        d=(n*sg+j).normalized()
                        if d.dot(n)*sg<.2: d=n*sg
                        h=T.ray_cast(p+n*sg*.0015,d,6.0); s[w]+=6.0 if h[0] is None else min(h[3],6.0)
            if s[1]>s[0]*1.25: flip[idx]=True
        ln=np.empty(len(me.loops)*3,np.float32); me.corner_normals.foreach_get('vector',ln); ln=ln.reshape(-1,3); lv=np.empty(len(me.loops),np.int32); me.loops.foreach_get('vertex_index',lv); ls=np.empty(m,np.int32); me.polygons.foreach_get('loop_start',ls); lt=np.empty(m,np.int32); me.polygons.foreach_get('loop_total',lt)
        # shading normals have to look the same way as the (new) face
        fn=np.repeat(nr*np.where(flip,-1.,1.)[:,None],lt,axis=0); dt=(ln*fn).sum(1); fi=np.repeat(np.arange(m),lt); ds=np.zeros(m); np.add.at(ds,fi,dt); neg=ds<0
        if not flip.any() and neg.mean()<.002: continue
        tot+=int(flip.sum())
        # rebuild the mesh with the flipped pieces reversed, keeping uv and materials
        mi=np.empty(m,np.int32); me.polygons.foreach_get('material_index',mi); uv=None
        if me.uv_layers: uv=np.empty(len(me.loops)*2,np.float32); me.uv_layers[0].data.foreach_get('uv',uv); uv=uv.reshape(-1,2)
        perm=[]
        for i in range(m): r=range(ls[i],ls[i]+lt[i]); perm+=reversed(r) if flip[i] else r
        perm=np.array(perm); sg=np.where(np.repeat(neg,lt),-1.,1.)[:,None]
        nm=bpy.data.meshes.new(me.name); nv=len(me.vertices); co=np.empty(nv*3,np.float32); me.vertices.foreach_get('co',co)
        nm.vertices.add(nv); nm.vertices.foreach_set('co',co); nm.loops.add(len(perm)); nm.loops.foreach_set('vertex_index',lv[perm]); nm.polygons.add(m); s0=np.concatenate([[0],np.cumsum(lt)[:-1]]).astype(np.int32); nm.polygons.foreach_set('loop_start',s0)
        nm.update(calc_edges=True); nm.polygons.foreach_set('material_index',mi); nm.polygons.foreach_set('use_smooth',np.ones(m,bool))
        for x in me.materials: nm.materials.append(x)
        if uv is not None: l=nm.uv_layers.new(name='UVMap'); l.data.foreach_set('uv',uv[perm].ravel())
        nm.normals_split_custom_set((ln[perm]*sg).tolist()); nm.update(); o.data=nm
        if log: print('FLIP',o.name,o.get('m0',''),int(flip.sum()),'neg',int(neg.sum()),'/',m)
    print('ORIENT flipped',tot)
