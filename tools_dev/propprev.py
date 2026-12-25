import bpy,sys,math,os
from mathutils import Vector
a=sys.argv[sys.argv.index('--')+1:]; out=a[0]; os.makedirs(out,exist_ok=True)
for f in a[1:]:
    n=os.path.basename(f)[:-4]; bpy.ops.wm.read_factory_settings(use_empty=True); sc=bpy.context.scene
    try: bpy.ops.import_scene.gltf(filepath=f)
    except Exception as e: print('ERR',n,e); continue
    obs=[o for o in sc.objects if o.type=='MESH']; mn=[1e9]*3; mx=[-1e9]*3
    for o in obs:
        for c in o.bound_box:
            w=o.matrix_world@Vector(c)
            for k in range(3): mn[k]=min(mn[k],w[k]); mx[k]=max(mx[k],w[k])
    S=[q-p for p,q in zip(mn,mx)]; C=Vector([(p+q)/2 for p,q in zip(mn,mx)]); R=(S[0]**2+S[1]**2+S[2]**2)**.5
    print('PP',n,'size',[round(x,2) for x in S],'objs',len(obs),'polys',sum(len(o.data.polygons) for o in obs),'mats',len({m.name for o in obs for m in o.data.materials if m}),'img',max([i.size[0] for i in bpy.data.images] or [0]),'anim',len(bpy.data.actions))
    w=bpy.data.worlds.new('w9'); sc.world=w; w.use_nodes=True; e=w.node_tree.nodes.new('ShaderNodeTexEnvironment'); e.image=bpy.data.images.load('/home/claude/tools/hdri/studio_small_08.hdr'); w.node_tree.links.new(e.outputs[0],w.node_tree.nodes['Background'].inputs[0]); w.node_tree.nodes['Background'].inputs[1].default_value=1.4
    bpy.ops.mesh.primitive_plane_add(size=R*12,location=(C[0],C[1],mn[2])); m=bpy.data.materials.new('g'); m.use_nodes=True; m.node_tree.nodes['Principled BSDF'].inputs['Base Color'].default_value=(.16,.16,.17,1); bpy.context.object.data.materials.append(m)
    cam=bpy.data.objects.new('c9',bpy.data.cameras.new('c9')); sc.collection.objects.link(cam); sc.camera=cam; cam.data.lens=60; cam.data.clip_end=R*40; cam.data.clip_start=R*.002
    sc.render.engine='CYCLES'; sc.cycles.samples=12; sc.cycles.use_denoising=True; sc.cycles.max_bounces=4; sc.render.resolution_x=380; sc.render.resolution_y=300; sc.render.threads_mode='FIXED'; sc.render.threads=2; sc.view_settings.view_transform='AgX'
    t=math.radians(40); el=math.radians(14); r=R*1.75; p=C+Vector((math.sin(t),-math.cos(t),0))*r*math.cos(el)+Vector((0,0,r*math.sin(el))); cam.location=p; cam.rotation_euler=(C-p).to_track_quat('-Z','Y').to_euler(); sc.render.image_settings.file_format='JPEG'; sc.render.filepath=f'{out}/{n}.jpg'; bpy.ops.render.render(write_still=True)
