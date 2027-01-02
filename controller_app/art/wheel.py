import bpy,math,random,sys
from mathutils import Vector
bpy.ops.wm.read_factory_settings(use_empty=True); S=bpy.context.scene; C=bpy.context.collection
def mat(n,col,me=0.,ro=.5,bump=None,coat=0.,em=None):
    m=bpy.data.materials.new(n); m.use_nodes=True; nt=m.node_tree; b=nt.nodes['Principled BSDF']; b.inputs['Base Color'].default_value=(*col,1); b.inputs['Metallic'].default_value=me; b.inputs['Roughness'].default_value=ro; b.inputs['Coat Weight'].default_value=coat
    if em: b.inputs['Emission Color'].default_value=(*em,1); b.inputs['Emission Strength'].default_value=2.
    if bump:
        tc=nt.nodes.new('ShaderNodeTexCoord'); v=nt.nodes.new('ShaderNodeTexVoronoi' if bump[0]=='v' else 'ShaderNodeTexNoise'); v.inputs['Scale'].default_value=bump[1]; bp=nt.nodes.new('ShaderNodeBump'); bp.inputs['Strength'].default_value=bump[2]; bp.inputs['Distance'].default_value=bump[3]; nt.links.new(tc.outputs['Object'],v.inputs['Vector']); nt.links.new(v.outputs[0],bp.inputs['Height']); nt.links.new(bp.outputs[0],b.inputs['Normal'])
    return m
LE=mat('leather',(.018,.018,.019),0,.52,('v',95,.35,.004)); AL=mat('alcantara',(.030,.030,.032),0,.95,('n',160,.5,.004)); ST=mat('stitch',(.80,.28,.03),0,.7); ME=mat('metal',(.42,.42,.43),1,.34,('n',7,.35,.02)); DK=mat('dark',(.022,.022,.024),.4,.38,None,.6); OR=mat('orange',(.85,.26,.02),0,.55); RU=mat('rubber',(.02,.02,.021),0,.7); RED=mat('red',(.55,.02,.015),0,.3,None,.8); BL=mat('blue',(.02,.10,.5),0,.3,None,.8); LED=mat('led',(.9,.3,.04),0,.3,None,0,(1,.42,.08))
# rim outline: a circle with a flat bottom
N=240; R=1.0; P=[]
for i in range(N):
    a=2*math.pi*i/N; x,y=math.sin(a),math.cos(a); k=max(0,-y-.80); y2=y+k*.92 if k>0 else y; P.append(Vector((x*R*(1-.05*k),y2*R,0)))
def tube(pts,rx,rz,m,closed=True,name='t',K=28):
    vs=[];fs=[];n=len(pts)
    for i,p in enumerate(pts):
        t=(pts[(i+1)%n]-pts[i-1]) if closed else (pts[min(i+1,n-1)]-pts[max(i-1,0)]); t.normalize(); nn=Vector((t.y,-t.x,0)); a=math.atan2(p.x,p.y)
        # thumb rests at ten and two
        g=math.exp(-((abs(a)-1.02)/.13)**2); rr=rx*(1+.16*g) if callable(rz) is False else rx
        for k in range(K): b=2*math.pi*k/K; vs.append(p+nn*(math.cos(b)*rr)+Vector((0,0,math.sin(b)*rz*(1+.10*g))))
    for i in range(n if closed else n-1):
        for k in range(K): j=(i+1)%n; fs.append((i*K+k,i*K+(k+1)%K,j*K+(k+1)%K,j*K+k))
    me=bpy.data.meshes.new(name); me.from_pydata(vs,[],fs); o=bpy.data.objects.new(name,me); C.objects.link(o); me.materials.append(m); [setattr(q,'use_smooth',True) for q in me.polygons]; return o
