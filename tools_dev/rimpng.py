# blender -b -P rimpng.py -- id... : picture of the outer side of the finished wheel for the spinning blur
import bpy,sys,math,re
for cid in sys.argv[sys.argv.index('--')+1:]:
    bpy.ops.wm.read_factory_settings(use_empty=True); sc=bpy.context.scene; bpy.ops.import_scene.gltf(filepath='/home/claude/game/assets/cars/hero/%s.glb'%cid); r=0
    for o in list(sc.objects):
        if o.type!='MESH' or not o.name.startswith('wheel_r'): bpy.data.objects.remove(o); continue
        r=max(max(v.co.y**2+v.co.z**2 for v in o.data.vertices)**.5,r); w=o
    import bmesh
    bm=bmesh.new(); bm.from_mesh(w.data); ti=[i for i,m in enumerate(w.data.materials) if m.name.startswith('tyre')]; bmesh.ops.delete(bm,geom=[f for f in bm.faces if f.material_index in ti],context='FACES'); bm.to_mesh(w.data); bm.free()
    sc.render.engine='CYCLES'; cam=bpy.data.objects.new('c',bpy.data.cameras.new('c')); sc.collection.objects.link(cam); sc.camera=cam; cam.data.type='ORTHO'; cam.data.ortho_scale=r*2; cam.location=(-3,0,0); cam.rotation_euler=(math.radians(90),0,math.radians(-90))
    sc.world=bpy.data.worlds.new('w'); sc.world.use_nodes=True; e=sc.world.node_tree.nodes.new('ShaderNodeTexEnvironment'); e.image=bpy.data.images.load('/home/claude/tools/hdri/studio_small_08.hdr'); sc.world.node_tree.links.new(e.outputs[0],sc.world.node_tree.nodes['Background'].inputs[0])
    C={'rim':((.35,.35,.36),1,.3),'rim_dark':((.06,.06,.06),1,.3),'chrome':((.6,.6,.6),1,.15),'disc':((.16,.16,.165),1,.4),'locknut':((.35,.02,.015),.8,.3),'accent':((.8,.3,.01),0,.4)}
    for m in w.data.materials:
        b=next((n for n in m.node_tree.nodes if n.type=='BSDF_PRINCIPLED'),None); c=C.get(re.sub(r'\.\d+$','',m.name),((.02,.02,.02),0,.5))
        if b:
            for k,v in(('Base Color',(*c[0],1)),('Metallic',c[1]),('Roughness',c[2])):
                for l in list(b.inputs[k].links): m.node_tree.links.remove(l)
                b.inputs[k].default_value=v
    sc.render.film_transparent=True; sc.cycles.samples=32; sc.cycles.use_denoising=True; sc.render.resolution_x=sc.render.resolution_y=512; sc.view_settings.view_transform='Standard'; sc.render.image_settings.file_format='PNG'; sc.render.image_settings.color_mode='RGBA'; sc.render.filepath='/home/claude/game/assets/cars/rims/%s_rim.png'%cid; bpy.ops.render.render(write_still=True); print('RIM',cid,r)
