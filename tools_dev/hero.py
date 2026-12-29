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
CFG['falcone_old']=CFG.pop('falcone')
def kit(sc):
    def mat(n): return bpy.data.materials.get("x_"+n) or bpy.data.materials.new("x_"+n)
    def add(name,vs,fs,m,smooth=True):
        me=bpy.data.meshes.new(name); me.from_pydata([tuple(float(c) for c in v) for v in vs],[],fs); me.update(); me.materials.append(mat(m))
        for p in me.polygons: p.use_smooth=smooth
        o=bpy.data.objects.new(name,me); sc.collection.objects.link(o)
        bm=bmesh.new(); bm.from_mesh(me); bmesh.ops.recalc_face_normals(bm,faces=bm.faces); bm.to_mesh(me); bm.free(); return o
    def grid(name,rows,m,closed=False):
        n=len(rows[0]); vs=[p for r in rows for p in r]; fs=[]
        for i in range(len(rows)-1):
            for j in range(n if closed else n-1): a=i*n+j; b=i*n+(j+1)%n; fs.append((a,b,b+n,a+n))
        return add(name,vs,fs,m)
    def tube(name,pts,r,m,close=True,k=8):
        P=[Vector(p) for p in pts]; N=len(P); rows=[]
        for i,p in enumerate(P):
            t=((P[(i+1)%N] if close or i<N-1 else p)-(P[i-1] if close or i>0 else p)).normalized(); u=t.cross(Vector((.13,.98,.11))).normalized(); w=t.cross(u); rows.append([p+u*math.cos(a)*r+w*math.sin(a)*r for a in [2*math.pi*j/k for j in range(k)]])
        if close: rows.append(rows[0])
        return grid(name,rows,m,True)
    from mathutils.bvhtree import BVHTree
    dg=bpy.context.evaluated_depsgraph_get()
    def bvh(names):
        V=[];F=[]
        for n in names:
            o=sc.objects[n]; b=len(V); V+=[o.matrix_world@v.co for v in o.data.vertices]; F+=[[b+i for i in p.vertices] for p in o.data.polygons]
        return BVHTree.FromPolygons(V,F)
    def box(name,x0,x1,y0,y1,z0,z1,m,b=.05,rx=0.0):
        bm=bmesh.new(); bmesh.ops.create_cube(bm,size=1); bmesh.ops.scale(bm,vec=(x1-x0,y1-y0,z1-z0),verts=bm.verts); bmesh.ops.bevel(bm,geom=bm.edges[:],offset=b,segments=3,profile=.6,affect='EDGES'); me=bpy.data.meshes.new(name); bmesh.ops.rotate(bm,verts=bm.verts,cent=(0,0,0),matrix=Matrix.Rotation(rx,3,'X')); bmesh.ops.translate(bm,verts=bm.verts,vec=((x0+x1)/2,(y0+y1)/2,(z0+z1)/2)); bm.to_mesh(me); bm.free(); me.materials.append(mat(m)); 
        for p in me.polygons: p.use_smooth=True
        o=bpy.data.objects.new(name,me); sc.collection.objects.link(o); return o
    def joinc(groups):
        for G in groups:
            L=[sc.objects['Object_%d'%i] for i in G]
            for x in bpy.context.selected_objects: x.select_set(False)
            for o in L: o.select_set(True)
            bpy.context.view_layer.objects.active=L[0]; bpy.ops.object.join()
    return mat,add,grid,tube,box,bvh,joinc
