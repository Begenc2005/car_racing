# meadow cards: scanned CC0 grasses scattered in a narrow strip and photographed from the side -> /home/claude/build/gcards
import bpy,random,math,mathutils,sys
M='/home/claude/assets/ph/models/'; OUT='/home/claude/build/gcards/'; W,H=.90,.45
bpy.ops.wm.read_factory_settings(use_empty=True); sc=bpy.context.scene; P={}
for n in ['grass_medium_01','grass_medium_02','grass_bermuda_01','nettle_plant','dandelion_01','flower_heliophila','flower_ursinia']:
    try: bpy.ops.import_scene.gltf(filepath=M+'%s/%s.gltf'%(n,n))
    except Exception as e: print('MISS',n); continue
    for o in list(bpy.context.selected_objects):
        if o.type!='MESH': continue
        me=o.data; me.transform(mathutils.Matrix.LocRotScale(None,o.rotation_euler.to_quaternion() if o.rotation_mode!='QUATERNION' else o.rotation_quaternion,o.scale)); q=[v.co for v in me.vertices]; c=mathutils.Vector((sum(v.x for v in q)/len(q),sum(v.y for v in q)/len(q),min(v.z for v in q))); me.transform(mathutils.Matrix.Translation(-c)); P[o.name]=me
    for o in list(sc.objects): bpy.data.objects.remove(o)
print('PARTS',len(P),sorted(P))
def pick(r): return [k for k in P if any(x in k for x in r)]
for m in bpy.data.materials:
    if not m.use_nodes: continue
    nt=m.node_tree; b=[x for x in nt.nodes if x.type=='BSDF_PRINCIPLED']
    if not b: continue
    b=b[0]; out=[x for x in nt.nodes if x.type=='OUTPUT_MATERIAL'][0]; em=nt.nodes.new('ShaderNodeEmission'); em.name='EM'; mixs=nt.nodes.new('ShaderNodeMixShader'); mixs.name='MX'; tr=nt.nodes.new('ShaderNodeBsdfTransparent')
    if b.inputs['Alpha'].is_linked and 'grass' not in m.name: nt.links.new(b.inputs['Alpha'].links[0].from_socket,mixs.inputs[0])
    elif b.inputs['Base Color'].is_linked and 'grass' in m.name:      # their pictures are black where nothing grows
        bw=nt.nodes.new('ShaderNodeRGBToBW'); mt=nt.nodes.new('ShaderNodeMath'); mt.operation='GREATER_THAN'; mt.inputs[1].default_value=.0075; nt.links.new(b.inputs['Base Color'].links[0].from_socket,bw.inputs[0]); nt.links.new(bw.outputs[0],mt.inputs[0]); nt.links.new(mt.outputs[0],mixs.inputs[0])
    else: mixs.inputs[0].default_value=1.
    nt.links.new(tr.outputs[0],mixs.inputs[1]); nt.links.new(em.outputs[0],mixs.inputs[2]); nt.links.new(mixs.outputs[0],out.inputs[0]); m['src']=b.inputs['Base Color'].links[0].from_socket.path_from_id() if b.inputs['Base Color'].is_linked else ''
    ge=nt.nodes.new('ShaderNodeNewGeometry'); ge.name='GE'; vm=nt.nodes.new('ShaderNodeVectorMath'); vm.name='VM'; vm.operation='MULTIPLY_ADD'; vm.inputs[1].default_value=(.5,.5,.5); vm.inputs[2].default_value=(.5,.5,.5); nt.links.new(ge.outputs['Normal'],vm.inputs[0]); ao=nt.nodes.new('ShaderNodeAmbientOcclusion'); ao.name='AO'; ao.inputs['Distance'].default_value=.12; ao.samples=6
def mode(k):
    for m in bpy.data.materials:
        if not m.use_nodes or 'EM' not in m.node_tree.nodes: continue
        nt=m.node_tree; em=nt.nodes['EM']
        for l in list(em.inputs[0].links): nt.links.remove(l)
        if k==0:
            if m['src']: nt.links.new(m.path_resolve(m['src']) if False else [x for x in nt.nodes if x.type=='BSDF_PRINCIPLED'][0].inputs['Base Color'].links[0].from_socket,em.inputs[0])
        elif k==1: nt.links.new(nt.nodes['VM'].outputs[0],em.inputs[0])
        else: nt.links.new(nt.nodes['AO'].outputs['Color'],em.inputs[0])
cam=bpy.data.objects.new('c',bpy.data.cameras.new('c')); sc.collection.objects.link(cam); sc.camera=cam; cam.data.type='ORTHO'; cam.data.ortho_scale=W; cam.location=(0,-3,H/2); cam.rotation_euler=(math.pi/2,0,0)
sc.render.engine='CYCLES'; sc.cycles.samples=48; sc.cycles.use_denoising=False; sc.cycles.max_bounces=2; sc.cycles.transparent_max_bounces=24; sc.render.film_transparent=True; sc.render.resolution_x=1024; sc.render.resolution_y=512; sc.view_settings.view_transform='Raw'; sc.render.image_settings.file_format='PNG'; sc.render.image_settings.color_mode='RGBA'; sc.render.image_settings.color_depth='8'; sc.render.threads_mode='FIXED'; sc.render.threads=2
R=random.Random(11)
SETS=[ # name list, count, scale, height limit
 [(['medium_01_large','medium_01_mid'],34,(.9,1.5)),(['medium_01_small'],40,(1.1,1.8)),(['tiny'],60,(1.1,2.2))],
 [(['medium_01_mid','medium_02_b','medium_02_c'],26,(1.0,1.6)),(['medium_01_tall','medium_02_d'],16,(.8,1.15)),(['medium_01_small'],36,(1.1,1.9))],
 [(['medium_02_e','medium_02_d'],10,(.85,1.05)),(['medium_01_tall'],26,(.95,1.3)),(['medium_01_mid'],30,(1.1,1.9))],
 [(['medium_01_mid','medium_02_c'],22,(1.0,1.5)),(['nettle'],5,(1.,1.6)),(['ursinia'],3,(.9,1.3)),(['dandelion'],4,(.8,1.1)),(['heliophila'],3,(.75,1.1)),(['medium_01_small'],40,(1.1,1.8))]]
only=sys.argv[sys.argv.index('--')+1:] if '--' in sys.argv else []
for row,S in enumerate(SETS):
    for col in range(4):
        if only and str(row*4+col) not in only: continue
        obs=[]
        for names,cnt,(a,b) in S:
            L=pick(names)
            if not L: continue
            for i in range(cnt):
                me=P[R.choice(L)]; o=bpy.data.objects.new('g',me); s=R.uniform(a,b); x=(R.betavariate(1.25,1.25)-.5)*(W-.16); o.location=(x,R.uniform(-.10,.10),-.012); k=1-.45*(abs(x)/(W/2))**3; o.scale=(s*k,)*3; o.rotation_euler=(R.uniform(-.12,.12),R.uniform(-.12,.12)+x*.25,R.uniform(0,6.283)); sc.collection.objects.link(o); obs.append(o)
        for k in range(3): mode(k); sc.view_settings.view_transform='Standard' if k==0 else 'Raw'; sc.cycles.samples=[40,40,10][k]; sc.render.filepath=OUT+'c%d_%d_%d.png'%(row,col,k); bpy.ops.render.render(write_still=True)
        for o in obs: bpy.data.objects.remove(o)
        print('CARD',row,col)
