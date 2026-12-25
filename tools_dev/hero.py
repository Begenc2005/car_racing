import bpy,sys,math,mathutils,re,os,json,bmesh
from mathutils import Vector,Matrix
import numpy as np
sys.path.insert(0,'/home/claude/tools'); import tyre as tyremod, orient
RAW='/home/claude/assets/raw/'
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
def sedan_w(n,c,d,o):
    # wheels sit at y = +-1.62 after centring; x beyond 0.6, small enough
    if max(d)<1.0 and abs(c[0])>.55 and c[2]<.75 and not re.search(r'basemesh|^car|Side Graphic|seat|low poly|handle|keyhole|License|plate',n,re.I):
        ay=AX['kestrel'][0 if c[1]>0 else 1]
        if abs(c[1]-ay)<.55: return 'c' if abs(c[1]-ay)>.10 and d[1]<.40 else 'w'
AX={'kestrel':(1.49,-1.40)}
CFG['kestrel']=dict(f='flat/174f4548.blend',L=4.72,ax='-Y',front='rear',dec=[(r'^(seat|low poly|Generic Car)',.13),(r'^(Nut|Bolt|bolt|line fluid|brake pads|metal)',.35),(r'^Brake disc',.3),(r'^(Front Middle|honeycomb|car\.005)',.42),(r'^(rear diffuser|front lip)',.24),(r'^(Side Graphic|Windshield wiper)',.12),(r'^(basemesh\.0(12|13|14|15|2[0-7]|3[1-9]|4[1-6]|51))',.6),(r'^rim',.62)],wfun=sedan_w,gentyre=r'PilotSport',tw=.95,rim=.755,
  drop=r'^(welds|metal bar|top part|bottom valve|bottom part|Rounded square|inside mesh|cap\||basemesh\.0(38|47|48|49|50)\|)',rules=[
  (r'\|.*(Licence plate metal|License plate)','plate'),
  (r'brake pads|line fluid|^bolt','matte_black'),(r'\|(Calipers|Blue paint|White Paint|Red Paint)','caliper'),(r'\|(Nickel|Bronze|1 car paint|Metal\.00|Material\.001|nickel)','disc'),
  (r'\|Rim paint','rim'),(r'\|Rim accent','rim'),(r'\|Car Paint\.001','paint'),(r'\|Car Paint','gloss_black'),
  (r'\|(Top Seat|Burlington)','interior'),(r'\|Vinyl','interior_accent'),(r'\|(Mesh|wavy chrome|Wavy plastic|glossy|Metal05|Aluminium|steel)','matte_black'),
  (r'basemesh\.02[05]\|(Glass|Clear Glass|Dark glass)','glass_clear'),(r'basemesh\.012\|Red','lamp_tail'),(r'basemesh\.012\|','glass_smoke'),(r'basemesh\.014\|','lamp_tail'),(r'\|(Windshield Glass|Glass|Clear Green|Dark glass)','glass'),(r'\|Sunroof','glass_dark'),
  (r'\|(DRL|Carlight triangle chrome white\.001)','lamp_head'),(r'\|Orange','lamp_signal'),(r'\|Mirror','mirror'),(r'\|(chrome|Chrome Smooth|Carlight|blue chrome|Steel|Metal)','chrome'),(r'\|','matte_black')],
  steer=r'^$',wheel=r'@w',cal=r'@c')