def pre_falcone(sc):
    """cabin, tail-lamp light guides and number plate for the coupe (the source has seats only); raw units, nose at -Y"""
    mat,add,grid,tube,box,bvh,joinc=kit(sc)
    # the source is cut into chunks of 32766 faces: put them back together first, otherwise the seams open up when the mesh is reduced
    joinc(((20,21),(31,32),(34,35),(16,17,18),(6,7,8),(10,11,12),tuple(range(83,90)),(91,92,93),(127,128),tuple(range(146,157)),(162,163)))
    import numpy as np
    # dashboard: smooth section swept across the cabin, hood over the instruments
    S=20; sec=[(-2.02,2.46),(-1.55,2.56),(-1.05,2.60),(-.78,2.58),(-.66,2.48),(-.72,2.30),(-.80,2.10),(-.72,1.98),(-.74,1.80),(-.98,1.62),(-1.12,1.25),(-1.25,.62)]
    rows=[]
    for i in range(49):
        x=-2.5+5.0*i/48; h=.20*math.exp(-((x-1.3)/.52)**4); bow=.16*(abs(x)/2.5)**2; r=[]
        for j,(y,z) in enumerate(sec): k={2:.5,3:1.,4:.95,5:.25}.get(j,0); r.append((x,y-bow+(.10 if j in(3,4) else 0)*(h/.2),z+h*k-.05*(abs(x)/2.5)**3))
        rows.append(r)
    d=grid('DashMain',rows,'interior'); m=d.modifiers.new('s','SUBSURF'); m.levels=1; bpy.context.view_layer.objects.active=d; bpy.ops.object.modifier_apply(modifier='s')
    box('CabinFloor',-2.45,2.45,-1.9,3.1,.52,.64,'interior',.02); box('Console',-.40,.40,-1.05,2.5,.6,1.42,'interior',.09); box('ConsoleTop',-.33,.33,-.60,1.0,1.38,1.46,'gloss_black',.03); box('Shifter',-.075,.075,-.05,.12,1.44,1.66,'chrome',.035); box('ArmRest',-.30,.30,1.15,2.3,1.38,1.56,'interior_accent',.07)
    box('Screen',-.62,.62,-.70,-.64,2.02,2.52,'gloss_black',.02,math.radians(-14)); box('ScreenGlow',-.57,.57,-.655,-.63,2.06,2.48,'lamp_dash',.004,math.radians(-14)); box('Cluster',.86,1.74,-.80,-.74,2.30,2.64,'lamp_dash',.004,math.radians(-14))
    for i,x in enumerate((-2.05,-.82,.82,2.05)): tube('Vent%d'%i,[(x+.17*math.cos(a),-.70-.02*abs(x),2.36+.105*math.sin(a)) for a in [2*math.pi*k/28 for k in range(28)]],.018,'chrome')
    # steering wheel, flat bottomed
    c=Vector((1.3,-.02,2.13)); R=Matrix.Rotation(math.radians(-24),3,'X'); ring=[]
    for k in range(56):
        a=2*math.pi*k/56; x=.60*math.cos(a); z=max(.60*math.sin(a),-.47); ring.append(c+R@Vector((x,0,z)))
    tube('SWheel',ring,.052,'interior',True,10)
    for a in(0.05,math.pi-.05): tube('SWheelSpoke%d'%int(a),[c+R@Vector((t*math.cos(a),.02-.05*(t<.2),t*math.sin(a))) for t in(.10,.25,.42,.59)],.040,'chrome_dark',False)
    tube('SWheelSpoke9',[c+R@Vector((0,.02,-t)) for t in(.08,.25,.47)],.040,'chrome_dark',False)
    hub=[]
    for r,y in((.001,.06),(.13,.055),(.17,.0),(.13,-.06)): hub.append([c+R@Vector((r*math.cos(a),y*1.0,r*math.sin(a))) for a in [2*math.pi*k/24 for k in range(24)]])
    grid('SWheelHub',hub,'interior',True); tube('Column',[c+R@Vector((0,-.05,0)),c+R@Vector((0,-.55,-.05))],.10,'interior',False)
    # tail lamps: three nested light guides inside the lens outline
    o=sc.objects['Object_138']; bm=bmesh.new(); bm.from_mesh(o.data); bm.transform(o.matrix_world); bmesh.ops.remove_doubles(bm,verts=bm.verts,dist=1e-4); be=[e for e in bm.edges if e.is_boundary]; print('TAIL boundary',len(be),'faces',len(bm.faces))
    T=bvh(['Object_138'])
    nxt={}
    for e in be:
        for a,b in((0,1),(1,0)): nxt.setdefault(e.verts[a],[]).append(e.verts[b])
    left=set(nxt); nl=0
    while left:
        st=next(iter(left)); loop=[st]; prev=None; cur=st
        while True:
            q=[v for v in nxt[cur] if v is not prev]
            if not q: break
            prev,cur=cur,q[0]
            if cur is st or len(loop)>400: break
            loop.append(cur)
        left-=set(loop); LL=[v.co.copy() for v in loop]; LL.append(LL[0]); peri=sum((LL[k+1]-LL[k]).length for k in range(len(loop))); c0=sum(LL[:-1],Vector())/len(loop); dm=[max(p[k] for p in LL)-min(p[k] for p in LL) for k in range(3)]
        print('TAIL loop',nl,len(loop),'c',[round(v,2) for v in c0],'dims',[round(v,2) for v in dm]); nl+=1
        if dm[0]<.3: continue
        N=96; Q=[]; acc=0; tgt=0
        for i in range(len(LL)-1):
            seg=(LL[i+1]-LL[i]).length
            while tgt<=acc+seg+1e-9 and len(Q)<N: Q.append(LL[i].lerp(LL[i+1],(tgt-acc)/max(seg,1e-9))); tgt+=peri/N
            acc+=seg
        ctr=Vector([(max(p[k] for p in Q)+min(p[k] for p in Q))/2 for k in range(3)])
        for j,(k,r) in enumerate(((.86,.030),(.60,.024),(.32,.018))):
            pts=[]
            for p in Q: h=T.find_nearest(ctr+(p-ctr)*k)[0]; pts.append(h+Vector((0,-.07,0)))
            tube('TailGuide%d_%d'%(nl,j),pts,r,'lamp_tail')
    bm.free()
    # number plate on the tail panel
    B=bvh(['Object_67','Object_47']); vs=[];fs=[]; n=9
    for i in range(n):
        for jz in(0,1):
            x=-.87+1.74*i/(n-1); z=2.30+.385*jz; h=B.ray_cast(Vector((x,12,z)),Vector((0,-1,0))); vs.append((x,h[0].y if h[0] else 7.4,z))
    ym=max(v[1] for v in vs if v[2]<2.4),max(v[1] for v in vs if v[2]>2.4); print('PLATE y',ym)
    y0,y1=ym[0]+.03,ym[1]+.03; pq=add('PlateQuad',[(-.87,y0,2.30),(.87,y0,2.30),(.87,y1,2.685),(-.87,y1,2.685)],[(3,2,1,0)],'plate_q',False); pq.data.update(); (pq.data.flip_normals() if pq.data.polygons[0].normal.y<0 else None); f=.045
    tube('PlateFrame',[(-.87-f,y0,2.30-f),(.87+f,y0,2.30-f),(.87+f,y1,2.685+f),(-.87-f,y1,2.685+f)],.03,'gloss_black',True,6)
    # the wheel-arch liner of the source comes up through the bonnet: push it below
    H=bvh(['Object_41','Object_34','Object_20']); o=sc.objects['Object_69']; inv=o.matrix_world.inverted(); n=0
    for v in o.data.vertices:
        p=o.matrix_world@v.co; h=H.ray_cast(Vector((p.x,p.y,9)),Vector((0,0,-1)))[0]
        if h and p.z>h.z-.10 and abs(p.x)<2.9: p.z=h.z-.10; v.co=inv@p; n+=1
    print('LINER lowered',n)
    # head lining and the inside of the rear window
    vs=[];fs=[]
    for nm,ok in(('Object_20',lambda q,nn: nn.z>.55 and q.z>3.25 and abs(q.x)<2.2 and -.4<q.y<4.4),('Object_53',lambda q,nn: True),('Object_41',lambda q,nn: False)):
        o=sc.objects[nm]; M=o.matrix_world; W=[M@v.co for v in o.data.vertices]; R3=M.to_3x3(); mp={}
        for p in o.data.polygons:
            nn=(R3@p.normal).normalized(); q=M@p.center
            if nn.z<0: nn=-nn
            if not ok(q,nn): continue
            L=[]
            for i in p.vertices:
                if i not in mp: mp[i]=len(vs); vs.append(W[i]+Vector((0,-.02,-.09)))
                L.append(mp[i])
            e1=W[p.vertices[1]]-W[p.vertices[0]]; e2=W[p.vertices[2]]-W[p.vertices[0]]; fs.append(L[::-1] if e1.cross(e2).z>0 else L)
    me=bpy.data.meshes.new('HeadLining'); me.from_pydata([v[:] for v in vs],[],fs); me.update(); me.materials.append(mat('interior')); o=bpy.data.objects.new('HeadLining',me); sc.collection.objects.link(o); print('LINING',len(fs))
    box('Bulkhead',-2.35,2.35,3.0,3.12,.55,2.95,'interior',.03)
