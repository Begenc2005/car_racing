# prev2.py out.jpg file "drop,names" "az,el,dist,tx,ty,tz;..."   (relative to bbox size)
import bpy,sys,math,mathutils
a=sys.argv[sys.argv.index('--')+1:]; out,f,drop,views=a[:4]; W,H=(int(x) for x in (a[4] if len(a)>4 else '900x500').split('x'))
bpy.ops.wm.read_factory_settings(use_empty=True); sc=bpy.context.scene; bpy.ops.import_scene.gltf(filepath=f)
obs=[o for o in sc.objects if o.type=='MESH']; D=[d for d in drop.split(',') if d]
mn=[1e9]*3; mx=[-1e9]*3
for o in obs:
    for c in o.bound_box:
        w=o.matrix_world@mathutils.Vector(c)
        for i in range(3): mn[i]=min(mn[i],w[i]); mx[i]=max(mx[i],w[i])
for o in list(obs):
    if o.name in D: bpy.data.objects.remove(o)
C=[(x+y)/2 for x,y in zip(mn,mx)]; R=mx[1]-mn[1]
w=bpy.data.worlds.new('w'); sc.world=w; w.use_nodes=True; e=w.node_tree.nodes.new('ShaderNodeTexEnvironment'); e.image=bpy.data.images.load('/home/claude/tools/hdri/studio_small_08.hdr'); w.node_tree.links.new(e.outputs[0],w.node_tree.nodes['Background'].inputs[0])
cam=bpy.data.objects.new('c',bpy.data.cameras.new('c')); sc.collection.objects.link(cam); sc.camera=cam; cam.data.lens=45; cam.data.clip_end=R*40; cam.data.clip_start=R*.0005
sc.render.engine='CYCLES'; sc.cycles.samples=20; sc.cycles.use_denoising=True; sc.cycles.max_bounces=5; sc.render.resolution_x=W; sc.render.resolution_y=H; sc.render.threads_mode='FIXED'; sc.render.threads=2; sc.view_settings.view_transform='AgX'
for k,v in enumerate(views.split(';')):
    az,el,d,tx,ty,tz=(float(x) for x in v.split(',')); az=math.radians(az); el=math.radians(el); T=mathutils.Vector((C[0]+tx*R,C[1]+ty*R,C[2]+tz*R))
    p=T+mathutils.Vector((math.sin(az)*math.cos(el),-math.cos(az)*math.cos(el),math.sin(el)))*R*d; cam.location=p; cam.rotation_euler=(T-p).to_track_quat('-Z','Y').to_euler()
    sc.render.filepath=f'{out}_{k}.jpg'; sc.render.image_settings.file_format='JPEG'; bpy.ops.render.render(write_still=True)
