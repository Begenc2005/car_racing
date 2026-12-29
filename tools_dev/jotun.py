# jotun.py : evaluate the pick-up's modifier stack at game density and write a flat glb ("Object" / material kept)
import bpy,sys,re,gc
RAW='/home/claude/assets/raw/new/0d40b8ff.blend'; OUT='/home/claude/assets/raw/new/pickup.glb'
bpy.ops.wm.open_mainfile(filepath=RAW,load_ui=False,use_scripts=False); sc=bpy.context.scene
DROP=re.compile(r'^(Text\.|Retopo_Text\.(001|003|004|005|006|007|009|010)|Québec|Cube\.00[12]|Plane\.001$|Nut\.0|Roundcube|Lattice|chromove_dily\.000)')
targets=set()
for o in bpy.data.objects:
    for m in o.modifiers:
        if m.type in('SHRINKWRAP','BOOLEAN','DATA_TRANSFER') and getattr(m,'target',None): targets.add(m.target.name)
        if m.type=='BOOLEAN' and m.object: targets.add(m.object.name)
print('TARGETS',targets)
R=[]
for o in list(bpy.data.objects):
    if o.type not in('MESH','CURVE','SURFACE','FONT'): continue
    vis=not o.hide_render and not DROP.search(o.name)
    mats=' '.join(s.material.name for s in o.material_slots if s.material); paint='Car Paint.003' in mats or o.name=='body.007'
    for m in o.modifiers:
        if m.type=='SUBSURF':
            n=m.render_levels
            if o.name in targets and not vis: m.levels=min(n,4)
            else: m.levels=min(n,2 if paint else 1)
            m.show_viewport=True
        elif m.type=='BEVEL': m.segments=min(m.segments,2 if paint else 1); m.show_viewport=True
        elif m.type=='DECIMATE' and o.name.startswith('Tire'): m.ratio=.02; m.show_viewport=True
        else: m.show_viewport=m.show_render
        if m.type in('BOOLEAN','SHRINKWRAP') and 'jotun' in str(getattr(getattr(m,'object',None) or getattr(m,'target',None),'name','')).lower(): print('NOLETTER',o.name,m.type); m.show_viewport=False
    o.hide_viewport=not(vis or o.name in targets); 
    if vis: R.append(o)
bpy.context.view_layer.update(); dg=bpy.context.evaluated_depsgraph_get(); tot=0; new=[]
for o in R:
    e=o.evaluated_get(dg)
    try: me=bpy.data.meshes.new_from_object(e,preserve_all_data_layers=False,depsgraph=dg)
    except Exception as x: print('ERR',o.name,x); continue
    if not me or not me.polygons: continue
    n=len(me.polygons); tot+=n; q=bpy.data.objects.new('P_'+re.sub(r'\W','_',o.name),me); q.matrix_world=o.matrix_world.copy(); new.append(q); print('OUT',q.name,n,[m.name if m else None for m in me.materials])
print('TOTAL',tot)
for o in list(bpy.data.objects):
    if o not in new: bpy.data.objects.remove(o)
for q in new: sc.collection.objects.link(q)
for m in bpy.data.materials:
    m.use_nodes=False
bpy.ops.export_scene.gltf(filepath=OUT,export_format='GLB',export_apply=False,export_materials='EXPORT',export_image_format='NONE',export_yup=True,export_animations=False,export_draco_mesh_compression_enable=False)
