import bpy,sys,math,os
from mathutils import Vector
a=sys.argv[sys.argv.index('--')+1:]; O='/home/claude/build/decor/'; AZ=[float(x) for x in os.environ.get('AZ','40,220').split(',')]
for n in a:
    bpy.ops.wm.read_factory_settings(use_empty=True); sc=bpy.context.scene; bpy.ops.import_scene.gltf(filepath=O+n+'.glb'); o=[x for x in sc.objects if x.type=='MESH'][0]
    m=bpy.data.materials.new('x'); m.use_nodes=True; nt=m.node_tree; b=nt.nodes['Principled BSDF']
    def t(s,cs): q=nt.nodes.new('ShaderNodeTexImage'); q.image=bpy.data.images.load(O+n+'_'+s+'.png'); q.image.colorspace_settings.name=cs; return q.outputs[0]
    nt.links.new(t('base','sRGB'),b.inputs['Base Color']); nt.links.new(t('rough','Non-Color'),b.inputs['Roughness']); nt.links.new(t('metal','Non-Color'),b.inputs['Metallic']); nm=nt.nodes.new('ShaderNodeNormalMap'); nt.links.new(t('normal','Non-Color'),nm.inputs[1]); nt.links.new(nm.outputs[0],b.inputs['Normal'])
    o.data.materials.clear(); o.data.materials.append(m); q=[o.matrix_world@Vector(c) for c in o.bound_box]; mn=Vector([min(p[i] for p in q) for i in range(3)]); mx=Vector([max(p[i] for p in q) for i in range(3)]); C=(mn+mx)/2; R=(mx-mn).length
    w=bpy.data.worlds.new('w9'); sc.world=w; w.use_nodes=True; e=w.node_tree.nodes.new('ShaderNodeTexEnvironment'); e.image=bpy.data.images.load('/home/claude/tools/hdri/studio_small_08.hdr'); w.node_tree.links.new(e.outputs[0],w.node_tree.nodes['Background'].inputs[0]); w.node_tree.nodes['Background'].inputs[1].default_value=1.6
    bpy.ops.mesh.primitive_plane_add(size=R*12,location=(C[0],C[1],mn[2])); g=bpy.data.materials.new('g'); g.use_nodes=True; g.node_tree.nodes['Principled BSDF'].inputs['Base Color'].default_value=(.16,.16,.17,1); bpy.context.object.data.materials.append(g)
    cam=bpy.data.objects.new('c9',bpy.data.cameras.new('c9')); sc.collection.objects.link(cam); sc.camera=cam; cam.data.lens=60; cam.data.clip_end=R*40; cam.data.clip_start=R*.002
    sc.render.engine='CYCLES'; sc.cycles.samples=12; sc.cycles.use_denoising=True; sc.cycles.max_bounces=3; sc.render.resolution_x=360; sc.render.resolution_y=300; sc.render.threads_mode='FIXED'; sc.render.threads=2; sc.view_settings.view_transform='AgX'
    for k,az in enumerate(AZ):
        t_=math.radians(az); el=math.radians(12); r=R*1.65; p=C+Vector((math.sin(t_),-math.cos(t_),0))*r*math.cos(el)+Vector((0,0,r*math.sin(el))); cam.location=p; cam.rotation_euler=(C-p).to_track_quat('-Z','Y').to_euler(); sc.render.image_settings.file_format='JPEG'; sc.render.filepath=f'/tmp/dp/{n}_{k}.jpg'; bpy.ops.render.render(write_still=True)