def pre_toygar(sc):
    mat,add,grid,tube,box,bvh,joinc=kit(sc)
    ob=lambda a,b:[i for i in range(a,b+1) if sc.objects.get('Object_%d'%i)]
    for i in list(range(109,175)):
        o=sc.objects.get('Object_%d'%i)
        if o and o.type=='MESH': bpy.data.objects.remove(o)
    joinc((ob(4,6),ob(22,26),ob(32,33),ob(45,46),ob(78,79),ob(91,92),ob(175,195),ob(197,221)))
    B=bvh(['Object_4','Object_37','Object_14']); W=.80; H=.355; zc=1.98; y=[]
    for z in(zc-H/2,zc+H/2): y.append(max((B.ray_cast(Vector((x*W/3,14,z)),Vector((0,-1,0)))[0] or Vector((0,5,0))).y for x in range(-3,4)))
    m=0
    for x in range(-6,7):
        for k in range(9):
            z=zc-H/2+H*k/8; h=B.ray_cast(Vector((x*W/6,14,z)),Vector((0,-1,0)))[0]
            if h: m=max(m,h.y-(y[0]+(y[1]-y[0])*k/8))
    print('PLATE y',y,'bulge',m); y0,y1=y[0]+m+.02,y[1]+m+.02; pq=add('PlateQuad',[(-W,y0,zc-H/2),(W,y0,zc-H/2),(W,y1,zc+H/2),(-W,y1,zc+H/2)],[(3,2,1,0)],'plate_q',False); pq.data.update(); (pq.data.flip_normals() if pq.data.polygons[0].normal.y<0 else None); f=.035
    tube('PlateFrame',[(-W-f,y0,zc-H/2-f),(W+f,y0,zc-H/2-f),(W+f,y1,zc+H/2+f),(-W-f,y1,zc+H/2+f)],.024,'gloss_black',True,6)
    for sx in(-1,1):   # round twin tailpipes in the diffuser
        for x in(1.40,1.80):
            c=lambda r,y:[(sx*x+r*math.cos(a),y,.93+r*math.sin(a)) for a in [2*math.pi*k/36 for k in range(36)]]
            grid('Pipe%d%d'%(sx>0,int(x*10)),[c(.165,5.75),c(.165,6.27),c(.172,6.30),c(.165,6.32),c(.150,6.30),c(.146,6.20)],'chrome',True); grid('PipeIn%d%d'%(sx>0,int(x*10)),[c(.147,6.25),c(.145,5.8),c(.002,5.79)],'void',True)
    # brakes: ventilated disc with a dark bell and a six-pot caliper block (the source wheels are empty)
    for sx in(-1,1):
        for nm,cy,cz,R in(('F',-4.125,1.05,.66),('R',3.915,1.075,.64)):
            x0=2.50*sx; ring=lambda r,dx:[(x0+dx*sx,cy+r*math.cos(a),cz+r*math.sin(a)) for a in [2*math.pi*k/64 for k in range(64)]]
            grid('BrDisc%s%d'%(nm,sx>0),[ring(R*.60,.05),ring(R*.985,.05),ring(R,.035),ring(R,-.035),ring(R*.985,-.05),ring(R*.60,-.05)],'disc',True)
            grid('BrBell%s%d'%(nm,sx>0),[ring(.02,.13),ring(R*.42,.13),ring(R*.47,.115),ring(R*.52,.05),ring(R*.62,.045)],'matte_black',True)
            rows=[]; A0=math.radians(20 if nm=='F' else 200)
            for k in range(15):
                t=k/14; a=A0+(t-.5)*1.05; e=min(1,min(t,1-t)*9)**.5; ri,ro=R*(.70-.02*e),R*(.88+.24*e); w=.075+.085*e
                rows.append([(x0+dx*sx,cy+r*math.cos(a),cz+r*math.sin(a)) for dx,r in((w,ri),(w,(ri+ro)/2),(w*.92,ro*.965),(w*.6,ro),(-w*.6,ro),(-w,ro*.95),(-w,ri))])
            rows=[[tuple(sum(p[i] for p in rows[0])/7 for i in range(3))]*7]+rows+[[tuple(sum(p[i] for p in rows[-1])/7 for i in range(3))]*7]
            grid('BrCal%s%d'%(nm,sx>0),rows,'caliper',True)
