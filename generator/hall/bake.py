# light of the pit garage: everything but the direct sun (that one is live in the game) baked into maps (shell) and vertices (gear), plus the panorama the car mirrors
import bpy,math,os,json,sys,numpy as np,time
from mathutils import Vector as V
bpy.ops.wm.open_mainfile(filepath='/home/claude/hall/hall.blend'); C=bpy.context; D=bpy.data; S=C.scene; O='/home/claude/hall/bake/'; K=float(os.environ.get('Q','1')); T0=time.time()
def log(*a): print('##',int(time.time()-T0),*a,flush=True)
dg=C.evaluated_depsgraph_get()
def sel(o): bpy.ops.object.select_all(action='DESELECT'); o.select_set(True); C.view_layer.objects.active=o
arch,gear=D.objects['arch'],D.objects['gear']; P=[o for o in D.objects if o.name.startswith('ph_')]
for o in P:
    if o.data.uv_layers: o.data.uv_layers[0].name='UV0'; [o.data.uv_layers.remove(l) for l in list(o.data.uv_layers)[1:]]
    for m in list(o.modifiers): sel(o); bpy.ops.object.modifier_apply(modifier=m.name)
    for ca in list(o.data.color_attributes): o.data.color_attributes.remove(ca)
bpy.ops.object.select_all(action='DESELECT'); [o.select_set(True) for o in P]; C.view_layer.objects.active=P[0]; bpy.ops.object.make_single_user(object=True,obdata=True) if 0 else None; bpy.ops.object.join(); phx=C.view_layer.objects.active; phx.name='phx'; bpy.ops.object.transform_apply(location=True,rotation=True,scale=True)
# split the shell: floor / rest / glass
fi=arch.data.materials.find('floor'); gi=arch.data.materials.find('glass')
def split(o,mi,name):
    sel(o); bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.select_mode(type='FACE'); bpy.ops.mesh.select_all(action='DESELECT'); bpy.ops.object.mode_set(mode='OBJECT'); k=0
    for p in o.data.polygons: p.select=p.material_index==mi; k+=p.select
    print('split',name,mi,k); bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.separate(type='SELECTED'); bpy.ops.object.mode_set(mode='OBJECT'); n=[q for q in C.selected_objects if q!=o][0]; n.name=name; return n
floor=split(arch,fi,'floor'); glass=split(arch,gi,'glassw')

for o in(floor,arch): o.data.uv_layers.new(name='UV1')
u=floor.data.uv_layers['UV1'].data; me=floor.data; xs=[v.co.x for v in me.vertices]; ys=[v.co.y for v in me.vertices]; x0,x1,y0,y1=min(xs),max(xs),min(ys),max(ys)
for l in me.loops: c=me.vertices[l.vertex_index].co; u[l.index].uv=((c.x-x0)/(x1-x0),(c.y-y0)/(y1-y0))
sel(arch); arch.data.uv_layers.active=arch.data.uv_layers['UV1']; bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.select_all(action='SELECT'); bpy.ops.uv.smart_project(angle_limit=.6,island_margin=.0,scale_to_bounds=False); bpy.ops.uv.average_islands_scale(); bpy.ops.uv.pack_islands(margin=.0035,rotate=True); bpy.ops.object.mode_set(mode='OBJECT')
# portals guide the sky through the glazing
def portal(c,d,sx,sy): l=D.lights.new('portal','AREA'); l.shape='RECTANGLE'; l.size=sx; l.size_y=sy; l.cycles.is_portal=True; o=D.objects.new('portal',l); o.location=c; o.rotation_euler=V(d).to_track_quat('-Z','Y').to_euler(); C.collection.objects.link(o)
for k in range(4): a=-10.8+k*20.1/4; portal((a+20.1/8,-10.3,3.8),(0,1,0),20.1/4-.6,5.9)
for x in(-2.7,2.7): portal((x,.5,8.0),(0,0,-1),1.6,17)
for a,b in((-9.8,-5.11),(-4.49,.19),(.81,5.49),(6.11,10.8)): portal((-11.2,(a+b)/2,4.95),(1,0,0),b-a,3.5)
S.render.engine='CYCLES'; S.cycles.device='CPU'; S.cycles.max_bounces=10; S.cycles.diffuse_bounces=8; S.cycles.sample_clamp_indirect=8; S.cycles.use_adaptive_sampling=False; S.render.threads_mode='FIXED'; S.render.threads=2; S.render.bake.margin=6
sun=[o for o in D.objects if o.type=='LIGHT' and o.data.type=='SUN'][0]; spots=[o for o in D.objects if o.type=='LIGHT' and o.data.type=='SPOT']; bg=S.world.node_tree.nodes['Background']; sky=bg.inputs[1].default_value; port=[o for o in D.objects if o.name.startswith('portal')]
em=[(m,m.node_tree.nodes['Principled BSDF'].inputs['Emission Strength'].default_value) for m in D.materials if m.use_nodes and 'Principled BSDF' in m.node_tree.nodes]
def light(which):
    a=which=='sun'; sun.hide_render=not a; bg.inputs[1].default_value=0 if a else sky; [setattr(o,'hide_render',a) for o in spots+port]
    for m,e in em: m.node_tree.nodes['Principled BSDF'].inputs['Emission Strength'].default_value=0 if a else e
