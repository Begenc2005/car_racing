import bpy,sys,math,mathutils,os
from mathutils import Vector
ids=sys.argv[sys.argv.index('--')+1:]; out=ids.pop(0)
bpy.ops.wm.read_factory_settings(use_empty=True); sc=bpy.context.scene
w=bpy.data.worlds.new('w'); sc.world=w; w.use_nodes=True; e=w.node_tree.nodes.new('ShaderNodeTexEnvironment'); e.image=bpy.data.images.load('/home/claude/tools/hdri/kloofendal_48d_partly_cloudy_puresky.hdr'); w.node_tree.links.new(e.outputs[0],w.node_tree.nodes['Background'].inputs[0])
bpy.ops.mesh.primitive_plane_add(size=200)
import random
cols=[(.5,.02,.02),(.03,.08,.25),(.6,.6,.62),(.02,.02,.02),(.25,.27,.28),(.05,.15,.08)]
for i,c in enumerate(ids):
    bpy.ops.import_scene.gltf(filepath=f'/home/claude/build/traffic/{c}.glb'); 
    o=[x for x in bpy.context.selected_objects if x.type=='MESH'][0]; o.parent=None; o.rotation_mode='XYZ'
    m=bpy.data.materials.new(c); m.use_nodes=True; m.use_backface_culling=True; nt=m.node_tree; b=nt.nodes['Principled BSDF']
    def T(k,cs):
        t=nt.nodes.new('ShaderNodeTexImage'); t.image=bpy.data.images.load(f'/home/claude/build/traffic/{c}_{k}.png'); t.image.colorspace_settings.name=cs; return t.outputs[0]
    mix=nt.nodes.new('ShaderNodeMixRGB'); nt.links.new(T('paint','Non-Color'),mix.inputs[0]); nt.links.new(T('base','sRGB'),mix.inputs[1]); mix.inputs[2].default_value=(*cols[i%6],1)
    mu=nt.nodes.new('ShaderNodeMixRGB'); mu.blend_type='MULTIPLY'; mu.inputs[0].default_value=1; nt.links.new(mix.outputs[0],mu.inputs[1]); nt.links.new(T('ao','Non-Color'),mu.inputs[2])
    nt.links.new(mu.outputs[0],b.inputs['Base Color']); nt.links.new(T('rough','Non-Color'),b.inputs['Roughness']); nt.links.new(T('metal','Non-Color'),b.inputs['Metallic'])
    em=nt.nodes.new('ShaderNodeMixRGB'); em.blend_type='MULTIPLY'; em.inputs[0].default_value=1; nt.links.new(T('light','Non-Color'),em.inputs[1]); nt.links.new(T('base','sRGB'),em.inputs[2]); nt.links.new(em.outputs[0],b.inputs['Emission Color']); b.inputs['Emission Strength'].default_value=.6
    o.data.materials.clear(); o.data.materials.append(m)
    r,cn=i//4,i%4; o.location=(cn*4.6,r*9.5,0); o.rotation_euler=(0,0,math.radians(0 if '_r' not in c else 180))
n=len(ids); cx=(min(n,4)-1)*2.3
for k,(sgn,h) in enumerate(((1,3.2),(-1,3.2))):
    cam=bpy.data.objects.new('c',bpy.data.cameras.new('c')); sc.collection.objects.link(cam); sc.camera=cam; cam.data.lens=32
    p=Vector((cx-7,((n-1)//4)*4.75+sgn*(15+((n-1)//4)*4),5.5)); t=Vector((cx,((n-1)//4)*4.75,.5)); cam.location=p; cam.rotation_euler=(t-p).to_track_quat('-Z','Y').to_euler()
    sc.render.engine='CYCLES'; sc.cycles.samples=16; sc.cycles.use_denoising=True; sc.render.resolution_x=1500; sc.render.resolution_y=640; sc.view_settings.view_transform='AgX'
    sc.render.filepath=f'{out}_{k}.jpg'; sc.render.image_settings.file_format='JPEG'; bpy.ops.render.render(write_still=True)
