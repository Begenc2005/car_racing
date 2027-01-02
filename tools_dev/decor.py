# decor.py -- id... : street and harbour props -> one mesh + two textures each
import bpy,bmesh,sys,os,re,math,json
import numpy as np
from mathutils import Vector,Matrix
R='/home/claude/assets/raw/'; O='/home/claude/build/decor/'
# file(s), size (axis,metres), triangles, texture, options
J={
'busstop':dict(f='props/1ff740',s=('z',2.55),t=4200,r=1024,ad=r'ad|poster|sketchfab|Material_7|screen'),
'citylight':dict(f='bkp/62e3d6',s=('z',2.5),t=2600,r=512),
'phone':dict(f='props/3b50fb',s=('z',2.0),t=3200,r=512),
'escooter':dict(f='props/396912',s=('y',1.12),t=2600,r=512,copies=[(0,0,0),(.62,.05,6),(1.25,-.04,-5)]),
'hotdog':dict(f='props/41e6a9',s=('z',2.45),t=8000,r=1024),
'icecream':dict(f='props/4db2e3',s=('z',2.35),t=5000,r=1024),
'parasol':dict(f='props/280a65',s=('z',2.75),t=2600,r=512),
'meter':dict(f='props/a1932b',s=('z',1.5),t=1400,r=512),
'dumpster':dict(f='props/989ea7',s=('x',4.1),t=4200,r=1024),
'skip':dict(f='bkp/1fbc9d',s=('x',3.5),t=5000,r=1024),
'barrier':dict(f='props/bf6735',s=('x',2.3),t=1700,r=512),
'jersey':dict(f='bkp/767958',s=('y',3.4),t=2400,r=1024,keep=lambda c,d:c.x<0),
'urn':dict(f='props/c0c7f5',s=('z',1.75),t=3400,r=512),
'statue':dict(f='props/ad3fe0',s=('z',3.5),t=9000,r=1024,plinth=(1.9,3.9,2.1)),
'lion':dict(f='props/d5e6b6',s=('x',3.0),t=7000,r=512,plinth=(3.5,2.9,1.3),col=(.105,.075,.045)),
'clocklamp':dict(f='props/043dfb',s=('z',4.9),t=5000,r=512),
'bollard':dict(f='props/9b9db7',s=('z',1.0),t=420,r=256),
'keepright':dict(f='bkp/14cc11',s=('z',1.75),t=1300,r=512),
'cone':dict(f='props/e03b1d',s=('z',.75),t=420,r=256,pick='Traffic_Cone'),
'beach':dict(f='props/b1e7c2',s=('z',2.35),t=4200,r=512),
'bikes':dict(f='bikes',s=None,t=15000,r=1024),
'yacht':dict(f='props/0dd451',s=('y',38.0),t=8600,r=1024),
'speedboat':dict(f='props/09a9fc',s=('x',11.0),t=14000,r=1024),
'zefiro':dict(f='props/5c2992',s=('y',14.0),t=12000,r=512),
'capecod':dict(f='props/98aeec',s=('y',12.0),t=12000,r=512),
'sail1':dict(f='props/76d0b1',s=('z',19.0),t=2600,r=1024),
'sail2':dict(f='props/84f398',s=('y',19.0),t=12000,r=1024),
'fish1':dict(f='props/649c00',s=('x',15.0),t=9999,r=1024),
'fish2':dict(f='props/c28524',s=('x',11.5),t=12000,r=1024),
'crane':dict(f='props/c49f58',s=('z',46.0),t=16000,r=512),
'lighthouse':dict(f='props/5733d2',s=('x',150.0),t=14000,r=1024),
'pier':dict(blend='/tmp/pier.blend',f='',s=('y',44.0),t=9999,r=1024,noshift=1),
'balloon':dict(f='props/ab7a88',s=('z',24.0),t=8000,r=512),
'hangar':dict(f='bkc/5af059df',s=('z',9.3),t=11000,r=2048),
'airliner':dict(f='bkc/90155e42',s=('z',17.2),t=19000,r=2048),
'ufo':dict(f='bkc/571fd166',s=('x',17.0),t=5200,r=1024),
'satcrash':dict(f='bkc/6aac9fa5',s=('z',7.4),t=8500,r=1024),
'minelamp':dict(f='bkc/ca09c256',s=('z',.48),t=900,r=512),
'oldtank':dict(f='bkc/8784ff2a',s=('z',10.5),t=9000,r=1024),
'drums':dict(f='bkc/49bba046',s=('z',1.6),t=3600,r=1024),
'rail':dict(f='bkc/4b8f45e9',s=('x',1.6),t=1500,r=1024),
'fire':dict(f='bkc/86e5031a',s=('x',1.6),t=1800,r=1024),
'tent':dict(f='bkc/6c7c45bb',s=('x',3.4),t=3200,r=1024),
'cart':dict(f='bkc/5548d4ed',s=('z',2.2),t=7000,r=1024),
'crate':dict(f='bkc/bc3c8bf5',s=('z',.55),t=500,r=512),
'mast':dict(f='bkc/f8825a59',s=('z',46.0),t=9000,r=1024),
}
which=sys.argv[sys.argv.index('--')+1:] or list(J)
def bb(obs):
    mn=np.full(3,1e9); mx=-mn
    for o in obs:
        q=np.empty(len(o.data.vertices)*3,np.float32); o.data.vertices.foreach_get('co',q); q=q.reshape(-1,3)
        if len(q): mn=np.minimum(mn,q.min(0)); mx=np.maximum(mx,q.max(0))
    return mn,mx
