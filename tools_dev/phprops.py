import bpy,sys,os,json,math,mathutils
P='/home/claude/assets/ph/models/'; OUT='/home/claude/game/assets/props/'; os.makedirs(OUT,exist_ok=True)
J={'bench':('modular_street_seating',900,None,512),'hydrant':('fire_hydrant',900,'first',512),'ubox1':('utility_box_01',700,None,512),'ubox2':('utility_box_02',900,None,512),'bin':('metal_trash_can',900,'first',512),'planter':('planter_box_01',700,None,512),'cafe':('outdoor_table_chair_set_01',1800,None,512),'barrier':('concrete_road_barrier',700,None,512),'trash':('trashbag',500,None,512)}
for n,(src,tris,mode,ts) in J.items():
    if len(sys.argv)>sys.argv.index('-P')+2 and n not in sys.argv: continue
    bpy.ops.wm.read_factory_settings(use_empty=True); bpy.ops.import_scene.gltf(filepath=f'{P}{src}/{src}.gltf')
    ob=[o for o in bpy.context.scene.objects if o.type=='MESH']
    def bb(o): q=[o.matrix_world@mathutils.Vector(c) for c in o.bound_box]; return [min(v[i] for v in q) for i in range(3)],[max(v[i] for v in q) for i in range(3)]
    ob.sort(key=lambda o:bb(o)[0][0])
    print('SRC',n,[(o.name[:24],len(o.data.polygons),[round(x,2) for x in bb(o)[0]],[round(b-a,2) for a,b in zip(*bb(o))]) for o in ob][:12])
    if n=='bench': ob=[o for o in ob if bb(o)[0][0]<-.03 and bb(o)[1][0]<.15 and 'suspended' not in o.name and 'connector' not in o.name]
    if mode=='first':
        x0=bb(ob[0]); lim=x0[1][0]+.05; ob=[o for o in ob if bb(o)[0][0]<lim]
    for o in bpy.context.selected_objects: o.select_set(False)
    for o in ob: o.select_set(True)
    bpy.context.view_layer.objects.active=ob[0]
    if len(ob)>1: bpy.ops.object.join()
    o=bpy.context.view_layer.objects.active; o.data=o.data.copy() if o.data.users>1 else o.data; M=o.matrix_world.copy(); o.parent=None; o.data.transform(M); o.matrix_basis=mathutils.Matrix.Identity(4)
    co=[v.co for v in o.data.vertices]; mn=[min(c[i] for c in co) for i in range(3)]; mx=[max(c[i] for c in co) for i in range(3)]; o.data.transform(mathutils.Matrix.Translation((-(mn[0]+mx[0])/2,-(mn[1]+mx[1])/2,-mn[2])))
    t=sum(len(p.vertices)-2 for p in o.data.polygons)
    if t>tris: d=o.modifiers.new('d','DECIMATE'); d.ratio=tris/t; bpy.ops.object.modifier_apply(modifier='d')
    for im in bpy.data.images:
        if im.size[0]>ts: im.scale(ts,ts)
    for x in list(bpy.context.scene.objects):
        if x is not o: bpy.data.objects.remove(x)
    o.name=n; print('OK',n,t,'->',sum(len(p.vertices)-2 for p in o.data.polygons),[round(b-a,2) for a,b in zip(mn,mx)],len(o.data.materials))
    bpy.ops.export_scene.gltf(filepath=OUT+n+'.glb',use_selection=False,export_format='GLB',export_image_format='JPEG',export_animations=False)
