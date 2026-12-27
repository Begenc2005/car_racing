import bpy,math,sys,os
from mathutils import Vector as V
bpy.ops.wm.open_mainfile(filepath='/home/claude/hall/hall.blend'); C=bpy.context; D=bpy.data; S=C.scene
car=os.environ.get('CAR','vulcan')
if car!='none':
    pre=set(D.objects); bpy.ops.import_scene.gltf(filepath=f'/home/claude/game/assets/cars/hero/{car}.glb')
    for m in D.materials:
        if m.users and m.use_nodes and 'Principled BSDF' in m.node_tree.nodes and any(m.name.lower().startswith(q) for q in('paint','body_paint')):
            b=m.node_tree.nodes['Principled BSDF']; b.inputs['Base Color'].default_value=(.10,.11,.125,1); b.inputs['Metallic'].default_value=.75; b.inputs['Roughness'].default_value=.34; b.inputs['Coat Weight'].default_value=1; b.inputs['Coat Roughness'].default_value=.03
    print([m.name for m in D.materials][:80])
cam=D.cameras.new('c'); o=D.objects.new('c',cam); C.collection.objects.link(o); S.camera=o
P=[float(x) for x in os.environ.get('CAM','-4.7,4.9,1.25,0.25,-0.3,0.95,44').split(',')]; o.location=P[:3]; o.rotation_euler=(V(P[3:6])-V(P[:3])).to_track_quat('-Z','Y').to_euler(); cam.sensor_fit='VERTICAL'; cam.angle=math.radians(P[6])
S.render.engine='CYCLES'; S.cycles.device='CPU'; S.cycles.samples=int(os.environ.get('SPP','48')); S.cycles.use_denoising=True; S.cycles.max_bounces=8; S.cycles.use_adaptive_sampling=True; S.cycles.adaptive_threshold=.03; S.render.threads_mode='FIXED'; S.render.threads=2
S.render.resolution_x,S.render.resolution_y=[int(x) for x in os.environ.get('RES','960x540').split('x')]; S.view_settings.view_transform='AgX'; S.view_settings.look='AgX - Medium High Contrast'; S.view_settings.exposure=float(os.environ.get('EXP','0'))
S.render.image_settings.file_format='JPEG'; S.render.image_settings.quality=92; S.render.filepath=os.environ.get('OUT','/tmp/h1.jpg'); bpy.ops.render.render(write_still=True)
