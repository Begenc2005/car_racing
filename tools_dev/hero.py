import bpy,sys,math,mathutils,re,os,json,bmesh
from mathutils import Vector,Matrix
import numpy as np
S='/home/claude/assets/raw/cars/'; OUT='/home/claude/build/hero/'
# rules: list of (regex on "object|material", canonical)   first match wins. canonical 'keep:<name>' keeps imported material under that name
CFG={
'vesper':dict(f='khronos',L=4.45,sx=.92,ax='-Y',front='rear',dec=[(r'Wipers\|',.05),(r'WheelRear.Rim',.55)],rules=[
  (r'\|Paint 1','paint'),(r'\|Paint 2','paint2'),(r'\|Glass','glass'),(r'\|Mirror','mirror'),(r'\|Headlight','lamp_head'),(r'\|Brakelight','lamp_tail'),(r'\|Signallight','lamp_signal'),
  (r'License','plate'),(r'\|Interior 3','interior_accent'),(r'\|Interior [12]|\|Panel|\|Floormat','interior'),(r'\|Hardware','chrome_dark'),(r'\|Dashboard','keep:dash'),
  (r'\|Mechanical','keep:mech'),(r'\|Material_2','matte_black'),(r'\|Rim1','rim_dark'),(r'\|Rim2','rim'),(r'\|Brake$','caliper'),(r'\|Disc','keep:disc'),(r'\|Tireside','keep:tyreside'),(r'\|Tiretread','keep:tyretread')],
  steer=r'InteriorSteeringWheel|InteriorSteeringEmblem',wheel=r'^(Wheel|Mesh_)',cal=r'BrakePad'),
'falcone':dict(f='3ab97705',L=4.42,ax='-X',front='own',rules=[
  (r'bodycolou?r','paint'),(r'GLASS_CLEAN','glass'),(r'^Stoplight','keep:lamp_tail'),(r'^Turnsignal','keep:lamp_signal'),(r'^Revers','keep:lamp_reverse'),(r'^Light_glass','keep:lamp_head'),
  (r'\|UCB','keep:ucb'),(r'INTERIOR','keep:interior_t'),(r'RIM','keep:rim_t'),(r'BRAKES','keep:brake_t')],steer=r'^Steering_wheel',wheel=r'^(Wheel_|Brake_disk|Caliper)',cal=r'^Caliper'),
'vulcan':dict(f='955edc73',L=4.95,ax='-Y',front='own',rules=[
  (r'\|body','paint'),(r'GLASS_CLEAN','glass'),(r'^Taillights_glass_rev','keep:lamp_reverse'),(r'^Taillights_glass','keep:lamp_tail'),(r'^Headlights_glass','keep:lamp_head'),(r'^Turnsignals','keep:lamp_signal'),
  (r'\|UCB','keep:ucb'),(r'INTERIOR','keep:interior_t'),(r'RIM','keep:rim_t'),(r'BADGES','keep:badges'),(r'Numberplate','keep:plate_t')],steer=r'^Steering_wheel',wheel=r'^(Wheel_|brakes_)',cal=r'^$'),
'solaris':dict(f='f17b9d37',L=4.65,ax='-Y',front='rear',tris=150000,rules=[
  (r'\|body_color','paint'),(r'\|Material.001','lamp_tail'),(r'chrome_turn','lamp_head'),(r'\|headlightC','glass_clear'),(r'\|plasticShiny','glass_dark'),(r'\|plasticBlur','matte_black'),(r'\|blockers','void'),(r'\|chrome','chrome_dark'),
  (r'\|rims','rim'),(r'\|metal_1','disc'),(r'\|brakeC','caliper'),(r'\|rubber','keep:tyretread'),(r'\|tireProt','keep:tyreside')],steer=r'^$',wheel=r'\|(rims|metal_1|brakeC|rubber|tireProt)',cal=r'brakeC'),
'nocturne':dict(f='9363e931',L=4.12,ax='-Y',front='rear',tris=150000,rules=[
  (r'\|body_color','paint'),(r'\|Material.002|chrome_StopLight','lamp_tail'),(r'chrome_turn','lamp_head'),(r'\|headlightC','glass_clear'),(r'\|plasticShiny','glass_dark'),(r'\|plasticBlur','matte_black'),(r'\|blockers','void'),(r'\|chrome','chrome_dark'),
  (r'\|rims','rim'),(r'\|metal_1','disc'),(r'\|brakeC','caliper'),(r'\|rubber','keep:tyretread'),(r'\|tireProt','keep:tyreside')],steer=r'^$',wheel=r'\|(rims|metal_1|brakeC|rubber|tireProt)',cal=r'brakeC'),
'sovereign':dict(f='bf29aca0',L=5.25,ax='+Y',front='rear',drop=r'\|(Background|Floor|FloorTiles|FloorChrome|FloorColour)',rules=[
  (r'\|Paint','paint'),(r'\|Mesh','keep:grille'),(r'\|MatteBlack','matte_black'),(r'\|LightGlass','glass_clear'),(r'\|Chrome','chrome'),(r'\|material','lamp_head'),(r'\|Glass','glass_dark'),(r'\|Rear','lamp_tail'),(r'\|Indicator','lamp_signal'),(r'\|GlossBlack','gloss_black'),
  (r'\|Tire','tyre'),(r'\|BrakeDisc','disc'),(r'\|Logo','chrome'),(r'\|SilverWheel','rim'),(r'\|BlackWheel','rim_dark'),(r'\|Caliper','caliper'),(r'\|NumberPlate','plate')],steer=r'^$',wheel=r'\|(Tire|BrakeDisc|SilverWheel|BlackWheel|Caliper)',cal=r'Caliper'),
'basilisk':dict(f='0a20e49a',L=4.62,ax='+Y',front='own',drop=r'shadow',rules=[
  (r'\|clearcoat','paint'),(r'\|car_glass','glass_dark'),(r'\|car_tire','keep:tyre_t'),(r'wheel.*\|car_body','keep:rim_t'),(r'brake','caliper'),(r'\|car_body','keep:body_t')],steer=r'^$',wheel=r'^car_(wheel|brake)',cal=r'^car_brake'),
'kestrel':dict(f='22abe528',L=4.32,ax='-Y',front='rear',rules=[
  (r'\|body','paint'),(r'\|chrome$','chrome'),(r'\|Chrome_lights','keep:reflector'),(r'\|headlight_glass','keep:lampglass'),(r'\|glass','glass'),(r'numberplate','plate'),(r'\|plastic','matte_black'),(r'\|void','void'),(r'\|bottom','keep:bottom'),(r'\|grill','keep:grille'),(r'\|rimstock','keep:rim_t')],steer=r'^$',wheel=r'^wheel_',cal=r'^$'),
}
which=sys.argv[sys.argv.index('--')+1:] or list(CFG)
for cid in which:
    C=CFG[cid]
    bpy.ops.wm.read_factory_settings(use_empty=True); sc=bpy.context.scene
    bpy.ops.import_scene.gltf(filepath=S+C['f']+'.glb')
    # neutralise logo textures
    for im in bpy.data.images:
        if cid=='vesper' and im.name.startswith(('Image_3','Image_10')):
            n=im.size[0]*im.size[1]; v=0.0 if im.name.startswith('Image_3') else 0.013
            im.pixels.foreach_set(np.tile(np.array([v,v,v,1],dtype=np.float32),n)); im.update(); im.pack()
    obs=[o for o in sc.objects if o.type=='MESH']
    tag={}
    for o in obs: tag[o.name]=o.name
    for o in list(obs):
        if C.get('drop') and re.search(C['drop'],o.name+'|'+(o.data.materials[0].name if o.data.materials else ''),re.I): bpy.data.objects.remove(o); obs.remove(o)
    R=Matrix.Rotation(math.radians({'-X':-90,'+X':90,'-Y':180,'+Y':0}[C['ax']]),4,'Z')
    MW={o.name:o.matrix_world.copy() for o in obs}
    for o in obs:
        if o.data.users>1: o.data=o.data.copy()
        o.parent=None; neg=MW[o.name].determinant()<0
        o.data.transform(R@MW[o.name]); 
        if neg: o.data.flip_normals()
        o.matrix_basis=Matrix.Identity(4); o.matrix_parent_inverse=Matrix.Identity(4)
    P=np.concatenate([np.array([v.co[:] for v in o.data.vertices]) for o in obs]); mn,mx=P.min(0),P.max(0)
    s=C['L']/(mx[1]-mn[1]); T=Matrix.Scale(C.get('sx',1),4,Vector((1,0,0)))@Matrix.Scale(s,4)@Matrix.Translation(Vector((-(mn[0]+mx[0])/2,-(mn[1]+mx[1])/2,-mn[2])))
    for o in obs: o.data.transform(T)
    # canonical materials
    canon={}
    def cmat(name,src,objname):
        keep=name.startswith('keep:'); nm=name[5:] if keep else name
        if nm=='lampglass': pass
        if nm in canon: return canon[nm]
        if keep: m=src.copy(); m.name=nm
        else:
            m=bpy.data.materials.new(nm); m.use_nodes=True
        canon[nm]=m; return m
    for o in list(obs):
        for i,m in enumerate(o.data.materials):
            key=o.name+'|'+(m.name if m else '')
            for rx,c in C['rules']:
                if re.search(rx,key): o.data.materials[i]=cmat(c,m,o.name); break
            else: print('UNMATCHED',cid,key)
        o['key']=key
    # kestrel lamp glass : split front/rear
    if cid=='kestrel':
        lg=canon['lampglass']; h=lg.copy(); h.name='lamp_head'; t=lg.copy(); t.name='lamp_tail'
        for o in obs:
            if lg.name in [m.name for m in o.data.materials]:
                o.data.materials.append(h); o.data.materials.append(t); n=len(o.data.materials)
                for p in o.data.polygons: p.material_index=n-2 if p.center.y>0 else n-1
    if cid=='basilisk':
        # delete body faces that lie under the clearcoat shell
        cc=[o for o in obs if o.name.startswith('clearcoat')][0]; bd=[o for o in obs if o.name.startswith('car_body')][0]
        from mathutils.kdtree import KDTree
        kd=KDTree(len(cc.data.polygons)); 
        for p in cc.data.polygons: kd.insert(p.center,p.index)
        kd.balance(); kill=[p.index for p in bd.data.polygons if kd.find(p.center)[2]<0.006 and abs(cc.data.polygons[kd.find(p.center)[1]].normal.dot(p.normal))>.9]
        bm=bmesh.new(); bm.from_mesh(bd.data); bm.faces.ensure_lookup_table(); bmesh.ops.delete(bm,geom=[bm.faces[i] for i in kill],context='FACES'); bm.to_mesh(bd.data); bm.free(); print('basilisk paint faces removed',len(kill),'of cc',len(cc.data.polygons))
    tot=sum(sum(len(p.vertices)-2 for p in o.data.polygons) for o in obs)
    def decimate(o,ratio):
        if ratio>=.98: return
        src=o.data.copy(); so=bpy.data.objects.new('src',src); sc.collection.objects.link(so)
        bpy.context.view_layer.objects.active=o; o.select_set(True)
        d=o.modifiers.new('d','DECIMATE'); d.ratio=ratio; bpy.ops.object.modifier_apply(modifier='d')
        t=o.modifiers.new('t','DATA_TRANSFER'); t.object=so; t.use_loop_data=True; t.data_types_loops={'CUSTOM_NORMAL'}; t.loop_mapping='POLYINTERP_NEAREST'; bpy.ops.object.modifier_apply(modifier='t')
        bpy.data.objects.remove(so)
    for rx,r in C.get('dec',[]):
        for o in obs:
            if re.search(rx,o['key']): decimate(o,r)
    if C.get('tris') and tot>C['tris']:
        for o in obs: decimate(o,C['tris']/tot)
    def join(objs,name):
        if not objs: return None
        for o in bpy.context.selected_objects: o.select_set(False)
        for o in objs: o.select_set(True)
        bpy.context.view_layer.objects.active=objs[0]
        if len(objs)>1: bpy.ops.object.join()
        o=bpy.context.view_layer.objects.active; o.name=name; o.data.name=name; return o
    def sepq(objs,name):
        """split objs in 4 quadrants, returns dict"""
        o=join(objs,name)
        if not o: return {}
        r={}
        for k,(sx,sy) in {'FL':(-1,1),'FR':(1,1),'RL':(-1,-1),'RR':(1,-1)}.items():
            c=o.copy(); c.data=o.data.copy(); sc.collection.objects.link(c); c.name=name+'_'+k
            bm=bmesh.new(); bm.from_mesh(c.data)
            bmesh.ops.delete(bm,geom=[f for f in bm.faces if not(f.calc_center_median().x*sx>0 and f.calc_center_median().y*sy>0)],context='FACES'); bmesh.ops.delete(bm,geom=[v for v in bm.verts if not v.link_faces],context='VERTS'); bm.to_mesh(c.data); bm.free(); r[k]=c
        bpy.data.objects.remove(o); return r
    W=[o for o in obs if re.search(C['wheel'],o['key'])]; cal=[o for o in W if C['cal']!='^$' and re.search(C['cal'],o['key'])]; W=[o for o in W if o not in cal]
    st=[o for o in obs if C['steer']!='^$' and re.search(C['steer'],o['key'])]
    body=[o for o in obs if o not in W and o not in cal and o not in st]
    bo=join(body,'body'); wq=sepq(W,'wheel'); cq=sepq(cal,'cal'); so=join(st,'steer')
    def bb(o):
        q=np.array([v.co[:] for v in o.data.vertices]); return (q.min(0)+q.max(0))/2,q.max(0)-q.min(0)
    info={k:bb(o) for k,o in wq.items()}
    rR=float(info['RL'][1][2]/2); rF=float(info['FL'][1][2]/2) if C['front']=='own' else rR
    cx=lambda k,z:[float(math.copysign(abs(info[k[0]+'L' if False else k][0][0]),info[k][0][0])),float(info[k][0][1]),z]
    meta=dict(id=cid,length=C['L'],size=[float(x) for x in (mx-mn)*s],rf=rF,rr=rR,wf=float(info['RL'][1][0] if C['front']!='own' else info['FL'][1][0]),wr=float(info['RL'][1][0]))
    trF=abs(info['FL'][0][0])*.5+abs(info['FR'][0][0])*.5; trR=abs(info['RL'][0][0])*.5+abs(info['RR'][0][0])*.5
    meta['wheels']={k:[float((trF if k[0]=='F' else trR)*(-1 if k[1]=='L' else 1)),float(info[k][0][1]),float(rF if k[0]=='F' else rR)] for k in info}
    print('INFO',cid,'rf %.3f rr %.3f'%(rF,rR),{k:[round(x,2) for x in v] for k,v in meta['wheels'].items()},'size',[round(x,2) for x in meta['size']],'tris',tot)
    out=[bo]
    # AO bake (vertex colours) with wheels present
    sc.render.engine='CYCLES'; sc.cycles.samples=64; sc.render.threads_mode='FIXED'; sc.render.threads=2; sc.render.bake.target='VERTEX_COLORS'
    sc.world=bpy.data.worlds.new('w'); sc.world.light_settings.distance=1.0
    bpy.ops.mesh.primitive_plane_add(size=20,location=(0,0,-0.0)); pl=bpy.context.object
    # glass should not occlude
    gl=None
    allo=[bo]+list(wq.values())+list(cq.values())+([so] if so else [])
    glassm={m.name for m in canon.values() if m.name.startswith(('glass',)) and m.name!='glass_dark'}
    for o in allo:
        while o.data.color_attributes: o.data.color_attributes.remove(o.data.color_attributes[0])
        ca=o.data.color_attributes.new('Col','BYTE_COLOR','POINT'); o.data.color_attributes.active_color=ca; o.data.color_attributes.render_color_index=0
    # temporarily split glass off
    gidx=[i for i,m in enumerate(bo.data.materials) if m.name in glassm]
    if gidx:
        gl=bo.copy(); gl.data=bo.data.copy(); sc.collection.objects.link(gl); gl.name='bodyglass'
        for ob,inv in ((gl,False),(bo,True)):
            bm=bmesh.new(); bm.from_mesh(ob.data); bmesh.ops.delete(bm,geom=[f for f in bm.faces if (f.material_index in gidx)==inv],context='FACES'); bmesh.ops.delete(bm,geom=[v for v in bm.verts if not v.link_faces],context='VERTS'); bm.to_mesh(ob.data); bm.free()
        gl.hide_render=True
        gl.data.color_attributes[0].data.foreach_set('color',[1.]*4*len(gl.data.vertices))
    for o in allo:
        for x in bpy.context.selected_objects: x.select_set(False)
        o.select_set(True); bpy.context.view_layer.objects.active=o; bpy.ops.object.bake(type='AO',target='VERTEX_COLORS')
    bpy.data.objects.remove(pl)
    if gl: gl.hide_render=False; out.append(gl)
    # wheel meshes : left side, centred
    def center(o,c): o.data.transform(Matrix.Translation(Vector([-float(x) for x in c])))
    fsrc='FL' if C['front']=='own' else 'RL'
    wf=wq[fsrc]; center(wf,info[fsrc][0]); 
    if C['front']=='own':
        wr=wq['RL']; center(wr,info['RL'][0]); wf.name='wheel_f'; wr.name='wheel_r'; out+=[wf,wr]
    else: wf.name='wheel_r'; out.append(wf); wr=wf
    if cq:
        for tgt,k in (('cal_f','RL' if C['front']!='own' else 'FL'),('cal_r','RL')):
            c=cq[k]
            if tgt=='cal_r' and C['front']!='own':
                continue
            center(c,info[k][0]); c.name=tgt if C['front']=='own' else 'cal_r'; out.append(c)
    if so:
        q=np.array([v.co[:] for v in so.data.vertices]); c=q.mean(0); 
        # axis = smallest variance direction
        u,sv,vt=np.linalg.svd(q-c,full_matrices=False); axis=vt[2]; axis=axis if axis[1]<0 else -axis
        c=(q.min(0)+q.max(0))/2; center(so,c); meta['steer']=dict(pos=[float(x) for x in c],axis=[float(x) for x in axis]); so.name='steer'; out.append(so)
    for o in list(sc.objects):
        if o not in out: bpy.data.objects.remove(o)
    for x in bpy.context.selected_objects: x.select_set(False)
    ft=0
    for o in out: o.select_set(True); ft+=sum(len(p.vertices)-2 for p in o.data.polygons)
    meta['tris']=ft; json.dump(meta,open(OUT+cid+'.json','w'),indent=1)
    bpy.ops.export_scene.gltf(filepath=OUT+cid+'.glb',use_selection=True,export_format='GLB',export_vertex_color='ACTIVE',export_all_vertex_colors=False,export_animations=False,export_tangents=True,export_image_format='AUTO')
    # blurred rim: render outer side of wheel without tyre
    for o in list(sc.objects):
        if o is not wr: o.hide_render=True
    tyrem={'tyre','tyreside','tyretread','tyre_t'}
    ortho=rR*2
    cam=bpy.data.objects.new('c',bpy.data.cameras.new('c')); sc.collection.objects.link(cam); sc.camera=cam; cam.data.type='ORTHO'; cam.data.ortho_scale=ortho; cam.location=(-3,0,0); cam.rotation_euler=(math.radians(90),0,math.radians(-90))
    sc.world.use_nodes=True; e=sc.world.node_tree.nodes.new('ShaderNodeTexEnvironment'); e.image=bpy.data.images.load('/home/claude/tools/hdri/studio_small_08.hdr'); sc.world.node_tree.links.new(e.outputs[0],sc.world.node_tree.nodes['Background'].inputs[0])
    for m in bpy.data.materials:
        b=next((n for n in m.node_tree.nodes if n.type=='BSDF_PRINCIPLED'),None) if m.use_nodes else None
        if b and m.name.startswith('rim'):
            if not b.inputs['Base Color'].is_linked: b.inputs['Base Color'].default_value=(.35,.35,.36,1) if m.name=='rim' else (.06,.06,.06,1); b.inputs['Metallic'].default_value=1; b.inputs['Roughness'].default_value=.3
        elif b and not b.inputs['Base Color'].is_linked: b.inputs['Base Color'].default_value=(.02,.02,.02,1)
    sc.render.film_transparent=True; sc.cycles.samples=32; sc.cycles.use_denoising=True; sc.render.resolution_x=sc.render.resolution_y=512; sc.view_settings.view_transform='Standard'; sc.render.image_settings.file_format='PNG'; sc.render.image_settings.color_mode='RGBA'; sc.render.filepath=OUT+cid+'_rim.png'; bpy.ops.render.render(write_still=True)
    print('DONE',cid,ft,[m.name for m in canon.values()],flush=True)
