# closeup.py -- file out W H  az,el,dist,tx,ty,tz,lens ...   (target in fractions of the box, -1..1)
import bpy,sys,math,os
from mathutils import Vector
a=sys.argv[sys.argv.index('--')+1:]; f,out,W,H=a[0],a[1],int(a[2]),int(a[3])
if f.endswith('.blend'): bpy.ops.wm.open_mainfile(filepath=f,use_scripts=False,load_ui=False)
else: bpy.ops.wm.read_factory_settings(use_empty=True); bpy.ops.import_scene.gltf(filepath=f)
sc=bpy.context.scene; import re
D=os.environ.get('DROP')
obs=[o for o in sc.objects if o.type=='MESH']
if D:
    for o in list(obs):
        if re.search(D,o.name+'|'+(o.data.materials[0].name if o.data.materials and o.data.materials[0] else '')): obs.remove(o); bpy.data.objects.remove(o)
mn=[1e9]*3; mx=[-1e9]*3
for o in obs:
    for c in o.bound_box:
        w=o.matrix_world@Vector(c)
        for k in range(3): mn[k]=min(mn[k],w[k]); mx[k]=max(mx[k],w[k])
S=Vector([q-p for p,q in zip(mn,mx)]); C=Vector([(p+q)/2 for p,q in zip(mn,mx)]); R=max(S)
w=bpy.data.worlds.new('w9'); sc.world=w; w.use_nodes=True; e=w.node_tree.nodes.new('ShaderNodeTexEnvironment'); e.image=bpy.data.images.load('/home/claude/tools/hdri/studio_small_08.hdr'); w.node_tree.links.new(e.outputs[0],w.node_tree.nodes['Background'].inputs[0]); w.node_tree.nodes['Background'].inputs[1].default_value=1.6
bpy.ops.mesh.primitive_plane_add(size=R*8,location=(C[0],C[1],mn[2])); m=bpy.data.materials.new('g'); m.use_nodes=True; m.node_tree.nodes['Principled BSDF'].inputs['Base Color'].default_value=(.12,.12,.13,1); bpy.context.object.data.materials.append(m)
cam=bpy.data.objects.new('c9',bpy.data.cameras.new('c9')); sc.collection.objects.link(cam); sc.camera=cam; cam.data.clip_end=R*40; cam.data.clip_start=R*.002
sc.render.engine='CYCLES'; sc.cycles.samples=int(os.environ.get('SPP','20')); sc.cycles.use_denoising=True; sc.cycles.max_bounces=6; sc.cycles.transparent_max_bounces=16; sc.render.resolution_x=W; sc.render.resolution_y=H; sc.render.resolution_percentage=100; sc.render.threads_mode='FIXED'; sc.render.threads=2; sc.view_settings.view_transform='AgX'; sc.render.use_compositing=False
ly=S[1]>=S[0]
for k,s in enumerate(a[4:]):
    az,el,d,tx,ty,tz,l=map(float,s.split(',')); t=math.radians(az); el=math.radians(el); r=R*d; bs=Vector((math.sin(t),-math.cos(t),0)) if ly else Vector((math.cos(t),math.sin(t),0)); T=C+Vector((S[0]/2*tx,S[1]/2*ty,S[2]/2*tz)); p=T+bs*r*math.cos(el)+Vector((0,0,r*math.sin(el))); cam.data.lens=l; cam.location=p; cam.rotation_euler=(T-p).to_track_quat('-Z','Y').to_euler(); sc.render.image_settings.file_format='JPEG'; sc.render.filepath=f'{out}_{k}.jpg'; bpy.ops.render.render(write_still=True)
