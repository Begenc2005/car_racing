# blender -b -P trafar.py : ~2300 triangle versions of the traffic cars for the distance (same texture atlas)
import bpy,bmesh,glob,os,numpy as np
G='/home/claude/game/assets/cars/traffic/'
for f in sorted(glob.glob(G+'*.glb')):
    c=os.path.basename(f)[:-4]
    if c.endswith('_far'): continue
    bpy.ops.wm.read_factory_settings(use_empty=True); bpy.ops.import_scene.gltf(filepath=f); o=[x for x in bpy.context.scene.objects if x.type=='MESH'][0]; n0=len(o.data.polygons); bpy.ops.object.select_all(action='DESELECT'); src=o.copy(); src.data=o.data.copy(); bpy.context.scene.collection.objects.link(src); src.select_set(False); o.select_set(True); bpy.context.view_layer.objects.active=o; T=2300
    for ds in(2e-4,.004,.01,.018,.03):
        bm=bmesh.new(); bm.from_mesh(o.data); bmesh.ops.remove_doubles(bm,verts=bm.verts,dist=ds); bmesh.ops.dissolve_degenerate(bm,edges=bm.edges,dist=1e-5); bm.to_mesh(o.data); bm.free(); n=len(o.data.polygons)
        if n>T*1.05: d=o.modifiers.new('d','DECIMATE'); d.ratio=T/n; bpy.ops.object.modifier_apply(modifier='d')
        if len(o.data.polygons)<=T*1.3: break
    for p in o.data.polygons: p.use_smooth=True
    t=o.modifiers.new('t','DATA_TRANSFER'); t.object=src; t.use_loop_data=True; t.data_types_loops={'CUSTOM_NORMAL','UV'}; t.loop_mapping='POLYINTERP_NEAREST'; bpy.ops.object.modifier_apply(modifier='t'); bpy.data.objects.remove(src); o.name=c+'_far'
    bpy.ops.export_scene.gltf(filepath=G+c+'_far.glb',use_selection=True,export_format='GLB',export_vertex_color='ACTIVE',export_all_vertex_colors=False,export_animations=False,export_tangents=False,export_materials='NONE'); print('TF',c,n0,'->',len(o.data.polygons),'ds',ds)
