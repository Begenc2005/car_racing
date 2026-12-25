import bpy,sys,math,mathutils,os
args=sys.argv[sys.argv.index('--')+1:]; out=args[0]; files=args[1:]
os.makedirs(out,exist_ok=True)
for f in files:
    bpy.ops.wm.read_factory_settings(use_empty=True)
    sc=bpy.context.scene
    bpy.ops.import_scene.gltf(filepath=f)
    obs=[o for o in sc.objects if o.type=='MESH']
    DROP=os.environ.get('DROP','').split(',') if os.environ.get('DROP') else []
    for o in list(obs):
        if any(d and d in o.name for d in DROP): obs.remove(o); bpy.data.objects.remove(o)
    mn=[1e9]*3; mx=[-1e9]*3
    for o in obs:
        for c in o.bound_box:
            w=o.matrix_world@mathutils.Vector(c)
            for i in range(3): mn[i]=min(mn[i],w[i]); mx[i]=max(mx[i],w[i])
    C=[(a+b)/2 for a,b in zip(mn,mx)]; S=[b-a for a,b in zip(mn,mx)]; R=max(S)
    n=os.path.basename(f)[:-4]
    print('CAR',n,'size',[round(s,2) for s in S],'objs',len(obs),'mats',len(bpy.data.materials),'imgs',[(i.name[:20],i.size[0]) for i in bpy.data.images][:8])
    w=bpy.data.worlds.new('w'); sc.world=w; w.use_nodes=True
    e=w.node_tree.nodes.new('ShaderNodeTexEnvironment'); e.image=bpy.data.images.load('/home/claude/tools/hdri/studio_small_08.hdr'); w.node_tree.links.new(e.outputs[0],w.node_tree.nodes['Background'].inputs[0])
    bpy.ops.mesh.primitive_plane_add(size=R*8,location=(C[0],C[1],mn[2])); 
    m=bpy.data.materials.new('g'); m.use_nodes=True; m.node_tree.nodes['Principled BSDF'].inputs['Base Color'].default_value=(.12,.12,.13,1); m.node_tree.nodes['Principled BSDF'].inputs['Roughness'].default_value=.5; bpy.context.object.data.materials.append(m)
    cam=bpy.data.objects.new('c',bpy.data.cameras.new('c')); sc.collection.objects.link(cam); sc.camera=cam; cam.data.lens=50; cam.data.clip_end=R*40; cam.data.clip_start=R*0.002
    sc.render.engine='CYCLES'; sc.cycles.samples=24; sc.cycles.use_denoising=True; sc.cycles.max_bounces=5; sc.render.resolution_x=560; sc.render.resolution_y=320; sc.render.threads_mode='FIXED'; sc.render.threads=2; sc.view_settings.view_transform='AgX'
    lens_long_y=S[1]>=S[0]
    for k,(az,el,d) in enumerate([(35,12,1.75),(215,14,1.75)]):
        a=math.radians(az); el=math.radians(el); r=R*d
        base=mathutils.Vector((math.sin(a),-math.cos(a),0)) if lens_long_y else mathutils.Vector((math.cos(a),math.sin(a),0))
        p=mathutils.Vector(C)+base*r*math.cos(el)+mathutils.Vector((0,0,r*math.sin(el)))
        cam.location=p; cam.rotation_euler=(mathutils.Vector(C)-p).to_track_quat('-Z','Y').to_euler()
        sc.render.filepath=f'{out}/{n}_{k}.jpg'; sc.render.image_settings.file_format='JPEG'; bpy.ops.render.render(write_still=True)