def load(f):
    b0=set(bpy.data.objects); bpy.ops.import_scene.gltf(filepath=R+f+'.glb'); new=[o for o in bpy.data.objects if o not in b0]; obs=[o for o in new if o.type=='MESH']; MW={o.name:o.matrix_world.copy() for o in obs}
    for o in obs:
        if o.data.users>1 or o.data.shape_keys: o.data=o.data.copy()
        if o.data.shape_keys: o.shape_key_clear()
        neg=MW[o.name].determinant()<0; o.parent=None; o.modifiers.clear(); o.data.transform(MW[o.name]); o.matrix_world=Matrix.Identity(4)
        if neg: o.data.flip_normals()
    for o in new:
        if o not in obs: bpy.data.objects.remove(o)
    return obs
def join(obs):
    bpy.ops.object.select_all(action='DESELECT')
    for o in obs: o.select_set(True)
    bpy.context.view_layer.objects.active=obs[0]
    if len(obs)>1: bpy.ops.object.join()
    return bpy.context.view_layer.objects.active
def fit(o,ax,m):
    mn,mx=bb([o]); s=m/(mx['xyz'.index(ax)]-mn['xyz'.index(ax)]); o.data.transform(Matrix.Scale(s,4)@Matrix.Translation(Vector((-(mn[0]+mx[0])/2,-(mn[1]+mx[1])/2,-mn[2]))))
def tris(o): return sum(len(p.vertices)-2 for p in o.data.polygons)
def reduce(o,n):
    t=tris(o)
    if t<=n*1.03: return
    src=bpy.data.objects.new('s',o.data.copy()); bpy.context.scene.collection.objects.link(src)
    bm=bmesh.new(); bm.from_mesh(o.data); mn,mx=bb([o]); bmesh.ops.remove_doubles(bm,verts=bm.verts,dist=float(max(mx-mn))*4e-5); bm.to_mesh(o.data); bm.free()
    bpy.ops.object.select_all(action='DESELECT'); o.select_set(True); bpy.context.view_layer.objects.active=o
    for k in range(3):
        t=tris(o)
        if t<=n*1.05: break
        d=o.modifiers.new('d','DECIMATE'); d.ratio=n/t; bpy.ops.object.modifier_apply(modifier='d')
    d=o.modifiers.new('t','DATA_TRANSFER'); d.object=src; d.use_loop_data=True; d.data_types_loops={'CUSTOM_NORMAL'}; d.loop_mapping='POLYINTERP_NEAREST'; bpy.ops.object.modifier_apply(modifier='t'); bpy.data.objects.remove(src)
