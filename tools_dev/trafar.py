# blender -b -P trafar.py : ~2300 triangle versions of the traffic cars for the distance (same texture atlas)
import bpy,bmesh,glob,os,numpy as np
G='/home/claude/game/assets/cars/traffic/'
from mathutils import Vector; from mathutils.bvhtree import BVHTree; from mathutils.interpolate import poly_3d_calc
def reuv(src,o):
    '''texture coordinates for the light mesh: every face stays inside one island of the original atlas'''
    m=src.data; m.calc_loop_triangles(); T=[tuple(t.vertices) for t in m.loop_triangles]; TL=[tuple(t.loops) for t in m.loop_triangles]; V=[v.co.copy() for v in m.vertices]; uv=np.empty(len(m.loops)*2,'f4'); m.uv_layers[0].data.foreach_get('uv',uv); uv=uv.reshape(-1,2); key=np.unique(np.round(uv*8192).astype(int),axis=0,return_inverse=True)[1].reshape(-1); par=list(range(key.max()+1))
    def f(a):
        while par[a]!=a: par[a]=par[par[a]]; a=par[a]
        return a
    for l in TL:
        a=f(key[l[0]])
        for q in l[1:]: b=f(key[q]); par[b]=a
    isl=[f(key[l[0]]) for l in TL]; B=BVHTree.FromPolygons(V,T)
    def at(p):
        h=B.find_nearest(p); i=h[2]; w=poly_3d_calc([V[k] for k in T[i]],h[0]); return isl[i],sum(uv[TL[i][k]]*w[k] for k in range(3))
    U=o.data.uv_layers[0].data
    for p in o.data.polygons:
        i0,u0=at(p.center)
        for l in p.loop_indices:
            c=o.data.vertices[o.data.loops[l].vertex_index].co; r=u0
            for g in(.08,.35,.65):
                i,u=at(c.lerp(p.center,g))
                if i==i0: r=u; break
            U[l].uv=(float(r[0]),float(r[1]))
for f in sorted(glob.glob(G+'*.glb')):
    c=os.path.basename(f)[:-4]
    if c.endswith('_far'): continue
    bpy.ops.wm.read_factory_settings(use_empty=True); bpy.ops.import_scene.gltf(filepath=f); o=[x for x in bpy.context.scene.objects if x.type=='MESH'][0]; n0=len(o.data.polygons); bpy.ops.object.select_all(action='DESELECT'); src=o.copy(); src.data=o.data.copy(); bpy.context.scene.collection.objects.link(src); src.select_set(False); o.select_set(True); bpy.context.view_layer.objects.active=o; T={'suvhd':9500,'bus':5000,'ambulance':3600,'van':3000}.get(c,2600)
    for ds in(2e-4,.004,.01,.018,.03):
        bm=bmesh.new(); bm.from_mesh(o.data); bmesh.ops.remove_doubles(bm,verts=bm.verts,dist=ds); bmesh.ops.dissolve_degenerate(bm,edges=bm.edges,dist=1e-5); bm.to_mesh(o.data); bm.free(); n=len(o.data.polygons)
        if n>T*1.05: d=o.modifiers.new('d','DECIMATE'); d.ratio=T/n; bpy.ops.object.modifier_apply(modifier='d')
        if len(o.data.polygons)<=T*1.3: break
    for p in o.data.polygons: p.use_smooth=True
    t=o.modifiers.new('t','DATA_TRANSFER'); t.object=src; t.use_loop_data=True; t.data_types_loops={'CUSTOM_NORMAL'}; t.loop_mapping='POLYINTERP_NEAREST'; bpy.ops.object.modifier_apply(modifier='t'); reuv(src,o); bpy.data.objects.remove(src); o.name=c+'_far'
    bpy.ops.export_scene.gltf(filepath=G+c+'_far.glb',use_selection=True,export_format='GLB',export_vertex_color='ACTIVE',export_all_vertex_colors=False,export_animations=False,export_tangents=False,export_materials='NONE'); print('TF',c,n0,'->',len(o.data.polygons),'ds',ds)