def target(o,im):
    for m in o.data.materials:
        if m and m.use_nodes:
            t=m.node_tree; n=t.nodes.get('BK') or t.nodes.new('ShaderNodeTexImage'); n.name='BK'; n.image=im; t.nodes.active=n
def bake(o,res,spp,name,which=('sun','rest')):
    tot=None
    for w in which:
        light(w); S.cycles.samples=max(4,int(spp*K)); sel(o); pf={'INDIRECT'} if w=='sun' else {'DIRECT','INDIRECT'}
        if res:
            im=D.images.new(name+w,res,res,float_buffer=True,alpha=False); im.colorspace_settings.name='Linear Rec.709'; target(o,im); bpy.ops.object.bake(type='DIFFUSE',pass_filter=pf,uv_layer='UV1',use_clear=True,margin=6); a=np.empty(res*res*4,np.float32); im.pixels.foreach_get(a); a=a.reshape(res,res,4)[...,:3]
        else:
            ca=o.data.color_attributes.get('L') or o.data.color_attributes.new('L','FLOAT_COLOR','CORNER'); o.data.color_attributes.active_color=ca; bpy.ops.object.bake(type='DIFFUSE',pass_filter=pf,target='VERTEX_COLORS'); ca=o.data.color_attributes['L']; a=np.empty(len(ca.data)*4,np.float32); ca.data.foreach_get('color',a); a=a.reshape(-1,4)[:,:3]
        log(name,w,'mean',a.mean(0),'max',a.max()); np.save(O+f'{name}_{w}.npy',a.astype(np.float32))
# geometry for the game: x, z, -y ; per corner
def geo(o,name,flat=False):
    me=o.data; me.calc_loop_triangles(); n=len(me.loops); vi=np.empty(n,np.int32); me.loops.foreach_get('vertex_index',vi); co=np.empty(len(me.vertices)*3,np.float32); me.vertices.foreach_get('co',co); co=co.reshape(-1,3)[vi]; nr=np.empty(n*3,np.float32); me.corner_normals.foreach_get('vector',nr); nr=nr.reshape(-1,3)
    r={'p':co[:,[0,2,1]]*[1,1,-1],'n':nr[:,[0,2,1]]*[1,1,-1]}
    for q in('UV0','UV1'):
        if q in me.uv_layers: a=np.empty(n*2,np.float32); me.uv_layers[q].data.foreach_get('uv',a); r[q]=a.reshape(-1,2)
    t=np.empty(len(me.loop_triangles)*3,np.int32); me.loop_triangles.foreach_get('loops',t); tm=np.empty(len(me.loop_triangles),np.int32); me.loop_triangles.foreach_get('material_index',tm); r['t']=t.reshape(-1,3); r['m']=tm
    np.savez(O+name+'_geo.npz',**r); json.dump([(m.name if m else '',list(m['c']) if m and 'c' in m else None,m['r'] if m and 'r' in m else None,m['m'] if m and 'm' in m else None) for m in me.materials],open(O+name+'_mats.json','w')); log(name,'corners',n,'tris',len(t)//3)
MI={}
for m in phx.data.materials:
    b=m.node_tree.nodes.get('Principled BSDF'); r={}
    def up(s):
        q=[s]; seen=set()
        while q:
            k=q.pop()
            for l in k.links:
                f=l.from_node
                if f.type=='TEX_IMAGE': return bpy.path.abspath(f.image.filepath)
                if f.name not in seen: seen.add(f.name); q+=[i for i in f.inputs]
        return None
    if b: r={'a':up(b.inputs['Base Color']),'r':up(b.inputs['Roughness']),'n':up(b.inputs['Normal']),'c':list(b.inputs['Base Color'].default_value)[:3],'t':b.inputs['Transmission Weight'].default_value,'al':b.inputs['Alpha'].default_value}
    MI[m.name]=r
json.dump(MI,open(O+'ph_tex.json','w'),indent=1)
W=os.environ.get('W','geo,floor,gear,ph,arch,pano').split(',')
if 'geo' in W:
    for o,n in((floor,'floor'),(arch,'arch'),(gear,'gear'),(phx,'ph'),(glass,'glassw')): geo(o,n)
if 'floor' in W: bake(floor,1024,256,'floor')
if 'floor2' in W: bake(floor,1024,200,'floor',('rest',))
if 'gear' in W: bake(gear,0,int(os.environ.get('VS','96')),'gear')
if 'ph' in W: bake(phx,0,int(os.environ.get('VS','96')),'ph')
if 'arch' in W: bake(arch,int(os.environ.get('AR','2048')),int(os.environ.get('AS','128')),'arch')
if 'pano' in W:
    light('rest'); sun.hide_render=False; c=D.cameras.new('c'); c.type='PANO'; c.panorama_type='EQUIRECTANGULAR'; o=D.objects.new('c',c); C.collection.objects.link(o); S.camera=o; o.location=(0,0,.85); o.rotation_euler=(math.pi/2,0,0); S.cycles.samples=int(os.environ.get('PS','192')); S.cycles.use_denoising=True; S.render.resolution_x,S.render.resolution_y=2048,1024; S.render.image_settings.file_format='OPEN_EXR'; S.render.image_settings.color_depth='32'; S.view_settings.view_transform='Raw'; S.render.filepath=O+'pano.exr'; bpy.ops.render.render(write_still=True); log('pano')
log('BAKED')