def smooth_all(obs,ang):
    for o in obs:
        for x in bpy.context.selected_objects: x.select_set(False)
        o.select_set(True); bpy.context.view_layer.objects.active=o
        if o.data.has_custom_normals: bpy.ops.mesh.customdata_custom_splitnormals_clear()
        bm=bmesh.new(); bm.from_mesh(o.data); bmesh.ops.remove_doubles(bm,verts=bm.verts,dist=1e-5); bm.normal_update()
        # inner walls that grow out of the skin (three faces on one edge): cut them loose, so that their shadow does not bleed onto the outside
        T=[e for e in bm.edges if len(e.link_faces)>2]; skin=set(); wall=set()
        for e in T:
            L=list(e.link_faces); best=None
            for a in range(len(L)):
                for b in range(a+1,len(L)):
                    d=abs(L[a].normal.dot(L[b].normal))
                    if best is None or d>best[0]: best=(d,L[a],L[b])
            skin.update(best[1:]); wall.update(f for f in L if f not in best[1:])
        wall-=skin
        if wall:
            TS=set(T); st=list(wall); reg=set(wall)
            while st:
                f=st.pop()
                for e in f.edges:
                    if e in TS: continue
                    for g in e.link_faces:
                        if g not in reg and g not in skin and abs(g.normal.dot(f.normal))>.5: reg.add(g); st.append(g)
            if len(reg)<len(bm.faces)*.6: bmesh.ops.split(bm,geom=list(reg)); print('WALL',o.name,len(T),len(reg),'of',len(bm.faces))
        bm.to_mesh(o.data); bm.free()
        bpy.ops.object.shade_smooth_by_angle(angle=math.radians(ang))
CFG['falcone']=dict(genuv=1,orient=1,twoside=r'^Object_(121|123|125|127|128|130|132|134|142|144)$|^(Tail|Plate|SWheel|Vent|Dash|HeadLining)',f='new/8626d3.glb',L=4.56,sx=.945,ax='-Y',front='own',key2=1,pre=pre_falcone,smooth=38,aofix=[(.46,.64,.55)],
  drop=r'^Object_(4|95|167|79|158|159|160|117|119)\|',
  dec=[(r'^Object_(16|17|18)\|',.10),(r'^Object_(6|7|8|10|11|12)\|',.10),(r'^Object_14\|',.25),(r'^Object_(8[3-9])\|',.10),(r'^Object_9[123]\|',.30),(r'^Object_1(4[6-9]|5[0-6])\|',.13),(r'^Object_12[78]\|',.35),(r'^Object_142\|',.4),(r'^Object_(101|115)\|',.35),(r'^Object_99\|',.5),(r'^Object_59\|',.6),(r'^Object_(20|31|34)\|',.58),(r'^Object_(49|47)\|',.62),(r'^Object_69\|',.5),(r'^Object_(65|105|136|140|71)\|',.6),(r'^DashMain',.7),(r'^HeadLining',.12)],
  gentyre=r'^Object_(162|163|165)\|',tw=.93,rim=.815,rules=[
  (r'^Object_(20|21|23|31|32|34|35|37|41|47|49|67)\|','paint'),(r'^Object_(45|51|25|27)\|','glass'),(r'^Object_53\|','glass_dark'),(r'^Object_77\|','gloss_black'),(r'^Object_57\|','mirror'),
  (r'^Object_12[78]\||\|x_lamp_dash','lamp_head'),(r'^TailGuide','lamp_tail'),(r'^Object_121\|','lamp_case'),(r'^Object_138\|','glass_red'),(r'^Object_(125|134)\|','glass_clear'),(r'^Object_123\|','chrome_dark'),(r'^Object_(142|144|132)\|','chrome'),
  (r'\|x_plate_q','plate'),(r'^Object_61\|','gloss_black'),(r'^Object_(55|73|75)\|','chrome'),(r'^Object_(29|39|43|130|136|140|65|71|103|105)\|','gloss_black'),
  (r'^Object_(6|7|8)\|','gloss_black'),(r'^Object_(10|11|12)\|','interior_accent'),(r'^Object_(14|16|17|18)\|','interior'),(r'^Object_8[3-9]\|','disc'),(r'^Object_9[123]\|','caliper'),(r'^Object_97\|','chrome'),(r'^Object_1(4[6-9]|5[0-6])\|','rim'),
  (r'\|x_interior_accent','interior_accent'),(r'\|x_interior','interior'),(r'\|x_gloss_black','gloss_black'),(r'\|x_chrome_dark','chrome_dark'),(r'\|x_chrome','chrome'),(r'\|','matte_black')],
  steer=r'^SWheel',wheel=r'^Object_(8[3-9]|1(4[6-9]|5[0-6]))\||@w',cal=r'^Object_(91|92|93|97)\|')