o=tube(P,.088,.098,LE); o.data.materials.append(AL); o.data.materials.append(OR)
for q in o.data.polygons:
    c=q.center; a=math.atan2(c.x,c.y); q.material_index=2 if abs(a)<.045 else (1 if abs(a)>.70 and abs(a)<1.45 or abs(a)>1.95 and abs(a)<2.55 else 0)
# seams between the covers + stitches along the inner side
for a0 in(.70,1.45,1.95,2.55):
    for s in(-1,1):
        i=int((s*a0)%(2*math.pi)/(2*math.pi)*N); tube([P[(i+k)%N] for k in(-1,0,1)],.0905,.1005,RU,False)
L=sum((P[(i+1)%N]-P[i]).length for i in range(N)); n=230; acc=0; i=0
for k in range(n):
    d=k*L/n
    while acc+(P[(i+1)%N]-P[i%N]).length<d: acc+=(P[(i+1)%N]-P[i%N]).length; i+=1
    p=P[i%N].lerp(P[(i+1)%N],(d-acc)/max((P[(i+1)%N]-P[i%N]).length,1e-6)); t=(P[(i+1)%N]-P[i%N]).normalized(); nn=Vector((-t.y,t.x,0)); nn=nn if nn.dot(-p)>0 else -nn
    for s,e in((1,.030),(-1,-.030)):
        bpy.ops.mesh.primitive_uv_sphere_add(segments=8,ring_count=6,radius=.0085,location=p+nn*(.066)+Vector((0,0,.074+0*e))+t*(0)+nn*e*.42); b=bpy.context.object; b.scale=(1.9,.62,.6); b.rotation_euler=(0,0,math.atan2(t.y,t.x)+.55*s); b.data.materials.append(ST)
def plate(out,z0,z1,m,bev=.012,name='p'):
    me=bpy.data.meshes.new(name); n=len(out); me.from_pydata([(x,y,z0) for x,y in out]+[(x,y,z1) for x,y in out],[],[tuple(range(n))[::-1],tuple(range(n,2*n))]+[(i,(i+1)%n,n+(i+1)%n,n+i) for i in range(n)]); o=bpy.data.objects.new(name,me); C.objects.link(o); me.materials.append(m); b=o.modifiers.new('b','BEVEL'); b.width=bev; b.segments=4; b.limit_method='ANGLE'; [setattr(q,'use_smooth',True) for q in me.polygons]; w=o.modifiers.new('w','WEIGHTED_NORMAL'); return o
def sm(pts,k=3):
    for _ in range(k):
        q=[]; n=len(pts)
        for i in range(n): a,b=pts[i],pts[(i+1)%n]; q+=[(a[0]*.75+b[0]*.25,a[1]*.75+b[1]*.25),(a[0]*.25+b[0]*.75,a[1]*.25+b[1]*.75)]
        pts=q
    return pts
for s in(-1,1):
    plate(sm([(s*.28,.19),(s*.62,.20),(s*.95,.14),(s*.95,-.12),(s*.66,-.17),(s*.30,-.22)][::s]),-.045,.015,ME,.014)
    plate(sm([(s*.40,.145),(s*.63,.15),(s*.80,.10),(s*.80,-.07),(s*.64,-.12),(s*.42,-.145)][::s]),.0,.036,DK,.01)
    for bx,by,m,r in((.50,.065,RED if s<0 else BL,.036),(.50,-.06,DK,.036),(.645,.075,DK,.030),(.645,-.045,DK,.030),(.74,.02,OR,.022)):
        bpy.ops.mesh.primitive_cylinder_add(vertices=48,radius=r*1.22,depth=.03,location=(s*bx,by,.036)); q=bpy.context.object; q.data.materials.append(ME); q.modifiers.new('b','BEVEL').width=.005
        bpy.ops.mesh.primitive_cylinder_add(vertices=48,radius=r,depth=.05,location=(s*bx,by,.046)); q=bpy.context.object; q.data.materials.append(m); b=q.modifiers.new('b','BEVEL'); b.width=.009; b.segments=4; [setattr(f,'use_smooth',True) for f in q.data.polygons]
    plate(sm([(s*.085,-.24),(s*.19,-.22),(s*.17,-.5),(s*.24,-.84),(s*.13,-.84),(s*.075,-.5)][::s]),-.045,.012,ME,.012)
