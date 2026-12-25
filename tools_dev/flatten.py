# blender -b --factory-startup -P flatten.py -- in.blend out.blend [K]   evaluated meshes, one object per part, size based detail budget
import bpy,sys,re,math,time
import numpy as np
from mathutils import Vector,Matrix
a=sys.argv[sys.argv.index('--')+1:]; K=float(a[2]) if len(a)>2 else 1.0
bpy.ops.wm.open_mainfile(filepath=a[0],use_scripts=False,load_ui=False); sc=bpy.context.scene
import os
KEEP=os.environ.get('KEEP'); LV=os.environ.get('LEVEL','')   # KEEP: never reduce these; LEVEL: 'regex:level;...' subdivision override
for o in bpy.context.view_layer.objects:
    for m in o.modifiers:
        if m.type=='SOLIDIFY' and not os.environ.get('SHELL2'): m.use_rim_only=True; m.use_rim=True
        if m.type=='SUBSURF':
            for q in LV.split(';'):
                if ':' in q and re.search(q.split(':')[0],o.name): m.levels=int(q.split(':')[1])
bpy.context.view_layer.update(); dg=bpy.context.evaluated_depsgraph_get()
src=[o for o in bpy.context.view_layer.objects if o.type=='MESH' and o.visible_get() and not o.hide_render]; new=[]; t0=0; t1=0
for o in src:
    e=o.evaluated_get(dg); me=bpy.data.meshes.new_from_object(e,preserve_all_data_layers=False,depsgraph=dg); me.transform(o.matrix_world)
    if o.matrix_world.determinant()<0: me.flip_normals()
    n=bpy.data.objects.new('F_'+o.name,me); new.append(n)
for o in list(bpy.data.objects):
    if o not in new: bpy.data.objects.remove(o)
for c in list(bpy.data.collections): bpy.data.collections.remove(c)
for n in new: sc.collection.objects.link(n); n.name=n.name[2:]
for n in new:
    me=n.data; P=np.empty(len(me.vertices)*3,np.float32); me.vertices.foreach_get('co',P); P=P.reshape(-1,3)
    if len(P)==0: bpy.data.objects.remove(n); continue
    d=float(np.linalg.norm(P.max(0)-P.min(0))); t=sum(len(p.vertices)-2 for p in me.polygons); t0+=t; lim=K*(80+11000*d**1.4)
    # normals before reduction are kept through a data transfer
    if t>lim*1.05 and not (KEEP and re.search(KEEP,n.name)):
        s=bpy.data.objects.new('s',me.copy()); sc.collection.objects.link(s); bpy.context.view_layer.objects.active=n; n.select_set(True)
        m=n.modifiers.new('d','DECIMATE'); m.ratio=lim/t; m.use_collapse_triangulate=True; bpy.ops.object.modifier_apply(modifier='d')
        if len(n.data.polygons)>0:
            m=n.modifiers.new('t','DATA_TRANSFER'); m.object=s; m.use_loop_data=True; m.data_types_loops={'CUSTOM_NORMAL'}; m.loop_mapping='POLYINTERP_NEAREST'; bpy.ops.object.modifier_apply(modifier='t')
        n.select_set(False); bpy.data.objects.remove(s)
    t1+=sum(len(p.vertices)-2 for p in n.data.polygons)
for im in list(bpy.data.images):
    if im.size[0]>1024: im.scale(1024,int(1024*im.size[1]/im.size[0]))
    if im.size[0]: 
        try: im.pack()
        except Exception as ex: print('img',im.name,ex)
bpy.ops.outliner.orphans_purge(do_recursive=True)
print('FLAT',a[0],'objs',len(new),'tris',t0,'->',t1); bpy.ops.wm.save_as_mainfile(filepath=a[1],compress=True)