CFG['toygar']=dict(genuv=1,orient=1,f='new/b5d587.glb',L=4.62,sx=.87,ax='-Y',front='own',key2=1,pre=pre_toygar,smooth=38,
  twoside=r'^Object_(39|41|43|45|66|74|78|81|83|85|87|89|94|96|98|100|102|104)$|^Plate|^Pipe',drop=r'^(Object_(76|60)|Plane)\|',
  dec=[(r'^Object_4\|',.55),(r'^Object_22\|',.30),(r'^Object_32\|',.55),(r'^Object_12\|',.12),(r'^Object_(35|37)\|',.6),(r'^Object_78\|',.18),(r'^Object_(8|10|45)\|',.10),(r'^Object_91\|',.30),(r'^Object_68\|',.25),(r'^Object_(41|87|96|83|39|98|104|74)\|',.35),(r'^Object_(175|197)\|',.012),(r'^Object_106\|',.8),(r'^Object_(52|20|16)\|',.5)],
  gentyre=r'^Object_108\|',tw=.95,rim=.80,rules=[
  (r'^Object_(4|22|28|32|35|37|70)\|','paint'),(r'^Object_(30|48|56)\|','glass_dark'),(r'^Object_54\|','lamp_tail'),(r'^Object_62\|','mirror'),(r'^Object_(41|87|74)\|','glass_clear'),(r'^Object_(100|89)\|','lamp_head'),(r'^Object_43\|','lamp_signal'),(r'^Object_(78|85|96|104)\|','chrome'),
  (r'\|x_void','void'),(r'^Pipe','chrome'),(r'\|x_disc','disc'),(r'\|x_caliper','caliper'),(r'\|x_plate_q','plate'),(r'^Object_58\|','chrome_dark'),(r'^Object_(20|12|16|18|39|45|50|52|64|66|72|81|83|91|94|98|102)\|','gloss_black'),(r'^Object_(106|223)\|','rim'),(r'^Object_(175|197|227|229|231)\|','rim_dark'),(r'^Object_225\|','chrome'),(r'\|x_gloss_black','gloss_black'),(r'\|','matte_black')],
  steer=r'^$',wheel=r'^Object_(106|223|175|197|225|227|229|231)\||^Br(Disc|Bell)|@w',cal=r'^BrCal')
def pre_solaris(sc):
    """endurance-racer body (lmp.py) gets wheels: rim, disc and caliper of the coupe, new tyres"""
    mat,add,grid,tube,box,bvh,joinc=kit(sc)
    b0=set(sc.objects); bpy.ops.import_scene.gltf(filepath='/home/claude/build/hero/falcone.glb'); new=[o for o in sc.objects if o not in b0]; src={o.name.split('.')[0]:o for o in new if o.type=='MESH'}
    for o in list(new):
        if o.type!='MESH' or not re.match(r'(wheel_r|cal_r)$',o.name.split('.')[0]): bpy.data.objects.remove(o)
    W=src['wheel_r']; Cq=src['cal_r']
    bm=bmesh.new(); bm.from_mesh(W.data); ti=[i for i,m in enumerate(W.data.materials) if m.name.startswith('tyre')]; bmesh.ops.delete(bm,geom=[f for f in bm.faces if f.material_index in ti],context='FACES'); bmesh.ops.delete(bm,geom=[v for v in bm.verts if not v.link_faces],context='VERTS'); bm.to_mesh(W.data); bm.free()
    for ob in(W,Cq):
        ob.data.transform(ob.matrix_world); ob.matrix_world=Matrix.Identity(4); ob.parent=None
        for i,m in enumerate(ob.data.materials): ob.data.materials[i]=mat(re.sub(r'\.\d+$','',m.name))
    for k,(cx,cy,cz,r,w) in dict(FL=(-.835,-1.32,.243,.298,.28),FR=(.835,-1.32,.243,.298,.28),RL=(-.815,1.39,.267,.322,.34),RR=(.815,1.39,.267,.322,.34)).items():
        q=r/.3615; sg=1 if k[1]=='L' else -1    # raw nose is at -Y, the finished car is turned by half a circle: left and right swap
        for ob,nm in((W,'LW_'),(Cq,'LC_')):
            c=ob.copy(); c.data=ob.data.copy(); c.name=nm+k; sc.collection.objects.link(c); S=Matrix.Diagonal((w/.234*.93*(-1 if k[1]=='R' else 1),q,q,1)); c.data.transform(S)
            if S.determinant()<0: c.data.flip_normals()
            c.data.transform(Matrix.Translation((cx,cy,cz)))
        bpy.ops.mesh.primitive_cylinder_add(vertices=48,radius=r,depth=w,location=(cx,cy,cz),rotation=(0,math.pi/2,0)); t=bpy.context.object; t.name='TyreRef_'+k; t.data.materials.append(mat('tyre_ref'))
    for o in(W,Cq): bpy.data.objects.remove(o)
CFG['solaris_old']=CFG.pop('solaris')
CFG['solaris']=dict(genuv=1,f='new/lmp.glb',L=4.74,sx=.935,ax='-Y',front='own',key2=1,pre=pre_solaris,smooth=30,smoothonly=r'^(L_|HeadCase)',
  fq=r'^L_(paint|gloss)',dec=[(r'^L_paint',.60),(r'^L_gloss_black',.55),(r'^L_matte_black',.16),(r'^L_lamp_head',.5)],gentyre=r'^TyreRef',tw=1.0,rim=.80,rules=[(r'\|x_(\w+)','=')],steer=r'^$',wheel=r'^LW_|@w',cal=r'^LC_')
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
def pre_samum(sc):
    """one clean shell: the canopy pieces become tinted glass, small decals go"""
    for o in list(sc.objects):
        if o.type=='MESH' and len(o.data.polygons)<12: bpy.data.objects.remove(o)