CFG['nocturne']=dict(orient=1,f='v3/534aef.glb',L=4.88,ax='-Y',front='rear',key2=1,
  drop=r'^Object_(89|87|91|78|122|136|150|20|18|29|38)\|',join=[(r'\|kuzov$',.30),(r'\|Material\.019$',.05),(r'\|Material\.026$',.45),(r'\|qora$',.5),(r'\|Material\.010$',.35),(r'\|Material\.050$',.22)],
  dec=[(r'\|visse',.18),(r'\|(diska|plaquette)',.55)],gentyre=r'\|Material\.015$',tw=.86,rim=.80,rules=[
  (r'\|kuzov','paint'),(r'\|qora','gloss_black'),(r'\|(tonirovka|Material\.010)','glass_dark'),(r'\|oyna','glass_clear'),(r'\|stop_fara','lamp_tail'),(r'\|(Material\.011|plastik_cro|Material\.028)','lamp_case'),
  (r'\|Material\.005','lamp_tail'),(r'^Object_(40|54|55)\|','lamp_head'),(r'^Object_(52|22)\|','chrome'),(r'\|Material\.038','mirror'),(r'\|Material\.016','lamp_signal'),(r'\|(Material\.037|Material\.002)','gloss_black'),
  (r'\|diska','rim'),(r'\|visse','rim_dark'),(r'\|(plaquette|Material\.009)','disc'),(r'\|Material\.007','caliper'),(r'\|','matte_black')],
  steer=r'^$',wheel=r'\|(diska|visse|plaquette|Material\.009)|@w',cal=r'\|(Material\.007|Material\.027|CRBN_JANTE|Material\.003)$')
CFG['basilisk']=dict(orient=1,f='v3/9fa460.glb',L=4.66,ax='-Y',front='own',key2=1,
  drop=r'^(mesh_50|Object_(46|42|44|73|126|128|134|85|86)\|)',dec=[(r'^Object_(10|11|144|145)\|',.05),(r'^Object_(8|142)\|',.45),(r'^Object_(13|147|18|152|4|138)\|',.45),(r'\|InteriorVelvet',.3),(r'^Object_92\|',.2)],
  gentyre=r'\|Tire$',tw=.98,rim=.80,rules=[
  (r'\|CarBody','paint'),(r'^Object_77\|','glass_dark'),(r'\|WindowsGlass','glass'),(r'\|BlackTempered','gloss_black'),(r'\|HeadlightsGlass','glass_clear'),(r'\|(HeadlightsWhite|BluLine)','lamp_head'),(r'\|HeadlightsInv','gloss_black'),(r'\|RearLight','lamp_tail'),
  (r'\|FrontGrille','keep:grille'),(r'\|CarbonFiber','keep:carbon'),(r'\|InteriorVelvet','interior'),(r'\|Seats','interior_tan'),(r'\|BlackMetallic','chrome_dark'),(r'\|(DarkerMetallic|LightMetal)','chrome'),
  (r'^Object_(8|142|16|150)\|','rim'),(r'\|Rims','rim_dark'),(r'\|RimBlue','accent'),(r'\|TireBrake','disc'),(r'\|BrakeCaliper','caliper'),(r'\|','matte_black')],
  steer=r'^Object_(116|118|114|99|112|110|102|101|108|107|105|104|93)\|',wheel=r'\|(Rims|Rims\.001|RimBlueVeins|TireBrake)$|@w',cal=r'\|BrakeCaliper')
CFG['falcone']=dict(genuv=1,orient=1,twoside=r'^(FrontBumperTagi|SideTagi|RearLightsHolder)',f='flat/e68665.glb',L=4.58,ax='-Y',front='own',key2=1,
  drop=r'^(Logo|CarFloor_0x)',dec=[(r'^(BackHoney|FrontHoney|EngineBackHoney)',.6),(r'^(SideMirror|Plane\.016)',.4),(r'^(MainBody\.002|RearBumper|FrontBumper_|Doors|Bonnet)',.55)],
  gentyre=r'\|Tyres$',tw=1.0,rim=.80,rules=[
  (r'\|CarBody','paint'),(r'^Plane\.002_0','plate'),(r'^Plane\.002','chrome'),(r'^HeadlightsCover','glass_clear'),(r'^(SideWindows|Windshield)_?0?\|','glass_dark'),(r'\|Windshields','glass_dark'),(r'\|HeadlightsDouble','lamp_head'),(r'^Headlights_0','lamp_case'),(r'\|Tumanka','lamp_head'),
  (r'\|RearLightsGlass','lamp_tail'),(r'\|RearLights$','lamp_tail'),(r'\|(FrontBumperTag|SideAirPasser)','gloss_black'),(r'\|SideAirThrough','accent'),(r'\|ExhaustPipe','chrome'),(r'\|DoorHandle','gloss_black'),(r'\|CoversAndParts','gloss_black'),
  (r'\|DiscHold','rim'),(r'\|DiscDecor','rim'),(r'\|Discs','rim_dark'),(r'\|Bolts','chrome'),(r'\|Brakes','caliper'),(r'\|','matte_black')],
  steer=r'^$',wheel=r'\|(DiscHold|DiscDecor|Discs|Bolts)$|@w',cal=r'\|Brakes')
