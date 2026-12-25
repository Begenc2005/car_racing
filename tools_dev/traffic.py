import bpy,sys,math,mathutils,re,os,json,random
from mathutils import Vector,Matrix
from mathutils.bvhtree import BVHTree
import numpy as np
# id, file, length(m), front axis, name
CFG={
 'sedan10':('7fd6e157',4.45,'-X'),'hatch':('055ff8a2',4.04,'-X'),'suv':('2866efdf',4.35,'-X'),
 'compact95':('122a22d2',3.80,'-X'),'sedan80':('e2678da9',4.95,'-X'),'taxi':('9e8f92a2',5.0,'-X'),
 'police':('61766c1e',5.05,'-X'),'boxtruck':('3be03b6a',6.6,'-X'),'boxpickup':('cbc508a5',6.3,'+X'),
 'pickup':('6c48c94b',5.05,'-X'),'sedan83':('eea27638',4.4,'-X'),'bus':('14fe03d7',11.8,'+X'),
 'suvhd':('suvhd',4.62,'-X'),'van':('09d718',5.35,'-X'),'wagon':('aa0bec',4.98,'-X'),'sedan86':('5c17c5',4.42,'-X'),'ambulance':('2856dd',5.6,'-X'),'pickup2':('ca1962',5.1,'-X'),
}
DEC={'suvhd':34000}
FIXED={'taxi','police','bus','ambulance'} # textured livery: no tint
RES=2048
which=sys.argv[sys.argv.index('--')+1:] or list(CFG)
def sock_img(m,name):
    return None
def emit_setup(m,mode,kind):
    """rewire material so that surface = emission(value)"""
    nt=m.node_tree; b=next((n for n in nt.nodes if n.type=='BSDF_PRINCIPLED'),None)
    out=next(n for n in nt.nodes if n.type=='OUTPUT_MATERIAL' and n.is_active_output)
    e=nt.nodes.get('BAKE_E') or nt.nodes.new('ShaderNodeEmission'); e.name='BAKE_E'
    for l in list(e.inputs['Color'].links): nt.links.remove(l)
    def const(v): e.inputs['Color'].default_value=(v[0],v[1],v[2],1)
    def link(s):
        if s.is_linked: nt.links.new(s.links[0].from_socket,e.inputs['Color'])
        else:
            v=s.default_value; const([v]*3 if isinstance(v,float) else list(v)[:3])
    if mode=='base':
        if kind=='glass': const((.012,.014,.016))
        elif kind=='paint': const((.8,.8,.8))
        elif b: link(b.inputs['Base Color'])
    elif mode=='rough':
        if kind=='glass': const([.06]*3)
        elif kind=='paint': const([.22]*3)
        elif b: link(b.inputs['Roughness'])
    elif mode=='metal':
        if kind in('glass','paint'): const([0]*3)
        elif b: link(b.inputs['Metallic'])
    elif mode=='paint': const([1.]*3 if kind=='paint' else [0.]*3)
    elif mode=='light': const([1.]*3 if kind=='light' else [0.]*3)
    e.inputs['Strength'].default_value=1
    nt.links.new(e.outputs[0],out.inputs['Surface'])
