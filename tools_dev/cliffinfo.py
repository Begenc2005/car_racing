import bpy,sys,glob,os,mathutils,math
D='/home/claude/assets/raw/cliff/'; ids=sys.argv[sys.argv.index('--')+1:]
for i in ids:
    bpy.ops.wm.read_factory_settings(use_empty=True)
    with bpy.data.libraries.load(D+i+'.blend') as (a,b): b.objects=a.objects
    ob=[o for o in bpy.data.objects if o.type=='MESH']
    for o in ob: bpy.context.scene.collection.objects.link(o)
    bpy.context.view_layer.update()
    print('==',i,[(o.name,len(o.data.polygons),[round(v,1) for v in o.dimensions],[round(v,2) for v in o.scale],[round(math.degrees(v)) for v in o.rotation_euler],o.parent and o.parent.name) for o in ob][:4])
    for im in bpy.data.images: print('   img',im.name,im.size[:],im.colorspace_settings.name)
    for m in bpy.data.materials:
        if m.use_nodes: print('   mat',m.name,[n.type for n in m.node_tree.nodes][:14])
    # preview
    P=[o.matrix_world@mathutils.Vector(c) for o in ob for c in o.bound_box]; lo=[min(p[k] for p in P) for k in range(3)]; hi=[max(p[k] for p in P) for k in range(3)]; c=mathutils.Vector([(a+b)/2 for a,b in zip(lo,hi)]); r=max(b-a for a,b in zip(lo,hi)); print('   lo',[round(v,1) for v in lo],'hi',[round(v,1) for v in hi])
    sc=bpy.context.scene; sc.render.engine='BLENDER_WORKBENCH'; sc.display.shading.light='STUDIO'; sc.display.shading.color_type='TEXTURE'; sc.render.resolution_x=360; sc.render.resolution_y=300; cam=bpy.data.objects.new('c',bpy.data.cameras.new('c')); sc.collection.objects.link(cam); sc.camera=cam; cam.data.clip_end=1e5; cam.data.type='ORTHO'; cam.data.ortho_scale=r*1.25
    for k,(az,el) in enumerate(((0,15),(90,15),(180,15),(270,15),(0,85))):
        a=math.radians(az); e=math.radians(el); d=mathutils.Vector((math.sin(a)*math.cos(e),-math.cos(a)*math.cos(e),math.sin(e))); cam.location=c+d*r*3; cam.rotation_euler=(-d).to_track_quat('-Z','Y').to_euler(); sc.render.filepath='/tmp/cl_%s_%d.png'%(i,k); bpy.ops.render.render(write_still=True)