def pre_alabay(sc):
    for o in sc.objects:
        if o.type=='MESH': o.data.transform(o.matrix_world) if False else None
    for o in list(sc.objects):
        if o.type=='MESH' and o.data.materials and re.search('Tire_|Material.02[78]$|Material.028',o.data.materials[0].name) and not re.match(r'Object_(43|46|49|52)',o.name): bpy.data.objects.remove(o)
    for o in sorted([o for o in sc.objects if o.type=='MESH'],key=lambda o:-len(o.data.polygons))[:14]: print('BIG',o.name,len(o.data.polygons),o.data.materials[0].name)
    r=[o for o in sc.objects if o.parent is None]
    for o in r: o.matrix_world=Matrix.Scale(1.13,4,Vector((0,0,1)))@o.matrix_world
    bpy.context.view_layer.update()
CFG['samum']=dict(genuv=1,orient=1,f='new/2b4231d8.glb',L=4.98,sx=.94,ax='-Y',front='own',key2=1,pre=pre_samum,smooth=32,smoothonly=r'^(Body1__0|Body4(30|25|23|26|27|22)|Body64|Body202|Body3(90|25|66)|Body(47|52)_)',
  drop=r'Paint_-_Enamel_Glossy_(Red|White)|Enamel Glossy \((White|Red)|^Body309__0|^(Body\d+_Steel)|Rubber - Bumpy \(1\)|^Body438',dec=[(r'^Body(209|8|92|6)_',.45),(r'Carbon Fiber',.12),(r'Nickel',.12),(r'^Body(390|366|325|47|52)_',.45),(r'Enamel|LCD|Glass \(Clear\)_0',.30),(r'^Body1__0',.75)],
  gentyre=r'Rubber - Bumpy_0(\.\d+)?\|Rubber_-_Bumpy$',tw=1.0,rim=.765,rules=[
  (r'^Body1__0','paint'),(r'^Body(430|425|423)__0|^Body64_','glass_dark'),(r'^Body(426|427|422|202)_','gloss_black'),(r'^Body(47|52|390|366)__0','paint'),(r'^Body(325|439|203)__0','gloss_black'),
  (r'Glass.*\(Clear\)_0|Glass_Clear$','glass_clear'),(r'LCD \(1\)|LCD_1','lamp_tail'),(r'LCD','lamp_head'),(r'Metallic','paint'),(r'Carbon','gloss_black'),(r'Enamel','gloss_black'),(r'Anodized','accent'),
  (r'^Body(209|8)__0','rim'),(r'^Body(92|6)__0','rim_dark'),(r'Nickel','chrome'),(r'Rubber','matte_black'),(r'Powder','matte_black'),(r'\|Body92__0','gloss_black'),(r'\|','matte_black')],
  steer=r'^$',wheel=r'^Body(209|8|92|6)_|@w',cal=r'^$')
CFG['alabay']=dict(genuv=1,orient=1,f='new/fa5b5c4f.glb',L=5.12,ax='-Y',front='own',key2=1,smooth=34,
  dec=[(r'_rim_mesh',.42),(r'^seat_|buckle',.22),(r'suspension|motor',.35),(r'^(air_filter|exhaust|accelerator|break|clutch|staring)',.45),(r'interior|gasket',.45)],
  gentyre=r'_tire_mesh',tw=1.0,tk=1.0,rim=.70,at=0,td=.0145,tp=.068,rules=[
  (r'^(car_body|.*door_exterior)','paint'),(r'window|windshield','glass'),(r'^glass_top','gloss_black'),(r'_rim_mesh','rim_dark'),(r'^light_00[12]_|Material\.005','lamp_tail'),(r'Material\.003','lamp_head'),(r'^light_','gloss_black'),(r'^(left|right)_glass_mesh','mirror'),
  (r'\|Fabric','interior_tan'),(r'Leather|Carpet|^seat|buckle|button|staring|^(accelerator|break|clutch)','interior'),(r'^spare_wheel_mesh','gloss_black'),(r'^(exhaust|front_susp|rear_susp|front_motor|rear_motor|pipe|.*lock_mesh)','chrome_dark'),(r'^Plane','console'),(r'^roof_plate','chrome_dark'),(r'\|Trim','gloss_black'),(r'\|','matte_black')],
  steer=r'^staring_wheel',wheel=r'_rim_mesh|@w',cal=r'^$')