for cid in which:
    f,L,ax=CFG[cid]; random.seed(cid)
    bpy.ops.wm.read_factory_settings(use_empty=True); sc=bpy.context.scene
    bpy.ops.import_scene.gltf(filepath=f'/home/claude/assets/raw/cars/{f}.glb')
    obs=[o for o in sc.objects if o.type=='MESH']
    # world transform baked in
    rot={'-X':-90,'+X':90}[ax]
    R=Matrix.Rotation(math.radians(rot),4,'Z')
    allp=[]
    MW={o.name:o.matrix_world.copy() for o in obs}
    for o in obs:
        if o.data.users>1: o.data=o.data.copy()
        o.parent=None; o.data.transform(R@MW[o.name]); neg=MW[o.name].determinant()<0; (print('NEG',o.name),o.data.flip_normals()) if neg else None; o.matrix_basis=Matrix.Identity(4); o.matrix_parent_inverse=Matrix.Identity(4)
    for o in list(sc.objects):
        if o.type!='MESH': bpy.data.objects.remove(o)
    P=np.concatenate([np.array([v.co[:] for v in o.data.vertices]) for o in obs])
    mn,mx=P.min(0),P.max(0); s=L/(mx[1]-mn[1])
    # wheels bottom may protrude -> z0 = wheels min
    T=Matrix.Scale(s,4)@Matrix.Translation(Vector((-(mn[0]+mx[0])/2,-(mn[1]+mx[1])/2,-mn[2])))
    wheelrx=re.compile(r'wheel|tire|tier|\brim|rimstock',re.I)
    wheels=[];body=[]
    for o in obs:
        o.data.transform(T)
        n=o.name+' '+' '.join(m.name for m in o.data.materials if m)
        if re.search(r'steering',o.name,re.I): bpy.data.objects.remove(o); continue
        isw=wheelrx.search(n) and not re.search(r'fender|arch',n,re.I)
        if cid=='bus': isw=o.data.materials[0].name in('material','material_4')
        (wheels if isw else body).append(o)
    # material kinds
    lightrx=re.compile(r'light|lamp|krmlgtbdy|signal|LIGHT',re.I)
    kinds={}
    for m in bpy.data.materials:
        if not m.use_nodes: continue
        n=m.name.lower()
        if re.search(r'light|riverside88|krmlgtbdy',n): k='light'
        elif 'glass' in n and 'rim' not in n: k='glass'
        elif n=='body_secondary' or n=='body_secondary_0': k='tex'
        elif re.search(r'^(body|bodycolor|solar_body|dust_body|bodycolour)',n) or n in('body',): k='paint'
        else: k='tex'
        if cid in FIXED and k=='paint': k='tex'
        if cid=='bus': k={'glass':'glass','standard1111':'light','standard111':'light'}.get(m.name,'tex')
        kinds[m.name]=k
    # light glass that uses plain "glass" material on lamp objects
    def join(objs,name):
        bpy.ops.object.select_all(action='DESELECT')
        for o in objs: o.select_set(True)
        bpy.context.view_layer.objects.active=objs[0]; bpy.ops.object.join(); o=bpy.context.object; o.name=name; return o
    for o in body:
        if re.search(r'light',o.name,re.I) and not re.search(r'taxi_rooflight',o.name,re.I):
            for i,m in enumerate(o.data.materials):
                if m and kinds.get(m.name)=='glass':
                    c=bpy.data.materials.get(m.name+'_L') 
                    if not c:
                        c=m.copy(); c.name=m.name+'_L'; kinds[c.name]='light'
                        bb=c.node_tree.nodes.get('Principled BSDF') or next(n for n in c.node_tree.nodes if n.type=='BSDF_PRINCIPLED')
                        for l in list(bb.inputs['Base Color'].links): c.node_tree.links.remove(l)
                        bb.inputs['Base Color'].default_value=(.55,.55,.58,1); bb.inputs['Roughness'].default_value=.12
                    o.data.materials[i]=c
    bo=join(body,'body')
    # hidden face removal
    me=bo.data; me.calc_loop_triangles()
    bvh=BVHTree.FromPolygons([v.co for v in me.vertices],[p.vertices for p in me.polygons])
    dirs=[]
    for i in range(72):
        z=1-2*(i+.5)/72*0.92; r=math.sqrt(max(0,1-z*z)); a=i*2.399963; dirs.append(Vector((r*math.cos(a),r*math.sin(a),z)))
    kill=[]
    for p in me.polygons:
        c=p.center; n=p.normal; vis=False
        pts=[c]+[c.lerp(me.vertices[v].co,.7) for v in p.vertices[:3]]
        for q in pts:
            for d in dirs:
                sd=d.dot(n)
                if abs(sd)<.05 or (cid=='bus' and sd<0): continue
                o0=q+(n if sd>0 else -n)*0.002
                if bvh.ray_cast(o0+d*0.0005,d,30)[0] is None: vis=True;break
            if vis: break
        if not vis: kill.append(p.index)
    import bmesh
    bm=bmesh.new(); bm.from_mesh(me); bm.faces.ensure_lookup_table(); bmesh.ops.delete(bm,geom=[bm.faces[i] for i in kill],context='FACES'); bm.to_mesh(me); bm.free()
    if cid in DEC:
        n_=sum(len(p.vertices)-2 for p in me.polygons); so_=bpy.data.objects.new('s_',me.copy()); sc.collection.objects.link(so_); bpy.context.view_layer.objects.active=bo; bm=bmesh.new(); bm.from_mesh(me); bmesh.ops.remove_doubles(bm,verts=bm.verts,dist=.0003); bm.to_mesh(me); bm.free()
        md=bo.modifiers.new('d','DECIMATE'); md.ratio=DEC[cid]/n_; bpy.ops.object.modifier_apply(modifier='d'); md=bo.modifiers.new('t','DATA_TRANSFER'); md.object=so_; md.use_loop_data=True; md.data_types_loops={'CUSTOM_NORMAL'}; md.loop_mapping='POLYINTERP_NEAREST'; bpy.ops.object.modifier_apply(modifier='t'); bpy.data.objects.remove(so_); me=bo.data; print('DECIM',n_,len(me.polygons))
    nb=len(me.polygons)
    wo=join(wheels,'wheels'); wm=wo.data
    # split wheels per quadrant
    W=np.array([v.co[:] for v in wm.vertices]); 
    ymid=0.0
    quad={}
    for key,(sx,sy) in {'FL':(-1,1),'FR':(1,1),'RL':(-1,-1),'RR':(1,-1)}.items():
        idx=(np.sign(W[:,0])==sx)&(np.sign(W[:,1]-ymid)==sy); q=W[idx]; quad[key]=(q.min(0),q.max(0))
    info={}
    for k,(a,b) in quad.items(): info[k]=[(a+b)/2,b-a]
    rad=float(info['RL'][1][2]/2)
    # keep RL wheel only (never steered)
    bm=bmesh.new(); bm.from_mesh(wm); bmesh.ops.delete(bm,geom=[v for v in bm.verts if not(v.co.x<0 and v.co.y<ymid)],context='VERTS'); bm.to_mesh(wm); bm.free()
    c=info['RL'][0]; wm.transform(Matrix.Translation(Vector((-c[0],-c[1],-c[2]))))
    nt_=sum(len(p.vertices)-2 for p in wm.polygons)
    if nt_>2200:
        if cid in DEC: bm=bmesh.new(); bm.from_mesh(wm); bmesh.ops.remove_doubles(bm,verts=bm.verts,dist=.0004); bm.to_mesh(wm); bm.free(); nt_*=.55
        md=wo.modifiers.new('d','DECIMATE'); md.ratio=1800/nt_; bpy.context.view_layer.objects.active=wo; bpy.ops.object.modifier_apply(modifier='d'); wm=wo.data
    # unwrap both together
    objs=[bo,wo]
    for o in objs:
        me=o.data
        uv=me.uv_layers.new(name='atlas'); 
    wo.scale=(1.0,)*3
    bpy.ops.object.select_all(action='DESELECT')
    for o in objs: o.select_set(True); o.data.uv_layers['atlas'].active=True
    bpy.context.view_layer.objects.active=bo
    bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.select_all(action='SELECT'); bpy.ops.mesh.dissolve_degenerate(threshold=0.0005) if cid=='bus' else None; bpy.ops.mesh.select_all(action='SELECT'); bpy.ops.uv.smart_project(angle_limit=math.radians(60),island_margin=0.0015,area_weight=0.6,correct_aspect=False,scale_to_bounds=False); print('UVok') if cid!='bus' else (bpy.ops.uv.select_all(action='SELECT'),bpy.ops.uv.average_islands_scale(),bpy.ops.uv.pack_islands(rotate=True,margin=0.002))
    bpy.ops.object.mode_set(mode='OBJECT')
    # texture nodes must use the ORIGINAL uv (they use explicit or active_render)
    for o in objs:
        for u in o.data.uv_layers: u.active_render=(u.name!='atlas' and u==o.data.uv_layers[0])
        o.data.uv_layers['atlas'].active=True
    # position wheel away so AO does not mix: keep at own corner for AO
    wo.location=Vector(c.tolist())
    sc.render.engine='CYCLES'; sc.cycles.device='CPU'; sc.cycles.samples=1; sc.render.threads_mode='FIXED'; sc.render.threads=2; sc.render.bake.margin=6
    sc.view_settings.view_transform='Raw' if 'Raw' in [i.identifier for i in bpy.types.ColorManagedViewSettings.bl_rna.properties['view_transform'].enum_items] else 'Standard'
    imgs={}
    mats=set(m for o in objs for m in o.data.materials if m)
    for o in objs:
        for i,m in enumerate(o.data.materials):
            if m is None:
                m=bpy.data.materials.new('none'); m.use_nodes=True; o.data.materials[i]=m; kinds[m.name]='tex'; mats.add(m)
    for mode in ('base','rough','metal','paint','light','ao'):
        res=RES if mode in('base','rough','metal','paint','light') else 1024
        im=bpy.data.images.new('b_'+mode,res,res,alpha=False,float_buffer=False); im.colorspace_settings.name='sRGB' if mode=='base' else 'Non-Color'
        imgs[mode]=im
        for m in mats:
            nt=m.node_tree; t=nt.nodes.get('BAKE_T') or nt.nodes.new('ShaderNodeTexImage'); t.name='BAKE_T'; t.image=im; nt.nodes.active=t
            for n in nt.nodes: n.select=(n==t)
            if mode!='ao': emit_setup(m,mode,kinds.get(m.name,'tex'))
        for o in objs: o.select_set(True)
        if mode=='ao':
            sc.cycles.samples=48; sc.world=bpy.data.worlds.new('w'); sc.world.light_settings.distance=1.2
            bpy.ops.mesh.primitive_plane_add(size=14,location=(0,0,0)); pl=bpy.context.object
            bpy.ops.object.select_all(action='DESELECT')
            for o in objs: o.select_set(True)
            bpy.context.view_layer.objects.active=bo
        bpy.ops.object.bake(type='AO' if mode=='ao' else 'EMIT',use_clear=True,margin=6)
        if mode=='ao': bpy.data.objects.remove(pl)
        im.filepath_raw=f'/home/claude/build/traffic/{cid}_{mode}.png'; im.file_format='PNG'; im.save()
    wo.location=(0,0,0)
    # vertex colours: b = wheel id
    for o in objs:
        for u in [u.name for u in o.data.uv_layers if u.name!='atlas']: o.data.uv_layers.remove(o.data.uv_layers[u])
        while o.data.color_attributes: o.data.color_attributes.remove(o.data.color_attributes[0])
        ca=o.data.color_attributes.new('Col','FLOAT_COLOR','POINT')
        ca.data.foreach_set('color',[0.,0.,0.,1.]*len(o.data.vertices))
        o.data.materials.clear(); m=bpy.data.materials.get('T') or bpy.data.materials.new('T'); o.data.materials.append(m)
        o.data.polygons.foreach_set('material_index',[0]*len(o.data.polygons))
    parts=[bo]
    for i,k in enumerate(('FL','FR','RL','RR')):
        w=wo.copy(); w.data=wo.data.copy(); sc.collection.objects.link(w)
        if k[1]=='R': w.data.transform(Matrix.Rotation(math.pi,4,'Z'))
        cc=info[k][0]; cen=Vector((float(cc[0]),float(cc[1]),float(info['RL'][0][2])))
        if k[0]=='F': cen.x=math.copysign(abs(float(info['RL'][0][0])) if abs(abs(float(cc[0]))-abs(float(info['RL'][0][0])))<.12 else abs(float(cc[0])),cen.x)
        w.data.transform(Matrix.Translation(cen)); info[k].append(cen)
        w.data.color_attributes[0].data.foreach_set('color',[0.,0.,(i+1)/5.0,1.]*len(w.data.vertices)); parts.append(w)
    bpy.data.objects.remove(wo)
    o=join(parts,cid)
    o.data.color_attributes.active_color_index=0
    tris=sum(len(p.vertices)-2 for p in o.data.polygons)
    P=np.array([v.co[:] for v in o.data.vertices])
    meta=dict(id=cid,tris=tris,size=[float(x) for x in P.max(0)-P.min(0)],radius=rad,wheels={k:[float(x) for x in info[k][2]] for k in info},tint=cid not in FIXED)
    json.dump(meta,open(f'/home/claude/build/traffic/{cid}.json','w'))
    bpy.ops.object.select_all(action='DESELECT'); o.select_set(True)
    bpy.ops.export_scene.gltf(filepath=f'/home/claude/build/traffic/{cid}.glb',use_selection=True,export_format='GLB',export_materials='PLACEHOLDER',export_vertex_color='ACTIVE',export_all_vertex_colors=True,export_animations=False)
    print('DONE',cid,'tris',tris,'killed',len(kill),'body',nb,'r%.3f'%rad,[round(x,2) for x in meta['size']],{k:v for k,v in kinds.items()},flush=True)
