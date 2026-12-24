import bpy,sys,json,os,glob
from mathutils import Vector
import numpy as np
jobs=[('/home/claude/build/hero/%s.glb'%os.path.basename(f)[:-5],'/home/claude/game/assets/cars/shadow/%s.png'%os.path.basename(f)[:-5],json.load(open(f)),True) for f in sorted(glob.glob('/home/claude/build/hero/*.json'))]
jobs+=[('/home/claude/build/traffic/%s.glb'%os.path.basename(f)[:-5],'/home/claude/game/assets/cars/shadow/t_%s.png'%os.path.basename(f)[:-5],json.load(open(f)),False) for f in sorted(glob.glob('/home/claude/build/traffic/*.json'))]
os.makedirs('/home/claude/game/assets/cars/shadow',exist_ok=True)
for glb,out,meta,hero in jobs:
    bpy.ops.wm.read_factory_settings(use_empty=True); sc=bpy.context.scene; bpy.ops.import_scene.gltf(filepath=glb)
    if hero:
        w=[o for o in sc.objects if o.name.startswith('wheel_')]; src={o.name:o for o in w}
        for k,p in meta['wheels'].items():
            m=src.get('wheel_f') if k[0]=='F' and 'wheel_f' in src else src['wheel_r']
            c=m.copy(); sc.collection.objects.link(c); c.parent=None; c.location=p
        for o in w: bpy.data.objects.remove(o)
        for o in list(sc.objects):
            if o.name.startswith(('cal','steer')): bpy.data.objects.remove(o)
        W,L=3.6,6.8
    else: W,L=meta['size'][0]+1.4,meta['size'][1]+1.6
    bpy.ops.mesh.primitive_plane_add(size=1,location=(0,0,0)); pl=bpy.context.object; pl.scale=(W,L,1)
    m=bpy.data.materials.new('p'); m.use_nodes=True; pl.data.materials.append(m); im=bpy.data.images.new('i',128,256); im.colorspace_settings.name='Non-Color'
    t=m.node_tree.nodes.new('ShaderNodeTexImage'); t.image=im; m.node_tree.nodes.active=t
    sc.render.engine='CYCLES'; sc.cycles.samples=128; sc.render.threads_mode='FIXED'; sc.render.threads=2
    sc.world=bpy.data.worlds.new('w'); sc.world.light_settings.distance=1.3
    for x in bpy.context.selected_objects: x.select_set(False)
    pl.select_set(True); bpy.context.view_layer.objects.active=pl; bpy.ops.object.bake(type='AO',margin=0)
    a=np.array(im.pixels[:]).reshape(256,128,4)[...,0]; occ=1-a
    yy,xx=np.mgrid[0:256,0:128]; ed=np.minimum(np.minimum(xx,127-xx)/14,np.minimum(yy,255-yy)/20).clip(0,1); occ=(occ-.02).clip(0,1)*ed
    im2=bpy.data.images.new('o',128,256,alpha=True); px=np.zeros((256,128,4),np.float32); px[...,:3]=1; px[...,3]=occ**.9; im2.pixels.foreach_set(px.ravel()); im2.filepath_raw=out; im2.file_format='PNG'; im2.save(); print('OK',out,occ.max())