CFG['akhal']=dict(orient=1,f='v3/e426a6.glb',L=4.62,ax='-Y',front='rear',key2=1,fillwin=dict(y=(-.75,.95),z=(.80,1.16),x=.50),
  under=[(r'^Object_9\|',r'\|paint',.02)],drop=r'^Object_(90|105|106|107|122|123|22|5|7)\|',dec=[(r'^Object_9\|',.4),(r'^Object_(18|19)\|',.30),(r'^Object_(101|47|61)\|',.025),(r'^Object_(16|41|55)\|',.06),(r'^Object_(96|43|57)\|',.42),(r'^Object_(15|40|54|97|44|58|99|46|60)\|',.4),(r'^Object_4\|',.95),(r'\|leather',.35),(r'^Object_(110|116|11)\|',.25),(r'^Object_(119|79|126|94|111)\|',.35),(r'^Object_2[05]\|',.7)],
  gentyre=r'\|tyre\.001$',tw=.98,rim=.79,rules=[
  (r'\|paint','paint'),(r'^Object_28\|','glass_clear'),(r'\|glass','glass'),(r'^Object_30\|','lamp_tail'),(r'^Object_24\|','lamp_head'),(r'\|emission','chrome_dark'),(r'\|chrome','chrome'),(r'^Object_12\|','chrome'),
  (r'^Object_(96|43|57)\|','rim'),(r'^Object_(101|47|61|100|48|62)\|','rim_dark'),(r'\|brake_disk','disc'),(r'^Object_(16|41|55|15|40|54)\|','caliper'),(r'\|leather','interior_tan'),(r'\|stich','caliper'),(r'\|metal','chrome_dark'),(r'\|black_gloss|^Object_(126|67|70|18|19|25|20)\|','gloss_black'),(r'\|','matte_black')],
  steer=r'^Object_(77|78|79|80)\|',wheel=r'^Object_(97|100|99|96|101|47|57|60|46|48|43|62|61|44|58)\||@w',cal=r'^Object_(14|15|16|39|40|41|55|54|53)\|')
CFG['meltem']=dict(f='flat/506c9a94.blend',L=4.55,ax='-Y',front='rear',key2=1,
  drop=r'^(Deckfl|hinge|screw|windshield_wiper_rot)',dec=[(r'^Basemesh \.0(3[2-9]|4\d|5[0-6]|6[0-5])\|',.22),(r'^Circle\|',.4),(r'^Circle\.001',.5),(r'^(hood\.001|lightblocker|black roof)',.3),(r'^(windscreen_w|rear plastic)',.5),(r'^windshield\.0(0[3-9]|1)',.35)],
  gentyre=r'SideWall',tw=.90,rim=.815,rules=[
  (r'^(Circle|rim_base).*\|wheels','rim'),(r'^(Circle|rim_base)','rim_dark'),(r'^(windshield|hood\.001|Basemesh \.066).*\|Car Paint','interior'),(r'^(Basemesh \.0(3[2-9]|4\d|5[0-6])|taillights emis).*\|emission','lamp_tail'),(r'\|emission','lamp_head'),
  (r'^Basemesh \.0(3[2-9]|4\d|5[0-6]|6[0-5]).*\|glass clear','chrome'),(r'\|Car Paint\.002','paint'),(r'\|Car Paint','gloss_black'),(r'\|red glass','glass_red'),(r'^trunk glass.*\|(Glass|glass|darker)','glass'),(r'^roof glass.*\|(glass|darker)','glass_dark'),(r'\|(darker glass|glass clear)$','glass'),
  (r'^(headlights glass|Basemesh \.0(58|69|75)).*\|glass','glass_clear'),(r'\|glass','glass'),(r'\|(chrome|aluminium|Carlight)','chrome'),(r'\|dark chrome','chrome_dark'),(r'\|Fabric$','interior_tan'),(r'\|Fabric','interior'),(r'\|Carbon','gloss_black'),(r'\|smooth plastic','gloss_black'),(r'\|','matte_black')],
  steer=r'^$',wheel=r'^(Circle|rim_base)|@w',cal=r'^$')