CFG['gaplan']=dict(genuv=1,orient=1,f='new/pickup.glb',L=5.42,ax='-Y',front='own',key2=1,smooth=34,
  drop=r'(Logo|white text|b[u]gatti)|\|suie|P_wiper|P_brake_FL|heating|P_Cylinder|P_pasy|P_vent_circular_145.*(Speedo|60MPH)',
  dec=[(r'P_steering',.05),(r'P_vent_circular_145',.025),(r'P_vent_circular',.05),(r'^P_body_049',.20),(r'^P_(Retopo_Text_002|Retopo_Text_008|jotun_bed|bed)',.35),(r'^P_(low_poly|Generic_Car|seat|dark_leather|chromove|CeilingC|perfored|white_leather|plastic_dark|plastic_red)',.16),(r'^P_Brake_disc',.35),(r'^P_Circle_00[1367]',.42),(r'^P_Circle_00[2458]',.3),(r'^P_Brake_disc_hub',.2),(r'^P_welds',.08),(r'^P_(Bolt|Nut|parafusos|windscreen|windshield|screw|Rounded|Deck|Icosphere)',.4),(r'\|(Car Paint\.003)',.5),(r'chrome|glass|verre|metal TL|Orange',.45),(r'\|Black plastic PL$',.34)],
  gentyre=r'^P_Tire',tw=.985,rim=.655,at=0,td=.0145,tp=.066,rules=[
  (r'Car Paint\.003','paint'),(r'P_Circle_00[1367]\|','rim'),(r'P_Circle_00[2458]\|','rim_dark'),(r'P_Brake_disc_hub_(001|003|005|018)','caliper'),(r'Metal\.006','disc'),(r'P_Brake_disc','rim_dark'),
  (r'emissive HL','lamp_head'),(r'emissive TL','lamp_tail'),(r'[Rr]ed (dark )?[Gg]lass|glass red','glass_red'),(r'Orange','lamp_signal'),(r'sunroof|glas windows|glass rear window','glass_dark'),(r'P_body_007\|glass','glass_dark'),(r'mirroir','mirror'),(r'clear|verre|diffuse glass|Realistic|^P_body_[^|]*\|glass|Icosphere[^|]*\|glass','glass_clear'),(r'\|glass','glass_dark'),
  (r'skidplate|chrome|Chrome|metal TL|nickel|Alumini','chrome_dark'),(r'tow hooks','accent'),(r'piano|Piano|smooth black|smooth window','gloss_black'),(r'Leather|leather|Seat|Vinyl|Cloth|Fibre|Fiber|plastic$','interior'),(r'\|screen','console'),(r'light blocker','void'),(r'\|','matte_black')],
  steer=r'^P_steering',wheel=r'^P_(Circle_00[1-8]|Brake_disc(_00[123])?|Brake_disc_hub(_00[246])?)\||@w',cal=r'P_Brake_disc_hub_(001|003|005|018)')
def pre_jeren(sc):
    D='/home/claude/assets/raw/new/baja/fix/'
    for i in bpy.data.images:
        m=re.match(r'Image_(\d+)',i.name)
        if m and os.path.exists(D+m[1]+'.png'): i.unpack(method='REMOVE') if i.packed_file else None; i.source='FILE'; i.filepath=D+m[1]+'.png'; i.reload(); print('RETEX',i.name)
    # rim and tyre of every wheel apart
    for o in [o for o in sc.objects if o.type=='MESH' and re.match(r'(Roda|Rora)_',o.name)]:
        me=o.data; q=np.empty(len(me.vertices)*3,np.float32); me.vertices.foreach_get('co',q); q=q.reshape(-1,3); q=q@np.array(o.matrix_world.to_3x3()).T; d=q.max(0)-q.min(0); ax=int(np.argmin(d)); c=(q.max(0)+q.min(0))/2; a,b=[k for k in range(3) if k!=ax]; r=np.hypot(q[:,a]-c[a],q[:,b]-c[b]); R=r.max(); rim=me.materials[0].copy(); rim.name='rodas_rim'; me.materials.append(rim)
        n=0
        for p in me.polygons:
            if r[list(p.vertices)].max()<R*.605: p.material_index=1; n+=1
        print('SPLIT',o.name,'axis',ax,'R',float(R),'rim faces',n,'of',len(me.polygons)); bpy.context.view_layer.objects.active=o
        for x in bpy.context.selected_objects: x.select_set(False)
        o.select_set(True); bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.separate(type='MATERIAL'); bpy.ops.object.mode_set(mode='OBJECT')
CFG['jeren']=dict(pn=[(r'carenagem|Vidro',2),(r'chassi$|interiorparachoque|rodas_rim|lampadas',1)],f='new/eb080dfe.glb',L=4.20,ax='-Y',front='own',key2=1,pre=pre_jeren,drop=r'^Plane\.003_dummy',
  dec=[(r'\|rodas_rim',.8),(r'^(Roda|Rora)_',.20),(r'^Cilindro\.000',.14),(r'^Circle',.45),(r'^lanterna_led\.005_Comp',.8)],rules=[
  (r'\|carenagem','paint'),(r'\|rodas_rim','keep:rim_t'),(r'^(Roda|Rora)_','keep:tyre_t'),(r'^Disco','disc'),(r'\|rodas','keep:cal_t'),(r'\|suspensao','keep:susp_t'),(r'\|roda_step','keep:spare_t'),(r'\|Compoentes','keep:comp_t'),(r'\|interiorparachoque','keep:inn_t'),(r'\|bancos','keep:seat_t'),
  (r'^luz vermelha','lamp_tail'),(r'\|Lampada','lamp_head'),(r'\|Espelho','mirror'),(r'^Plano\.001','keep:lamp_tail'),(r'\|lampadas','keep:lens_t'),(r'\|chassi','keep:chas_t'),(r'\|Vidro','keep:glass_t'),(r'\|Case','keep:case_t'),(r'\|placa','keep:strap_t'),(r'\|rede','keep:net_t')],
  steer=r'^Circle\.002_',wheel=r'^(Roda|Rora|Disco)_',cal=r'^Cilindro\.(027|005|006|034)_rodas')
def pre_yildirim(sc):
    D='/home/claude/assets/raw/f1/fix/'
    for i in bpy.data.images:
        m=re.match(r'Image_(\d+)',i.name)
        if m and os.path.exists(D+m[1]+'.png'): i.unpack(method='REMOVE') if i.packed_file else None; i.source='FILE'; i.filepath=D+m[1]+'.png'; i.reload(); print('RETEX',i.name)
    for o in sc.objects:
        if o.type=='MESH': print('PARTF',o.name,o.data.materials[0].name,len(o.data.polygons))
