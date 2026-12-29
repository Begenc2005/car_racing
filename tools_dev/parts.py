# parts.py out.png file matregex "az,el,dist" : split a material's meshes into loose parts, colour them, list them
import bpy,sys,math,mathutils,random,re
a=sys.argv[sys.argv.index('--')+1:]; out,f,rx=a[:3]; views=a[3].split(';'); lim=int(a[4]) if len(a)>4 else 150
if f.endswith('.blend'): bpy.ops.wm.open_mainfile(filepath=f,use_scripts=False,load_ui=False)
else: bpy.ops.wm.read_factory_settings(use_empty=True); bpy.ops.import_scene.gltf(filepath=f)
sc=bpy.context.scene; obs=[o for o in sc.objects if o.type=='MESH']; S=[]
for x in bpy.context.selected_objects: x.select_set(False)
for o in list(obs):
    if re.search(rx,o.name+'|'+(o.data.materials[0].name if o.data.materials else '')):
        o.select_set(True); bpy.context.view_layer.objects.active=o; bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.select_all(action='SELECT'); bpy.ops.mesh.remove_doubles(threshold=1e-5 if o.dimensions.length*o.matrix_world.to_scale()[0]<50 else 1e-3); bpy.ops.mesh.separate(type='LOOSE'); bpy.ops.object.mode_set(mode='OBJECT'); S+=[q for q in bpy.context.selected_objects]
        for q in bpy.context.selected_objects: q.select_set(False)
random.seed(4); S=list(dict.fromkeys(S)); S.sort(key=lambda o:-len(o.data.polygons)); lo=[1e9]*3;hi=[-1e9]*3
def bb(o): P=[o.matrix_world@mathutils.Vector(c) for c in o.bound_box]; return [min(p[i] for p in P) for i in range(3)],[max(p[i] for p in P) for i in range(3)]
for o in sc.objects:
    if o.type=='MESH' and max(bb(o)[1][i]-bb(o)[0][i] for i in range(3))<60:
        l,h=bb(o); lo=[min(x,y) for x,y in zip(lo,l)]; hi=[max(x,y) for x,y in zip(hi,h)]
grey=bpy.data.materials.new('gg'); grey.diffuse_color=(.25,.25,.25,1)
for o in sc.objects:
    if o.type=='MESH' and o not in S: o.data.materials.clear(); o.data.materials.append(grey)
for i,o in enumerate(S):
    m=bpy.data.materials.new('p%d'%i); c=mathutils.Color(); c.hsv=((i*.381966)%1,.75 if i%2 else .95,.95 if i%3 else .6); m.diffuse_color=(*c,1); o.data.materials.clear(); o.data.materials.append(m)
    if len(o.data.polygons)>=lim or i<8: l,h=bb(o); print('PART',i,o.name,len(o.data.polygons),[round(x,3) for x in l],[round(x,3) for x in h],'rgb',[int(v*255) for v in c])
C=mathutils.Vector([(x+y)/2 for x,y in zip(lo,hi)]); R=max(y-x for x,y in zip(lo,hi)); cam=bpy.data.objects.new('c',bpy.data.cameras.new('c')); sc.collection.objects.link(cam); sc.camera=cam; cam.data.lens=60; cam.data.clip_end=R*50; cam.data.clip_start=R*.01
sc.render.engine='BLENDER_WORKBENCH'; sc.display.shading.light='STUDIO'; sc.display.shading.color_type='MATERIAL'; sc.display.shading.show_cavity=True; sc.render.resolution_x=1000; sc.render.resolution_y=560; sc.render.image_settings.file_format='JPEG'
for k,v in enumerate(views): az,el,d=[float(x) for x in v.split(',')]; t=math.radians(az); e=math.radians(el); p=C+mathutils.Vector((math.sin(t)*math.cos(e),-math.cos(t)*math.cos(e),math.sin(e)))*R*d; cam.location=p; cam.rotation_euler=(C-p).to_track_quat('-Z','Y').to_euler(); sc.render.filepath='%s_%d.jpg'%(out,k); bpy.ops.render.render(write_still=True)