CFG['vulcan']=dict(f='flat/a86896.blend',L=4.74,ax='+Y',front='rear',key2=1,split=r'Wheel\.',drop=r'^(stub|bottom)\|',dec=[(r'^Muscle car body',.78),(r'^grid5',.35),(r'^light',.4)],
  gentyre=r'Wheel\..*\|Rubber',tw=1.0,rim=.70,rules=[
  (r'\|Car paint\.002','caliper'),(r'\|Car paint','paint'),(r'Wheel\..*\|Steel','rim'),(r'Wheel\..*\|','rim_dark'),(r'WheelBrake.*\|','caliper'),(r'\|(Emissionglass|Material\.002)','lamp_tail'),(r'\|Red car','glass_red'),(r'\|Carlight shingle chrome orange','lamp_signal'),(r'\|Carlight shingle chrome white','lamp_head'),
  (r'^light.*\|led','lamp_head'),(r'^light.*\|Material\.003','gloss_black'),(r'\|Material\.003','glass_dark'),(r'\|Glass','glass_clear'),(r'\|(Steel|led)','chrome'),(r'\|(Piano|Carbon)','gloss_black'),(r'\|','matte_black')],
  steer=r'^$',wheel=r'Muscle car-Wheel\.|@w',cal=r'WheelBrake')