CFG['yildirim']=dict(f='f1/55c119e7.glb',L=5.45,ax='-Y',front='own',key2=1,pre=pre_yildirim,smooth=40,
  dec=[(r'\|tyres',.42),(r'\|Steer',.45),(r'^Object_9\|',.62),(r'\|Livery_Wings',.8)],rules=[
  (r'^Object_6\|','gloss_black'),(r'\|Livery_Wings','paint2'),(r'\|Livery','paint'),(r'\|tyres','keep:tyre_t'),(r'\|rims','rim_dark'),(r'\|brake','disc'),(r'\|carbon','keep:carbon_t'),(r'\|chrome','chrome_dark'),(r'\|mirror','mirror'),(r'\|Steer','keep:steer_t'),(r'\|generic','keep:gen_t'),(r'\|','matte_black')],
  steer=r'\|Steer',wheel=r'\|(tyres|rims|brake)',cal=r'^$')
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
    if C.get('smooth'): smooth_all([o for o in obs if re.search(C.get('smoothonly','.'),o.name)],C['smooth'])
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
                g=re.search(rx,key)
                if g: o.data.materials[i]=cmat(g.group(1) if c=='=' else c,m,o.name); break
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
        if C.get('fq') and re.search(C['fq'],o.name) and len(o.data.materials)==1:
            import subprocess
            V=np.empty(len(o.data.vertices)*3,np.float32); o.data.vertices.foreach_get('co',V); o.data.calc_loop_triangles(); T3=np.empty(len(o.data.loop_triangles)*3,np.int32); o.data.loop_triangles.foreach_get('vertices',T3); np.savez('/tmp/fq_i.npz',v=V.reshape(-1,3),f=T3.reshape(-1,3)); subprocess.run(['python3','/home/claude/tools/fq.py','/tmp/fq_i.npz','/tmp/fq_o.npz',str(ratio)],check=True,env={'PATH':'/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin','HOME':'/root'}); z=np.load('/tmp/fq_o.npz')
            nm=bpy.data.meshes.new(o.name+'_lo'); nm.from_pydata(z['v'].tolist(),[],z['f'].tolist()); nm.update(); nm.materials.append(o.data.materials[0]); nm.uv_layers.new(name='UVMap'); print('FQ',o.name,len(o.data.polygons),'->',len(nm.polygons)); o.data=nm
        else: d=o.modifiers.new('d','DECIMATE'); d.ratio=ratio; bpy.ops.object.modifier_apply(modifier='d')
        own=None
        if C.get('smooth') and re.search(C.get('smoothonly','.'),o.name):
            for x in bpy.context.selected_objects: x.select_set(False)
            o.select_set(True)
            if o.data.has_custom_normals: bpy.ops.mesh.customdata_custom_splitnormals_clear()
            bpy.ops.object.shade_smooth_by_angle(angle=math.radians(C['smooth'])); own=np.empty(len(o.data.loops)*3,np.float32); o.data.corner_normals.foreach_get('vector',own); own=own.reshape(-1,3)
        t=o.modifiers.new('t','DATA_TRANSFER'); t.object=so; t.use_loop_data=True; t.data_types_loops={'CUSTOM_NORMAL'}; t.loop_mapping='POLYINTERP_NEAREST'; bpy.ops.object.modifier_apply(modifier='t')
        if own is not None:   # near a rim the nearest source face can be the rim itself: keep the mesh's own normal there
            q=np.empty(len(o.data.loops)*3,np.float32); o.data.corner_normals.foreach_get('vector',q); q=q.reshape(-1,3); bad=(q*own).sum(1)<.93; q[bad]=own[bad]; o.data.normals_split_custom_set([tuple(float(v) for v in n) for n in q]); print('NRM',o.name,int(bad.sum()),'of',len(q))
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
    for rx,n in C.get('pn',[]):
        import pnsub
        for o in obs:
            if re.search(rx,o.name+'|'+o['m0']): print('PN',o.name,*pnsub.run(o,n))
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
                if C.get('at') is not None:
                    tb=bpy.data.materials.get('tyre_b') or bpy.data.materials.new('tyre_b'); tb.use_nodes=True; canon['tyre_b']=tb; nn=tyremod.make_at('gty',ro,ri,ws,tm,tb,72,sx>0,style=C['at'],depth=C.get('td',.0135),pitch=C.get('tp',.060))
                else: nn=[tyremod.make('gty',ro,ri,ws,tm,72,sx>0)]
                for n in nn: n.data.transform(Matrix.Translation(Vector([float(x) for x in c]))); n['key']='gty|'+n.data.materials[0].name+'|@w'; obs.append(n)
                print('TYRE',cid,sx,sy,'ro %.3f ri %.3f w %.3f'%(ro,ri,ws),[round(float(x),3) for x in c])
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
    for y0,y1,x0 in C.get('aofix',[]):   # panels that touch without a gap: the hidden rim must not darken the outer skin
        ca=bo.data.color_attributes[0]; pi={i for i,m in enumerate(bo.data.materials) if m.name=='paint'}; K=set()
        for p in bo.data.polygons:
            if p.material_index not in pi: continue
            q=p.center
            if abs(q.x)<x0 or not(y0-.12<q.y<y1+.12) or max(p.normal.x*(1 if q.x>0 else -1),p.normal.z)<.45: continue
            for i in p.vertices:
                if y0<bo.data.vertices[i].co.y<y1: K.add(i)
        n=0
        for i in K:
            if ca.data[i].color[0]<.8: ca.data[i].color=(.93,.93,.93,1); n+=1
        print('AOFIX',len(K),n)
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
    tyrem={'tyre_g','tyre_b','tyre','tyreside','tyretread','tyre_t'}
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