def adquad(o,img,x0,x1,z0,z1,y,face):
    m=bpy.data.materials.new('AD'); m.use_nodes=True; nt=m.node_tree; t=nt.nodes.new('ShaderNodeTexImage'); t.image=bpy.data.images.load(img); b=nt.nodes['Principled BSDF']; nt.links.new(t.outputs[0],b.inputs['Base Color']); b.inputs['Roughness'].default_value=.12
    me=bpy.data.meshes.new('ad'); V=[(x0,y,z0),(x1,y,z0),(x1,y,z1),(x0,y,z1)]; me.from_pydata(V,[],[(0,1,2,3) if face<0 else (1,0,3,2)]); uv=me.uv_layers.new(name=o.data.uv_layers[0].name if o.data.uv_layers else 'UVMap'); U=[(0,0),(1,0),(1,1),(0,1)] if face<0 else [(0,0),(1,0),(1,1),(0,1)]
    uv.data.foreach_set('uv',[c for q in U for c in q]); me.materials.append(m); q=bpy.data.objects.new('ad',me); bpy.context.scene.collection.objects.link(q); return q
for cid in which:
    C=J[cid]; bpy.ops.wm.read_factory_settings(use_empty=True); sc=bpy.context.scene
    if cid=='bikes':
        L=[]; rk=join(load('props/597656')); fit(rk,'x',2.5); reduce(rk,2600); L.append(rk)
        for k,(f,ax,ln,x,ry) in enumerate([('bkp/78f9ed','y',1.72,-.78,4),('props/4cc719','x',1.74,.10,-86),('bkp/78f9ed','y',1.72,.86,-3)]):
            b=join(load(f)); fit(b,ax,ln); reduce(b,4200)
            if k==2:
                for i,m in enumerate(b.data.materials):
                    m=m.copy(); b.data.materials[i]=m; q=next((n for n in m.node_tree.nodes if n.type=='BSDF_PRINCIPLED'),None)
                    if q and not q.inputs['Base Color'].is_linked:
                        c=list(q.inputs['Base Color'].default_value); 
                        if c[2]>c[0]+.1: q.inputs['Base Color'].default_value=(.42,.05,.03,1)
            b.data.transform(Matrix.Translation(Vector((x,.32,0)))@Matrix.Rotation(math.radians(ry),4,'Z')); L.append(b)
        for o in L:
            for i,u in enumerate(list(o.data.uv_layers)):
                if i==0: u.name='UVMap'
        for o in L:
            while len(o.data.uv_layers)>1: o.data.uv_layers.remove(o.data.uv_layers[-1])
            if not o.data.uv_layers: o.data.uv_layers.new(name='UVMap')
        o=join(L); mn,mx=bb([o]); o.data.transform(Matrix.Translation(Vector((-(mn[0]+mx[0])/2,-(mn[1]+mx[1])/2,-mn[2]))))
    else:
        if C.get('blend'): bpy.ops.wm.open_mainfile(filepath=C['blend']); sc=bpy.context.scene; obs=[o for o in sc.objects if o.type=='MESH']
        else: obs=load(C['f'])
        if C.get('pick'):
            print('NAMES',cid,[(o.name,len(o.data.polygons),[round(float(x),2) for x in (bb([o])[0]+bb([o])[1])/2],[round(float(x),2) for x in bb([o])[1]-bb([o])[0]]) for o in obs])
            obs=[o for o in obs if re.search(C['pick'],o.name,re.I)][:1] or obs[:1]
        for o in obs:
            for i,u in enumerate(list(o.data.uv_layers)):
                if i==0: u.name='UVMap'
            while len(o.data.uv_layers)>1: o.data.uv_layers.remove(o.data.uv_layers[-1])
            if not o.data.uv_layers: o.data.uv_layers.new(name='UVMap')
        keepset=set(obs)
        for o in list(sc.objects):
            if o not in keepset: bpy.data.objects.remove(o)
        o=join(obs)
        if C.get('keep'):
            mn,mx=bb([o]); cc=Vector(((mn+mx)/2).tolist()); bm=bmesh.new(); bm.from_mesh(o.data); bmesh.ops.delete(bm,geom=[f for f in bm.faces if not C['keep'](f.calc_center_median()-cc,None)],context='FACES'); bmesh.ops.delete(bm,geom=[v for v in bm.verts if not v.link_faces],context='VERTS'); bm.to_mesh(o.data); bm.free()
        if not C.get('noshift'): fit(o,*C['s'])
        reduce(o,C['t'])
        if C.get('col'):
            for m in o.data.materials:
                q=next(n for n in m.node_tree.nodes if n.type=='BSDF_PRINCIPLED')
                for i,v in(('Base Color',(*C['col'],1)),('Metallic',.85),('Roughness',.46)):
                    for l in list(q.inputs[i].links): m.node_tree.links.remove(l)
                    q.inputs[i].default_value=v
        if C.get('copies'):
            L=[o]
            for x,y,a in C['copies'][1:]: c=o.copy(); c.data=o.data.copy(); sc.collection.objects.link(c); c.data.transform(Matrix.Translation(Vector((x,y,0)))@Matrix.Rotation(math.radians(a),4,'Z')); L.append(c)
            o=join(L); mn,mx=bb([o]); o.data.transform(Matrix.Translation(Vector((-(mn[0]+mx[0])/2,-(mn[1]+mx[1])/2,-mn[2]))))
        if C.get('plinth'):
            w,l,h=C['plinth']; L=[o]; o.data.transform(Matrix.Translation(Vector((0,0,h)))); gm=bpy.data.materials.new('granite'); gm.use_nodes=True; q=gm.node_tree.nodes['Principled BSDF']; q.inputs['Roughness'].default_value=.55
            nz=gm.node_tree.nodes.new('ShaderNodeTexNoise'); nz.inputs['Scale'].default_value=38; cr=gm.node_tree.nodes.new('ShaderNodeValToRGB'); cr.color_ramp.elements[0].color=(.16,.15,.145,1); cr.color_ramp.elements[1].color=(.36,.34,.32,1); cr.color_ramp.elements[0].position=.35; cr.color_ramp.elements[1].position=.68; tc=gm.node_tree.nodes.new('ShaderNodeTexCoord'); gm.node_tree.links.new(tc.outputs['Object'],nz.inputs['Vector']); gm.node_tree.links.new(nz.outputs['Fac'],cr.inputs[0]); gm.node_tree.links.new(cr.outputs[0],q.inputs['Base Color'])
            for sx,sy,z0,z1 in((1.28,1.18,0,.16*h),(1.14,1.09,.16*h,.24*h),(1,1,.24*h,.86*h),(1.12,1.07,.86*h,h)):
                bpy.ops.mesh.primitive_cube_add(size=1,location=(0,0,(z0+z1)/2)); b=bpy.context.object; b.scale=(w*sx,l*sy,z1-z0); bpy.ops.object.transform_apply(location=True,scale=True); md=b.modifiers.new('b','BEVEL'); md.width=.025; md.segments=2; bpy.ops.object.modifier_apply(modifier='b'); b.data.materials.append(gm); L.append(b)
            for b in L[1:]: b.data.uv_layers[0].name='UVMap'
            o=join(L)
        if cid in('busstop','citylight'): print('DIM',cid,[x.round(2).tolist() for x in bb([o])],[m.name for m in o.data.materials])
    mn,mx=bb([o]); print('MESH',cid,tris(o),(mx-mn).round(2).tolist(),flush=True)
    # ---------------- bake
    RES=C['r']; me=o.data; me.uv_layers.new(name='atlas'); bpy.ops.object.select_all(action='DESELECT'); o.select_set(True); bpy.context.view_layer.objects.active=o; me.uv_layers['atlas'].active=True
    bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.select_all(action='SELECT'); bpy.ops.uv.smart_project(angle_limit=math.radians(62),island_margin=.003 if RES>512 else .006,area_weight=.6); bpy.ops.object.mode_set(mode='OBJECT')
    for u in me.uv_layers: u.active_render=(u.name=='UVMap')
    me.uv_layers['atlas'].active=True
    sc.render.engine='CYCLES'; sc.cycles.samples=1; sc.render.threads_mode='FIXED'; sc.render.threads=2; sc.view_settings.view_transform='Raw'
    for i,m in enumerate(me.materials):
        if m is None: m=bpy.data.materials.new('n'); me.materials[i]=m
        m.use_nodes=True
    IM={}
    for mode in('base','rough','metal','normal','ao'):
        im=bpy.data.images.new(mode,RES,RES,alpha=False); im.colorspace_settings.name='sRGB' if mode=='base' else 'Non-Color'
        if mode=='base': im.generated_color=(.2,.2,.2,1)
        IM[mode]=im
        for m in set(me.materials):
            nt=m.node_tree; t=nt.nodes.get('BT') or nt.nodes.new('ShaderNodeTexImage'); t.name='BT'; t.image=im; nt.nodes.active=t
            for n in nt.nodes: n.select=n==t
            if mode in('base','rough','metal'):
                b=next((n for n in nt.nodes if n.type=='BSDF_PRINCIPLED'),None); ou=next((n for n in nt.nodes if n.type=='OUTPUT_MATERIAL'),None) or nt.nodes.new('ShaderNodeOutputMaterial'); e=nt.nodes.get('BE') or nt.nodes.new('ShaderNodeEmission'); e.name='BE'
                if ou.inputs[0].is_linked and 'orig' not in m: m['orig']=ou.inputs[0].links[0].from_node.name
                for l in list(e.inputs[0].links): nt.links.remove(l)
                s=b.inputs[{'base':'Base Color','rough':'Roughness','metal':'Metallic'}[mode]] if b else None
                if s is None: e.inputs[0].default_value=(.5,.5,.5,1)
                elif s.is_linked: nt.links.new(s.links[0].from_socket,e.inputs[0])
                else: v=s.default_value; e.inputs[0].default_value=(v,v,v,1) if isinstance(v,float) else tuple(v)
                nt.links.new(e.outputs[0],ou.inputs[0])
            elif 'orig' in m and mode=='normal': nt.links.new(nt.nodes[m['orig']].outputs[0],next(n for n in nt.nodes if n.type=='OUTPUT_MATERIAL').inputs[0])
        if mode=='ao':
            sc.cycles.samples=40; sc.world=bpy.data.worlds.new('w'); sc.world.light_settings.distance=float(max(mx-mn))*.35; 
        bpy.ops.object.select_all(action='DESELECT'); o.select_set(True); bpy.context.view_layer.objects.active=o
        bpy.ops.object.bake(type={'normal':'NORMAL','ao':'AO'}.get(mode,'EMIT'),use_clear=True,margin=6)
        im.filepath_raw=f'{O}{cid}_{mode}.png'; im.file_format='PNG'; im.save()
    for u in [u.name for u in me.uv_layers if u.name!='atlas']: me.uv_layers.remove(me.uv_layers[u])
    while me.color_attributes: me.color_attributes.remove(me.color_attributes[0])
    me.materials.clear(); me.materials.append(bpy.data.materials.new('D')); me.polygons.foreach_set('material_index',[0]*len(me.polygons)); o.name=cid
    json.dump(dict(size=(mx-mn).round(3).tolist(),tris=tris(o)),open(O+cid+'.json','w'))
    bpy.ops.object.select_all(action='DESELECT'); o.select_set(True); bpy.ops.export_scene.gltf(filepath=O+cid+'.glb',use_selection=True,export_format='GLB',export_materials='PLACEHOLDER',export_animations=False,export_tangents=True); print('DONE',cid,flush=True)
