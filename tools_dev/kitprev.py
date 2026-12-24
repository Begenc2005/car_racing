import bpy,sys,math,mathutils
a=sys.argv[sys.argv.index('--')+1:]
bpy.ops.wm.read_factory_settings(use_empty=True); sc=bpy.context.scene
bpy.ops.import_scene.gltf(filepath=a[0])
obs=[o for o in sc.objects if o.type=='MESH']
mn=mathutils.Vector((1e9,)*3); mx=-mn
for o in obs:
    bb=[o.matrix_world@mathutils.Vector(c) for c in o.bound_box]
    l=[min(v[i] for v in bb) for i in range(3)]; h=[max(v[i] for v in bb) for i in range(3)]
    print('OBJ',o.name,len(o.data.polygons),[round(x,2) for x in l],[round(y-x,2) for x,y in zip(l,h)],[m.name for m in o.data.materials])
    for i in range(3): mn[i]=min(mn[i],l[i]); mx[i]=max(mx[i],h[i])
C=(mn+mx)/2; S=mx-mn
w=bpy.data.worlds.new('w'); sc.world=w; w.use_nodes=True; e=w.node_tree.nodes.new('ShaderNodeTexEnvironment'); e.image=bpy.data.images.load('/home/claude/tools/hdri/kloofendal_48d_partly_cloudy_puresky.hdr'); w.node_tree.links.new(e.outputs[0],w.node_tree.nodes['Background'].inputs[0])
cam=bpy.data.objects.new('c',bpy.data.cameras.new('c')); sc.collection.objects.link(cam); sc.camera=cam
cam.data.type='ORTHO'; cam.data.ortho_scale=max(S.x,S.z*1.8)*1.02
sgn=float(a[2]) if len(a)>2 else -1
cam.location=C+mathutils.Vector((0,sgn*50,0)); cam.rotation_euler=(math.radians(90),0,0 if sgn<0 else math.pi)
sc.render.engine='CYCLES'; sc.cycles.samples=20; sc.cycles.use_denoising=True; sc.render.resolution_x=1600; sc.render.resolution_y=int(1600*min(1,max(.3,S.z/S.x*1.05))); sc.view_settings.view_transform='AgX'
sc.render.filepath=a[1]; sc.render.image_settings.file_format='JPEG'; bpy.ops.render.render(write_still=True)