plate(sm([(-.33,.20),(-.20,.30),(.20,.30),(.33,.20),(.34,-.12),(.20,-.30),(-.20,-.30),(-.34,-.12)]),-.03,.075,LE,.045)
plate(sm([(-.19,.15),(.19,.15),(.17,-.13),(-.17,-.13)]),.07,.088,DK,.008)
bpy.ops.mesh.primitive_torus_add(major_radius=.088,minor_radius=.010,location=(0,.01,.090),major_segments=90); bpy.context.object.data.materials.append(ME)
for x0,y0,x1,y1 in((-.045,-.035,-.045,.05),(-.045,.05,0,.0),(0,.0,.045,.05),(.045,.05,.045,-.035)):
    c=Vector(((x0+x1)/2,(y0+y1)/2,.092)); d=Vector((x1-x0,y1-y0,0)); bpy.ops.mesh.primitive_cube_add(size=1,location=c); b=bpy.context.object; b.scale=(d.length+.014,.014,.010); b.rotation_euler=(0,0,math.atan2(d.y,d.x)); b.data.materials.append(LED)
for i in range(11):
    a=(i-5)*.085; bpy.ops.mesh.primitive_cube_add(size=1,location=(math.sin(a)*.50,.262-(1-math.cos(a))*.5+.0,.0735)); b=bpy.context.object; b.scale=(.026,.012,.006); b.data.materials.append(LED if i<7 else RED)
w=bpy.data.worlds.new('w'); S.world=w; w.use_nodes=True; nt=w.node_tree; e=nt.nodes.new('ShaderNodeTexEnvironment'); e.image=bpy.data.images.load(sys.argv[-1]); mp=nt.nodes.new('ShaderNodeMapping'); tc=nt.nodes.new('ShaderNodeTexCoord'); mp.inputs['Rotation'].default_value=(math.radians(-70),0,math.radians(40)); nt.links.new(tc.outputs['Generated'],mp.inputs['Vector']); nt.links.new(mp.outputs[0],e.inputs[0]); hs=nt.nodes.new('ShaderNodeHueSaturation'); hs.inputs['Saturation'].default_value=.18; nt.links.new(e.outputs[0],hs.inputs['Color']); nt.links.new(hs.outputs[0],nt.nodes['Background'].inputs[0]); nt.nodes['Background'].inputs[1].default_value=.42
def area(x,y,z,s,e):
    l=bpy.data.lights.new('a','AREA'); l.size=s; l.energy=e; o=bpy.data.objects.new('a',l); o.location=(x,y,z); o.rotation_euler=(Vector((0,0,0))-o.location).to_track_quat('-Z','Y').to_euler(); C.objects.link(o)
area(-1.3,2.9,2.4,1.1,150); area(2.6,.9,1.6,.5,40); area(0,-.6,5.5,.9,60)
c=bpy.data.cameras.new('c'); co=bpy.data.objects.new('c',c); C.objects.link(co); co.location=(0,0,6); c.type='ORTHO'; c.ortho_scale=2.26; S.camera=co
S.render.engine='CYCLES'; S.cycles.samples=96; S.cycles.use_denoising=True; S.render.film_transparent=True; S.render.resolution_x=S.render.resolution_y=1024; S.render.image_settings.file_format='PNG'; S.render.image_settings.color_mode='RGBA'; S.view_settings.view_transform='AgX'; S.view_settings.look='AgX - Medium High Contrast'; S.view_settings.exposure=.45
bpy.ops.wm.save_as_mainfile(filepath='/home/claude/pad/art/wheel.blend'); S.render.filepath='/home/claude/pad/art/wheel.png'; bpy.ops.render.render(write_still=True)
