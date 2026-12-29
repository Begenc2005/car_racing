# blender -b --factory-startup -P blendprev.py -- OUT file.blend...   (scripts inside the file stay disabled)
import bpy,sys,os,math,mathutils,re
from mathutils import Vector
a=sys.argv[sys.argv.index('--')+1:]; out=a[0]; os.makedirs(out,exist_ok=True)
for f in a[1:]:
    bpy.ops.wm.open_mainfile(filepath=f,use_scripts=False,load_ui=False); sc=bpy.context.scene; n=os.path.basename(f)[:-6]
    vl=bpy.context.view_layer; dg=bpy.context.evaluated_depsgraph_get()
    vis=[o for o in vl.objects if o.type=='MESH' and o.visible_get() and not o.hide_render]; hid=[o.name for o in bpy.data.objects if o.type=='MESH' and o not in vis]
    print('BLEND',n,'visible',len(vis),'hidden',len(hid),'other',{o.type for o in bpy.data.objects},'colls',[c.name for c in bpy.data.collections][:14])
    print('  mods',{m.type for o in vis for m in o.modifiers},'imgs',[(i.name[:24],i.size[0]) for i in bpy.data.images][:8])
    tot=0; mn=[1e9]*3; mx=[-1e9]*3; L=[]
    for o in vis:
        e=o.evaluated_get(dg); me=e.to_mesh(); t=len(me.loop_triangles) or sum(len(p.vertices)-2 for p in me.polygons); tot+=t; L.append((t,o.name)); e.to_mesh_clear()
        for c in o.bound_box:
            w=o.matrix_world@Vector(c)
            for k in range(3): mn[k]=min(mn[k],w[k]); mx[k]=max(mx[k],w[k])
    S=[q-p for p,q in zip(mn,mx)]; C=Vector([(p+q)/2 for p,q in zip(mn,mx)]); R=max(S); print('  size',[round(x,2) for x in S],'tris',tot,'top',sorted(L,reverse=True)[:8]); print('  HID',hid[:24])
    for o in list(sc.objects):
        if o.type in('LIGHT','CAMERA'): o.hide_render=True
    w=bpy.data.worlds.new('w9'); sc.world=w; w.use_nodes=True; e=w.node_tree.nodes.new('ShaderNodeTexSky'); e.sky_type='HOSEK_WILKIE'; e.sun_direction=(0.5,-0.6,0.62); w.node_tree.nodes['Background'].inputs[1].default_value=0.55; sl=bpy.data.lights.new('s9','SUN'); sl.energy=4.0; sl.color=(1,.95,.88); so=bpy.data.objects.new('s9',sl); so.rotation_euler=Vector((0.5,-0.6,0.62)).to_track_quat('Z','Y').to_euler(); sc.collection.objects.link(so); w.node_tree.links.new(e.outputs[0],w.node_tree.nodes['Background'].inputs[0])
    bpy.ops.mesh.primitive_plane_add(size=R*8,location=(C[0],C[1],mn[2])); m=bpy.data.materials.new('g'); m.use_nodes=True; b=m.node_tree.nodes['Principled BSDF']; b.inputs['Base Color'].default_value=(.12,.12,.13,1); bpy.context.object.data.materials.append(m)
    cam=bpy.data.objects.new('c9',bpy.data.cameras.new('c9')); sc.collection.objects.link(cam); sc.camera=cam; cam.data.lens=50; cam.data.clip_end=R*40; cam.data.clip_start=R*.002
    sc.render.engine='CYCLES'; sc.cycles.device='CPU'; sc.cycles.samples=20; sc.cycles.use_denoising=True; sc.cycles.max_bounces=6; sc.render.resolution_x=560; sc.render.resolution_y=420; sc.render.resolution_percentage=100; sc.render.threads_mode='FIXED'; sc.render.threads=2; sc.view_settings.view_transform='AgX'; sc.view_settings.look='None'; sc.view_settings.exposure=0; sc.render.use_compositing=False; sc.render.use_sequencer=False; sc.render.use_border=False; sc.render.film_transparent=False; sc.cycles.texture_limit_render='1024'; sc.render.use_simplify=True
    ly=S[1]>=S[0]
    for k,(az,el,d) in enumerate([(35,10,1.5)]):
        t=math.radians(az); el=math.radians(el); r=R*d; bs=Vector((math.sin(t),-math.cos(t),0)) if ly else Vector((math.cos(t),math.sin(t),0)); p=C+bs*r*math.cos(el)+Vector((0,0,r*math.sin(el))); cam.location=p; cam.rotation_euler=(C-p).to_track_quat('-Z','Y').to_euler()
        sc.render.image_settings.file_format='JPEG'; sc.render.filepath=f'{out}/{n}_{k}.jpg'; bpy.ops.render.render(write_still=True)