which=sys.argv[sys.argv.index('--')+1:] or list(CFG)
for cid in which:
    C=CFG[cid]
    bpy.ops.wm.read_factory_settings(use_empty=True)
    if C['f'].endswith('.blend'): bpy.ops.wm.open_mainfile(filepath=RAW+C['f'],use_scripts=False,load_ui=False)
    else: bpy.ops.import_scene.gltf(filepath=(RAW+C['f']) if '/' in C['f'] else S+C['f']+'.glb')
    sc=bpy.context.scene
    if C.get('pre'): C['pre'](sc)
    # neutralise logo textures
    for im in bpy.data.images:
        if cid=='vesper' and im.name.startswith(('Image_3','Image_10')):
            n=im.size[0]*im.size[1]; v=0.0 if im.name.startswith('Image_3') else 0.013
            im.pixels.foreach_set(np.tile(np.array([v,v,v,1],dtype=np.float32),n)); im.update(); im.pack()
    obs=[o for o in sc.objects if o.type=='MESH']
    for o in obs:
        for i,m in enumerate(o.data.materials):
            if m is None: o.data.materials[i]=bpy.data.materials.get('none') or bpy.data.materials.new('none')
    if C.get('split'):
        for o in list(obs):
            if not re.search(C['split'],o.name): continue
            for x in bpy.context.selected_objects: x.select_set(False)
            o.select_set(True); bpy.context.view_layer.objects.active=o; b0=set(sc.objects)
            if o.data.users>1: o.data=o.data.copy()
            bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.select_all(action='SELECT'); bpy.ops.mesh.separate(type='MATERIAL'); bpy.ops.object.mode_set(mode='OBJECT')
            obs+=[x for x in sc.objects if x not in b0]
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
    for o in obs: o['m0']=','.join(m.name if m else '-' for m in o.data.materials)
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
        if not o.data.materials: key=o.name+'|'
        o['key']=(o.name+'|'+o['m0']) if C.get('key2') else key
    # kestrel lamp glass : split front/rear
    if cid=='kestrel' and 'lampglass' in canon:
        lg=canon['lampglass']; h=lg.copy(); h.name='lamp_head'; t=lg.copy(); t.name='lamp_tail'
        for o in obs:
            if lg.name in [m.name for m in o.data.materials]:
                o.data.materials.append(h); o.data.materials.append(t); n=len(o.data.materials)
                for p in o.data.polygons: p.material_index=n-2 if p.center.y>0 else n-1
    if C['f']=='0a20e49a':
        # delete body faces that lie under the clearcoat shell
        cc=[o for o in obs if o.name.startswith('clearcoat')][0]; bd=[o for o in obs if o.name.startswith('car_body')][0]
        from mathutils.kdtree import KDTree
        kd=KDTree(len(cc.data.polygons)); 
        for p in cc.data.polygons: kd.insert(p.center,p.index)
        kd.balance(); kill=[p.index for p in bd.data.polygons if kd.find(p.center)[2]<0.006 and abs(cc.data.polygons[kd.find(p.center)[1]].normal.dot(p.normal))>.9]
        bm=bmesh.new(); bm.from_mesh(bd.data); bm.faces.ensure_lookup_table(); bmesh.ops.delete(bm,geom=[bm.faces[i] for i in kill],context='FACES'); bm.to_mesh(bd.data); bm.free(); print('basilisk paint faces removed',len(kill),'of cc',len(cc.data.polygons))
    tot=sum(sum(len(p.vertices)-2 for p in o.data.polygons) for o in obs)
    def decimate(o,ratio):
        if ratio>=.98 or len(o.data.polygons)<40: return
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
    def box(o):
        q=np.empty(len(o.data.vertices)*3,np.float32); o.data.vertices.foreach_get('co',q); q=q.reshape(-1,3); return (q.min(0)+q.max(0))/2,q.max(0)-q.min(0)
    if os.environ.get('LIST'):
        for o in sorted(obs,key=lambda o:box(o)[0][1]):
            c,d=box(o); print('PART',o.name,'|',o.get('m0',''),[m.name for m in o.data.materials],len(o.data.polygons),[round(float(x),2) for x in c],[round(float(x),2) for x in d])
    if os.environ.get('LIST')=='2': continue
    for rxa,rxb,dist in C.get('under',[]):     # delete hidden faces that lie right under another skin
        from mathutils.bvhtree import BVHTree
        V=[];F=[]
        for o in obs:
            if re.search(rxb,o.name+'|'+o['m0']): b=len(V); V+=[v.co[:] for v in o.data.vertices]; F+=[[b+i for i in p.vertices] for p in o.data.polygons]
        T=BVHTree.FromPolygons(V,F)
        for o in obs:
            if re.search(rxa,o.name+'|'+o['m0']):
                n0=len(o.data.polygons); bm=bmesh.new(); bm.from_mesh(o.data); bmesh.ops.delete(bm,geom=[f for f in bm.faces if T.find_nearest(f.calc_center_median(),dist)[0] is not None],context='FACES'); bmesh.ops.delete(bm,geom=[v for v in bm.verts if not v.link_faces],context='VERTS'); bm.to_mesh(o.data); bm.free(); print('UNDER',o.name,n0,'->',len(o.data.polygons))
    if C.get('genuv'):   # source without texture coordinates: lay a smooth one over it so that tangents stay continuous
        for o in obs:
            if re.search(C.get('gentyre') or '$^',o.name+'|'+o['m0']): continue
            uv=o.data.uv_layers.active or o.data.uv_layers.new(name='UVMap'); q=np.empty(len(o.data.vertices)*3,np.float32); o.data.vertices.foreach_get('co',q); q=q.reshape(-1,3); lv=np.empty(len(o.data.loops),np.int32); o.data.loops.foreach_get('vertex_index',lv); q=q[lv]; uv.data.foreach_set('uv',np.stack([q[:,1]*.5+q[:,0]*.31,q[:,2]*.7+q[:,0]*.43],1).astype(np.float32).ravel())
    if C.get('orient'): orient.run([o for o in obs if not (C.get('twoside') and re.search(C['twoside'],o.name))])
    for rx,r in C.get('join',[]):
        L=[o for o in obs if re.search(rx,o.name+'|'+o['m0'])]
        if not L: print('JOIN none',rx); continue
        k=L[0]['key']; rest=L[1:]
        for x in bpy.context.selected_objects: x.select_set(False)
        for o in L: o.select_set(True)
        bpy.context.view_layer.objects.active=L[0]
        if rest: bpy.ops.object.join()
        for o in rest: obs.remove(o)
        o=L[0]; o['key']=k; n0=len(o.data.polygons); srcm=o.data.copy(); so=bpy.data.objects.new('src',srcm); sc.collection.objects.link(so)
        bm=bmesh.new(); bm.from_mesh(o.data); bmesh.ops.remove_doubles(bm,verts=bm.verts,dist=2e-5); bm.to_mesh(o.data); bm.free()
        d=o.modifiers.new('d','DECIMATE'); d.ratio=r; bpy.ops.object.modifier_apply(modifier='d')
        t=o.modifiers.new('t','DATA_TRANSFER'); t.object=so; t.use_loop_data=True; t.data_types_loops={'CUSTOM_NORMAL'}; t.loop_mapping='POLYINTERP_NEAREST'; bpy.ops.object.modifier_apply(modifier='t'); bpy.data.objects.remove(so); print('JOIN',rx,n0,'->',len(o.data.polygons))
    if C.get('fillwin'):
        from mathutils.bvhtree import BVHTree
        q=C['fillwin']; V=[];F=[]
        for o in obs:
            if re.search('glass_clear|lamp',' '.join(m.name for m in o.data.materials)): continue
            b=len(V); V+=[v.co[:] for v in o.data.vertices]; F+=[[b+i for i in p.vertices] for p in o.data.polygons]
        T=BVHTree.FromPolygons(V,F); NY,NZ=170,60; ys=np.linspace(q['y'][0],q['y'][1],NY); zs=np.linspace(q['z'][0],q['z'][1],NZ)
        for sx in(1,-1):
            X=np.zeros((NY,NZ)); 
            for a,y in enumerate(ys):
                for b,z in enumerate(zs):
                    h=T.ray_cast(Vector((sx*1.6,y,z)),Vector((-sx,0,0))); X[a,b]=h[0].x*sx if h[0] else -9
            op=X<q['x']; lab=np.zeros((NY,NZ),int); n=1
            for a in range(NY):
                for b in range(NZ):
                    if op[a,b] and lab[a,b]==0:
                        sk=[(a,b)]; lab[a,b]=n
                        while sk:
                            i,j=sk.pop()
                            for u,v in((i+1,j),(i-1,j),(i,j+1),(i,j-1)):
                                if 0<=u<NY and 0<=v<NZ and op[u,v] and lab[u,v]==0: lab[u,v]=n; sk.append((u,v))
                        n+=1
            # the window is the biggest hole that does not touch the top edge of the scan
            best=max([k for k in range(1,n)],key=lambda k:(lab==k).sum()*(0 if (lab[:,-1]==k).sum()>NY*.35 else 1)); hole=lab==best
            Y=X.copy(); Y[op]=np.median(X[~op]); kn=~op
            it=np.where(hole)
            for _ in range(1500):
                P=np.pad(Y,1,mode='edge'); A=(P[:-2,1:-1]+P[2:,1:-1]+P[1:-1,:-2]+P[1:-1,2:])/4; Y[hole]=A[hole]
            hp=np.pad(hole,1); g=np.any([hp[1+u:NY+1+u,1+v:NZ+1+v] for u in(-1,0,1) for v in(-1,0,1)],axis=0); g&=(X>-5)|hole; vi=-np.ones((NY,NZ),int); vs=[];fs=[]
            for a in range(NY):
                for b in range(NZ):
                    if g[a,b]: vi[a,b]=len(vs); vs.append((sx*(Y[a,b]-.006),ys[a],zs[b]))
            for a in range(NY-1):
                for b in range(NZ-1):
                    f=[vi[a,b],vi[a+1,b],vi[a+1,b+1],vi[a,b+1]]
                    if min(f)>=0: fs.append(f if sx>0 else f[::-1])
            me=bpy.data.meshes.new('sideglass'); me.from_pydata(vs,[],fs); me.update()
            for p in me.polygons: p.use_smooth=True
            o=bpy.data.objects.new('sideglass',me); sc.collection.objects.link(o); me.materials.append(cmat('glass',None,'')); o['key']='sideglass|glass'; o['m0']='glass'
            me.update(); av=sum(p.normal.x*sx for p in me.polygons)/max(1,len(me.polygons))
            if av<0: me.flip_normals()
            dd=o.modifiers.new('d','DECIMATE'); dd.ratio=.25; bpy.context.view_layer.objects.active=o; bpy.ops.object.modifier_apply(modifier='d'); obs.append(o); print('WINDOW',cid,sx,'cells',int(hole.sum()),'faces',len(o.data.polygons),'y',float(ys[it[0].min()]),float(ys[it[0].max()]),'z',float(zs[it[1].min()]),float(zs[it[1].max()]))
    if C.get('wfun'):
        for o in obs: k=C['wfun'](o.name,*box(o),o); o['key']=o['key']+('|@'+k if k else '')
    if C.get('gentyre'):
        T=[o for o in obs if re.search(C['gentyre'],o.name+'|'+o['key'])]; tm=bpy.data.materials.new('tyre_g'); tm.use_nodes=True; canon['tyre_g']=tm
        Q=np.concatenate([np.array([v.co[:] for v in o.data.vertices]) for o in T])
        for sx in(-1,1):
            for sy in(1,-1):
                q=Q[(Q[:,0]*sx>0)&(Q[:,1]*sy>0)]; lo,hi=q.min(0),q.max(0); c=(lo+hi)/2; ro=float((hi[2]-lo[2])/2)*C.get('tk',1.0); ws=float(hi[0]-lo[0])*C.get('tw',1.0)
                ri=C.get('rim',0.0)*ro or .74*ro
                n=tyremod.make('gty',ro,ri,ws,tm,72,sx>0); n.data.transform(Matrix.Translation(Vector([float(x) for x in c]))); n['key']='gty|tyre_g|@w'; obs.append(n); print('TYRE',cid,sx,sy,'ro %.3f ri %.3f w %.3f'%(ro,ri,ws),[round(float(x),3) for x in c])
        for o in T: obs.remove(o); bpy.data.objects.remove(o)
    W=[o for o in obs if re.search(C['wheel'],o['key'])]; cal=[o for o in (obs if C.get('wfun') or C.get('key2') else W) if C['cal']!='^$' and re.search(C['cal'],o['key'])]; W=[o for o in W if o not in cal]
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
    for o in allo:
        col=np.empty(len(o.data.vertices)*4,np.float32); o.data.color_attributes[0].data.foreach_get('color',col); col=col.reshape(-1,4)[:,0]; A={}
        for p in o.data.polygons: A.setdefault(o.data.materials[p.material_index].name,[]).append(col[p.vertices[0]])
        print('AO',cid,o.name,{k:round(float(np.mean(v)),2) for k,v in A.items()})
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
    for o in out:
        if any(len(p.vertices)>4 for p in o.data.polygons):
            bm=bmesh.new(); bm.from_mesh(o.data); bmesh.ops.triangulate(bm,faces=[f for f in bm.faces if len(f.verts)>4]); bm.to_mesh(o.data); bm.free()
        if not o.data.uv_layers: o.data.uv_layers.new(name='UVMap')
        cn={}
        for p in o.data.polygons: k=o.data.materials[p.material_index].name if o.data.materials else '-'; cn[k]=cn.get(k,0)+len(p.vertices)-2
        print('TRIS',cid,o.name,dict(sorted(cn.items(),key=lambda x:-x[1])))
    for o in out: o.select_set(True); ft+=sum(len(p.vertices)-2 for p in o.data.polygons)
    meta['tris']=ft; json.dump(meta,open(OUT+cid+'.json','w'),indent=1)
    bpy.ops.export_scene.gltf(filepath=OUT+cid+'.glb',use_selection=True,export_format='GLB',export_vertex_color='ACTIVE',export_all_vertex_colors=False,export_animations=False,export_tangents=True,export_image_format='AUTO')
    # blurred rim: render outer side of wheel without tyre
    for o in list(sc.objects):
        if o is not wr: o.hide_render=True
    tyrem={'tyre_g','tyre','tyreside','tyretread','tyre_t'}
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
