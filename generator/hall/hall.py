# The pit garage of the menu: concrete hall, tall steel windows to the west, workshop gear.  Blender: x right, y = -z of the game, z up.
import bpy,math,random,sys,os,mathutils as M
from mathutils import Vector as V,Matrix
PH='/home/claude/assets/ph/'; random.seed(5)
bpy.ops.wm.read_factory_settings(use_empty=True); C=bpy.context; D=bpy.data; S=C.scene
W0,W1,Y0,Y1,H=-11.0,9.5,-10.0,11.0,7.6      # inner faces of the walls (y0 = window wall), height
def img(p,srgb=True): i=D.images.load(p,check_existing=True); i.colorspace_settings.name='sRGB' if srgb else 'Non-Color'; return i
def mat(n,col=(.5,.5,.5),r=.5,m=0.0,tex=None,scale=1.0,em=0.0,tint=None,nrm=1.0,sat=1.0):
    a=D.materials.new(n); a.use_nodes=True; t=a.node_tree; b=t.nodes['Principled BSDF']; b.inputs['Base Color'].default_value=(*col,1); b.inputs['Roughness'].default_value=r; b.inputs['Metallic'].default_value=m; a['c']=col; a['r']=r; a['m']=m
    if em: b.inputs['Emission Color'].default_value=(*col,1); b.inputs['Emission Strength'].default_value=em
    if tex:
        uv=t.nodes.new('ShaderNodeUVMap'); uv.uv_map='UV0'; mp=t.nodes.new('ShaderNodeMapping'); mp.inputs['Scale'].default_value=(scale,scale,1); t.links.new(uv.outputs[0],mp.inputs[0]); ti=t.nodes.new('ShaderNodeTexImage'); ti.image=img(PH+f'tex/{tex}/Diffuse.jpg'); t.links.new(mp.outputs[0],ti.inputs[0]); o=ti.outputs[0]; hs=t.nodes.new('ShaderNodeHueSaturation'); hs.inputs['Saturation'].default_value=sat; t.links.new(o,hs.inputs['Color']); o=hs.outputs[0]
        if tint: mx=t.nodes.new('ShaderNodeMix'); mx.data_type='RGBA'; mx.blend_type='MULTIPLY'; mx.inputs[0].default_value=1; mx.inputs[7].default_value=(*tint,1); t.links.new(o,mx.inputs[6]); o=mx.outputs[2]
        t.links.new(o,b.inputs['Base Color']); ri=t.nodes.new('ShaderNodeTexImage'); ri.image=img(PH+f'tex/{tex}/Rough.jpg',False); t.links.new(mp.outputs[0],ri.inputs[0]); rm=t.nodes.new('ShaderNodeMath'); rm.operation='MULTIPLY'; rm.inputs[1].default_value=r; t.links.new(ri.outputs[0],rm.inputs[0]); t.links.new(rm.outputs[0],b.inputs['Roughness'])
        ni=t.nodes.new('ShaderNodeTexImage'); ni.image=img(PH+f'tex/{tex}/nor_gl.jpg',False); t.links.new(mp.outputs[0],ni.inputs[0]); nm=t.nodes.new('ShaderNodeNormalMap'); nm.uv_map='UV0'; nm.inputs[0].default_value=nrm; t.links.new(ni.outputs[0],nm.inputs[1]); t.links.new(nm.outputs[0],b.inputs['Normal'])
    return a
MT={'conc':mat('conc',r=1.0,tex='concrete_wall_009',scale=1/4.2,tint=(.90,.90,.90),sat=.55),'floor':mat('floor',r=.55,tex='concrete_floor_damaged_01',scale=1/6.0,tint=(1.75,1.78,1.84),nrm=.5,sat=.45),'roof':mat('roof',r=1.0,tex='box_profile_metal_sheet',scale=1/2.0,tint=(1.0,1.05,1.1),sat=.05),
 'steel':mat('steel',(.085,.090,.098),.45,.0),'frame':mat('frame',(.13,.135,.14),.45,.0),'alu':mat('alu',(.62,.63,.64),.32,1.0),'galv':mat('galv',(.42,.43,.44),.45,.9),'cab':mat('cab',(.040,.043,.047),.32,.0),'cabr':mat('cabr',(.35,.022,.015),.30,.0),'chrome':mat('chrome',(.75,.76,.77),.14,1.0),'rubber':mat('rubber',(.018,.018,.019),.78,.0),'black':mat('black',(.02,.02,.022),.5,.0),
 'yellow':mat('yellow',(.72,.40,.02),.42,.0),'red':mat('red',(.50,.025,.012),.35,.0),'white':mat('white',(.70,.70,.68),.5,.0),'copper':mat('copper',(.60,.30,.18),.30,1.0),'hose':mat('hose',(.42,.03,.015),.5,.0),'orange':mat('orange',(.85,.25,.03),.4,.0),'wood':mat('wood',(.30,.19,.10),.55,.0),
 'glow':mat('glow',(1.0,.78,.50),.5,0,em=26.0),'led':mat('led',(1.0,.97,.92),.5,0,em=9.0)}
g=D.materials.new('glass'); g.use_nodes=True; n=g.node_tree.nodes; n.clear(); o=n.new('ShaderNodeOutputMaterial'); tr=n.new('ShaderNodeBsdfTransparent'); tr.inputs[0].default_value=(.93,.95,.94,1); gl=n.new('ShaderNodeBsdfGlossy'); gl.inputs['Roughness'].default_value=.02; mx=n.new('ShaderNodeMixShader'); mx.inputs[0].default_value=.05; g.node_tree.links.new(tr.outputs[0],mx.inputs[1]); g.node_tree.links.new(gl.outputs[0],mx.inputs[2]); g.node_tree.links.new(mx.outputs[0],o.inputs[0]); MT['glass']=g
MX={k:i for i,k in enumerate(MT)}
class B:   # one mesh builder per group
    def __init__(s,name): s.n=name; s.v=[]; s.f=[]; s.uv=[]; s.m=[]; s.sm=[]
    def face(s,ps,mt,uv=None,smooth=False):
        i=len(s.v); s.v+=ps; s.f.append(tuple(range(i,i+len(ps)))); s.m.append(MX[mt]); s.sm.append(smooth)
        if uv is None:
            n=(V(ps[1])-V(ps[0])).cross(V(ps[2])-V(ps[0])); a=max(range(3),key=lambda k:abs(n[k])); uv=[((p[1],p[2]) if a==0 else (p[0],p[2]) if a==1 else (p[0],p[1])) for p in ps]
        s.uv+=uv
    def quad(s,o,a,b,mt,sub=1.0,auto=False):   # subdivided rectangle o + a + b
        o,a,b=V(o),V(a),V(b)
        if auto and a.cross(b).dot(V((-.75,.5,3.5))-(o+a/2+b/2))<0: o,a=o+a,-a      # shell: always faces the room
        na=max(1,int(a.length/sub+.5)); nb=max(1,int(b.length/sub+.5))
        for i in range(na):
            for j in range(nb): s.face([tuple(o+a*(i+x)/na+b*(j+y)/nb) for x,y in ((0,0),(1,0),(1,1),(0,1))],mt)
    def box(s,c,d,mt,rot=None,sub=9.0,skip=''):
        R=rot or Matrix.Identity(3); hx,hy,hz=d[0]/2,d[1]/2,d[2]/2; c=V(c)
        for nm,o,a,b in (('x-',(-hx,hy,-hz),(0,-2*hy,0),(0,0,2*hz)),('x+',(hx,-hy,-hz),(0,2*hy,0),(0,0,2*hz)),('y-',(-hx,-hy,-hz),(2*hx,0,0),(0,0,2*hz)),('y+',(hx,hy,-hz),(-2*hx,0,0),(0,0,2*hz)),('z-',(-hx,hy,-hz),(2*hx,0,0),(0,-2*hy,0)),('z+',(-hx,-hy,hz),(2*hx,0,0),(0,2*hy,0))):
            if nm not in skip: s.quad(c+R@V(o),R@V(a),R@V(b),mt,sub)
    def bbox(s,c,d,mt,b=.01,rot=None):   # bevelled box
        me=D.meshes.new('t'); import bmesh; bm=bmesh.new(); bmesh.ops.create_cube(bm,size=1.0); bmesh.ops.scale(bm,vec=d,verts=bm.verts); bmesh.ops.bevel(bm,geom=bm.edges[:],offset=b,segments=2,affect='EDGES',profile=.6); s.add(bm,Matrix.Translation(c)@(rot.to_4x4() if rot else Matrix()),mt); bm.free()
    def add(s,bm,mx,mt,smooth=True):
        for f in bm.faces: s.face([tuple(mx@v.co) for v in f.verts],mt,None,smooth)
    def tube(s,a,b,r,mt,n=8,sub=1.2,cap=False):
        a,b=V(a),V(b); d=b-a; q=d.to_track_quat('Z','Y').to_matrix(); k=max(1,int(d.length/sub+.5)); R=[q@V((math.cos(t*math.tau/n)*r,math.sin(t*math.tau/n)*r,0)) for t in range(n)]
        for i in range(k):
            p,p2=a+d*i/k,a+d*(i+1)/k
            for j in range(n): u=(j/n,(j+1)/n); s.face([tuple(p+R[j]),tuple(p+R[(j+1)%n]),tuple(p2+R[(j+1)%n]),tuple(p2+R[j])],mt,[(u[0],i),(u[1],i),(u[1],i+1),(u[0],i+1)],True)
        if cap: s.face([tuple(b+x) for x in R],mt); s.face([tuple(a+x) for x in reversed(R)],mt)
    def path(s,ps,r,mt,n=8,it=6):   # smooth hose through points
        ps=[V(p) for p in ps]; q=[]
        for i in range(len(ps)-1):
            p0=ps[max(i-1,0)]; p1=ps[i]; p2=ps[i+1]; p3=ps[min(i+2,len(ps)-1)]
            for k in range(it): t=k/it; q.append(.5*((2*p1)+(p2-p0)*t+(2*p0-5*p1+4*p2-p3)*t*t+(3*p1-p0-3*p2+p3)*t**3))
        q.append(ps[-1])
        for a,b in zip(q,q[1:]): s.tube(a,b,r,mt,n,9)
    def lathe(s,c,prof,mt,n=40,ax='Z',cap=False):
        Q={'Z':Matrix.Identity(3),'X':Matrix.Rotation(math.pi/2,3,'Y'),'Y':Matrix.Rotation(-math.pi/2,3,'X')}[ax] if isinstance(ax,str) else ax; c=V(c); P=[[tuple(c+Q@V((r*math.cos(t*math.tau/n),r*math.sin(t*math.tau/n),z))) for t in range(n)] for r,z in prof]
        for i in range(len(prof)-1):
            for j in range(n): s.face([P[i][j],P[i][(j+1)%n],P[i+1][(j+1)%n],P[i+1][j]],mt if isinstance(mt,str) else mt[i],[(j/n,i),((j+1)/n,i),((j+1)/n,i+1),(j/n,i+1)],True)
    def done(s,flat=True):
        me=D.meshes.new(s.n); me.from_pydata(s.v,[],s.f); me.uv_layers.new(name='UV0'); me.uv_layers['UV0'].data.foreach_set('uv',[x for u in s.uv for x in u]); [me.materials.append(m) for m in MT.values()]; me.polygons.foreach_set('material_index',s.m); me.polygons.foreach_set('use_smooth',s.sm); o=D.objects.new(s.n,me); C.collection.objects.link(o)
        import bmesh; bm=bmesh.new(); bm.from_mesh(me); bmesh.ops.remove_doubles(bm,verts=bm.verts,dist=1e-5); bm.to_mesh(me); bm.free(); me.update(); return o
A=B('arch'); G=B('gear')
# ---------------------------------------------------------------- shell
A.quad((W0,Y0,0),(W1-W0,0,0),(0,Y1-Y0,0),'floor',99,True)
A.quad((W1,Y0,0),(0,Y1-Y0,0),(0,0,H),'conc',99,True)                         # east wall (behind the car on the left of the picture)
A.quad((W1,Y1,0),(W0-W1,0,0),(0,0,H),'conc',99,True)                         # north wall
A.quad((W0,Y1,0),(0,Y0-Y1,0),(0,0,3.2),'conc',99,True); A.quad((W0,Y1,6.7),(0,Y0-Y1,0),(0,0,H-6.7),'conc',99,True)      # south-west side: band of windows above
SILL,TOP=.85,6.75
A.quad((W0,Y0,0),(W1-W0,0,0),(0,0,SILL),'conc',99,True); A.quad((W0,Y0,TOP),(W1-W0,0,0),(0,0,H-TOP),'conc',99,True)       # window wall
A.quad((W0,Y0,SILL),(W1-W0,0,0),(0,-.45,0),'conc',99,True)
BAY=[W0+.2+k*(W1-W0-.4)/4 for k in range(5)]
for k in range(5): A.box((BAY[k],Y0+.05,H/2),(.62,.9,H),'conc',skip='z+z-')                                 # columns between the windows
for y in (-4.8,.5,5.8): A.box((W1-.12,y,H/2),(.40,.62,H),'conc',skip='z+z-x+'); A.box((W0+.12,y,H/2),(.40,.62,H),'conc',skip='z+z-x-')
for x in (-4.4,2.4): A.box((x,Y1-.12,H/2),(.62,.40,H),'conc',skip='z+z-y+')
SK=[(-3.5,-1.9),(1.9,3.5)]; ys0,ys1=-8.0,9.0
xs=[W0]+[a for p in SK for a in p]+[W1]
for a,b in zip(xs[::2],xs[1::2]): A.quad((a,Y1,H),(b-a,0,0),(0,Y0-Y1,0),'roof',99,True)
for a,b in SK: A.quad((a,Y1,H),(b-a,0,0),(0,ys1-Y1,0),'roof',99,True); A.quad((a,ys0,H),(b-a,0,0),(0,Y0-ys0,0),'roof',99,True)
for a,b in SK:       # skylights: upstand and glazing bars
    for x,sg in((a,1),(b,-1)): A.quad((x,ys0,H) if sg<0 else (x,ys1,H),(0,(ys1-ys0)*(1 if sg<0 else -1),0),(0,0,.5),'conc',99)
    for k in range(18): y=ys0+k*(ys1-ys0)/17; G.box(((a+b)/2,y,H+.42),(b-a,.05,.07),'frame')
    G.box(((a+b)/2,(ys0+ys1)/2,H+.42),(.05,ys1-ys0,.07),'frame',sub=1.5); A.quad((a,ys0,H+.45),(b-a,0,0),(0,ys1-ys0,0),'glass',99)
# windows: four bays of steel sashes
def sash(o,u,w,z0,z1,nx,nz,n):    # frame in the plane o + u*s
    o,u,n=V(o),V(u),V(n); L=lambda s,z,d=0: o+u*s+V((0,0,z))+n*d
    def bar(a,b,t=.06,dp=.09): d=(b-a); q=d.normalized(); up=n.cross(q); R=Matrix((q,n,up)).transposed(); G.box((a+b)/2,(d.length,dp,t),'frame',R,1.1)
    for i in range(nx+1): bar(L(w*i/nx,z0),L(w*i/nx,z1),.09 if i in(0,nx) else .05)
    for k in range(nz+1): bar(L(0,z0+(z1-z0)*k/nz),L(w,z0+(z1-z0)*k/nz),.09 if k in(0,nz) else .05)
    A.face([tuple(L(0,z0,-.02)),tuple(L(w,z0,-.02)),tuple(L(w,z1,-.02)),tuple(L(0,z1,-.02))],'glass')
for k in range(4): a,b=BAY[k]+.31,BAY[k+1]-.31; sash((a,Y0-.22,0),(1,0,0),b-a,SILL,TOP,4,4,(0,1,0))
for a,b in((Y0+.2,-5.11),(-4.49,.19),(.81,5.49),(6.11,Y1-.2)): sash((W0-.12,b,0),(0,-1,0),b-a,3.2,6.7,4,2,(1,0,0)); 
for y in (Y0,-4.8,.5,5.8,Y1): A.box((W0-.1,y,4.95),(.44,.62 if abs(y)<9 else .4,3.5),'conc',skip='z+z-')
# ---------------------------------------------------------------- roof steel
def truss(y):
    zb,zt=6.05,7.25; n=14; X=[W0+.1+(W1-W0-.2)*i/n for i in range(n+1)]
    for z in(zb,zt):
        for d in(-.07,.07): G.box(((W0+W1)/2,y+d,z),(W1-W0,.05,.10),'steel',sub=1.0)
    for i,x in enumerate(X):
        if i%2==0: G.box((x,y,(zb+zt)/2),(.06,.06,zt-zb),'steel',sub=.7)
        if i<n: a,b=(V((x,y,zb)),V((X[i+1],y,zt))) if i%2==0 else (V((x,y,zt)),V((X[i+1],y,zb))); G.tube(a,b,.032,'steel',6,.8)
for y in(-7.4,-3.6,.2,4.0,7.8): truss(y)
for x in(-9.6,-7.6,-5.6,-3.62,-1.78,0,1.78,3.62,5.4,7.2,8.9): G.box((x,(Y0+Y1)/2,H-.14),(.07,Y1-Y0,.18),'steel',sub=1.5)
for x in(-7.5,7.2): G.box((x,(Y0+Y1)/2,5.95),(.05,Y1-Y0,.05),'galv',sub=1.5)                     # cable trays
G.tube((8.1,Y0+.3,6.6),(8.1,Y1-.3,6.6),.26,'galv',20,1.0); [G.lathe((8.1,y,6.6),[(.262,-.03),(.29,-.03),(.29,.03),(.262,.03)],'galv',20,'Y') for y in range(-9,11,2)]      # ventilation duct
for y in(-6,-2,2,6): G.box((8.1,y,6.22),(.34,.5,.12),'galv')
G.tube((9.25,Y0+.2,3.55),(9.25,Y1-.2,3.55),.045,'red',10,1.2); G.tube((9.28,Y0+.2,3.40),(9.28,Y1-.2,3.40),.028,'galv',8,1.2); G.tube((9.28,Y0+.2,3.30),(9.28,Y1-.2,3.30),.022,'copper',8,1.2)
# light gantry of aluminium box truss along the east wall
def btruss(a,b,w=.30,r=.024,n=None):
    a,b=V(a),V(b); d=b-a; L=d.length; q=d.normalized(); s=(V((0,0,1)) if abs(q.z)<.9 else V((0,1,0))).cross(q).normalized(); t=q.cross(s); n=n or int(L/.34); c=[(s*x+t*y)*w/2 for x,y in((-1,-1),(1,-1),(1,1),(-1,1))]
    for k in c: G.tube(a+k,b+k,r,'alu',8,.9)
    for i in range(n):
        p,p2=a+d*i/n,a+d*(i+1)/n
        for j in range(4): e,f=c[j],c[(j+1)%4]; G.tube(p+(e if i%2 else f),p2+(f if i%2 else e),r*.55,'alu',5,9)
        if i%4==0:
            for j in range(4): G.tube(p+c[j],p+c[(j+1)%4],r*.55,'alu',5,9)
gy0,gy1,gx,gz=-6.6,3.4,6.6,3.65
btruss((gx,gy0,gz),(gx,gy1,gz)); btruss((gx,gy0+.0,.1),(gx,gy0,gz-.15)); btruss((gx,gy1,.1),(gx,gy1,gz-.15))
for y in(gy0,gy1): G.bbox((gx,y,.04),(.75,.75,.05),'black',.01)
for y in(-5.4,-4.0,-2.6,-1.2,.2,1.6): G.bbox((gx-.02,y,gz-.27),(.11,.95,.07),'black',.012); G.box((gx-.02,y,gz-.311),(.075,.88,.012),'led')
for y in(-4.7,-.5):     # balancers with air hoses over the benches
    G.tube((gx,y,gz-.15),(gx,y,2.75),.012,'steel',6); G.lathe((gx,y,2.45),[(.02,.32),(.13,.30),(.20,.22),(.20,-.02),(.17,-.10),(.05,-.13),(.02,-.13)],'galv',28); G.path([(gx+.1,y,2.7),(gx+.35,y+.15,3.1),(gx+.55,y+.1,2.3),(gx+.45,y+.2,1.5),(gx+.7,y+.25,1.15)],.014,'hose'); G.path([(gx,y,2.33),(gx-.05,y,2.0),(gx+.03,y+.03,1.72)],.010,'black'); G.tube((gx+.03,y+.03,1.72),(gx+.03,y+.03,1.50),.024,'orange',10)
# ---------------------------------------------------------------- cabinets, racks, tyres
def cab(x,y,w,h,d,nd,face,mt='cab',cols=1,wheels=True,top='rubber'):   # drawers look towards `face` degrees
    R=Matrix.Rotation(math.radians(face),3,'Z'); T=lambda a,b,c:tuple(V((x,y,0))+R@V((a,b,c))); z0=.13 if wheels else .04; G.bbox(T(0,0,z0+h/2),(w,d,h),mt,.012,R); G.bbox(T(0,0,z0+h+.012),(w+.02,d+.02,.028),top,.008,R); hs=[1.0+.55*(i>=nd-2)+.5*(i>=nd-1) for i in range(nd)]; tot=sum(hs)
    for c in range(cols):
        z=z0+h-.03; cw=(w-.06)/cols
        for i in range(nd):
            dh=hs[i]/tot*(h-.06); G.bbox(T(-w/2+.03+cw*(c+.5),-d/2-.008,z-dh/2),(cw-.012,.022,dh-.010),mt,.004,R); G.bbox(T(-w/2+.03+cw*(c+.5),-d/2-.026,z-.022),(cw-.05,.020,.018),'chrome',.004,R); z-=dh
    if wheels:
        for a in(-1,1):
            for b in(-1,1): p=T(a*(w/2-.07),b*(d/2-.07),.058); G.lathe(p,[(.0,-.018),(.05,-.018),(.058,-.010),(.058,.010),(.05,.018),(.0,.018)],'black',18,R@Matrix.Rotation(math.pi/2,3,'Y')); G.box(T(a*(w/2-.07),b*(d/2-.07),.115),(.06,.07,.04),'galv',R)
        G.tube(T(w/2+.03,-d/2+.06,z0+h-.1),T(w/2+.03,d/2-.06,z0+h-.1),.012,'chrome',8)
TY=[(.232,-.10),(.236,-.118),(.262,-.128),(.300,-.127),(.326,-.112),(.336,-.095),(.338,-.062),(.331,-.060),(.331,-.054),(.338,-.052),(.339,-.006),(.332,-.004),(.332,.004),(.339,.006),(.338,.052),(.331,.054),(.331,.060),(.338,.062),(.336,.095),(.326,.112),(.300,.127),(.262,.128),(.236,.118),(.232,.10)]
def tyre(c,ax='Z',k=1.0,rim=None):
    G.lathe(c,[(r*k,z*k) for r,z in TY],'rubber',36,ax); G.lathe(c,[(.232*k,.10*k),(.232*k,-.10*k)],'black',24,ax)
    if rim:
        Q={'Z':Matrix.Identity(3),'X':Matrix.Rotation(math.pi/2,3,'Y'),'Y':Matrix.Rotation(-math.pi/2,3,'X')}[ax] if isinstance(ax,str) else ax; c=V(c)
        G.lathe(c,[(.232*k,.112*k),(.222*k,.118*k),(.214*k,.104*k),(.205*k,.05*k),(.200*k,-.08*k)],rim,36,ax); G.lathe(c,[(0,.088*k),(.036*k,.086*k),(.052*k,.070*k),(.052*k,.0)],rim,18,ax)
        for i in range(10):
            t=i*math.tau/10+.1*(i%2); d=V((math.cos(t),math.sin(t),0)); e=V((-math.sin(t),math.cos(t),0)); a,b=.045*k,.212*k; w0,w1=.013*k,.010*k; za,zb=.074*k,.098*k; top=[c+Q@(d*a+e*w0+V((0,0,za))),c+Q@(d*a-e*w0+V((0,0,za))),c+Q@(d*b-e*w1+V((0,0,zb))),c+Q@(d*b+e*w1+V((0,0,zb)))]; bot=[p-Q@V((0,0,.028*k)) for p in top]; G.face([tuple(p) for p in top],rim); [G.face([tuple(p) for p in(top[j],bot[j],bot[(j+1)%4],top[(j+1)%4])],rim) for j in range(4)]
def stack(x,y,n,k=1.0):
    for i in range(n): tyre((x+random.uniform(-.02,.02),y+random.uniform(-.02,.02),.13*k+i*.258*k),'Z',k)
def rack(x,y,L,face,rows=(.62,1.42,2.2),rims=None):    # wheel rack on castors
    R=Matrix.Rotation(math.radians(face),3,'Z'); T=lambda a,b,c:tuple(V((x,y,0))+R@V((a,b,c))); ax=R@Matrix.Rotation(math.pi/2,3,'Y')
    for a in(-L/2,L/2):
        for b in(-.28,.28): G.tube(T(a,b,.1),T(a,b,rows[-1]+.35),.020,'galv',8,.6)
        G.tube(T(a,-.28,rows[-1]+.35),T(a,.28,rows[-1]+.35),.018,'galv',8)
        for b in(-.28,.28): G.lathe(T(a,b,.055),[(0,-.018),(.05,-.018),(.055,0),(.05,.018),(0,.018)],'black',16,ax)
    for z in rows:
        for b in(-.17,.17): G.tube(T(-L/2,b,z-.27),T(L/2,b,z-.27),.018,'galv',8,.6)
        n=int((L-.1)/.29); [tyre(T(-L/2+.05+(i+.5)*(L-.1)/n,0,z+.02),ax,1.0,rims if (i+int(z*7))%3 else None) for i in range(n)]
cab(8.75,-3.2,1.55,.95,.55,6,-90,'cab',2); cab(8.72,-1.35,.95,.98,.52,7,-90,'cab'); cab(8.75,2.0,1.35,.92,.55,6,-90,'cabr',2)
G.bbox((8.95,-3.2,1.45),(.35,1.5,.62),'cab',.01)
for y in(-3.72,-3.2,-2.68): G.bbox((8.765,y,1.45),(.02,.49,.58),'cab',.005); G.bbox((8.745,y+.17,1.45),(.02,.03,.14),'chrome',.004)
cab(1.35,-8.75,1.0,.98,.52,7,180,'cab'); cab(7.4,-8.9,.9,.95,.5,6,180,'cabr')
rack(5.0,-8.85,2.0,180,(.62,1.42),'steel'); rack(-9.9,2.6,2.4,90,(.62,1.42,2.2),'steel'); rack(-9.9,-1.6,2.4,90,(.62,1.42,2.2),'alu')
stack(-1.05,-8.9,4); stack(-.32,-8.75,2); stack(2.55,-8.95,3); stack(8.6,4.6,5); stack(8.55,5.4,3); tyre((3.32,-8.62,.13))
# bench with vice, shelf boards
def bench(x,y,L,face):
    R=Matrix.Rotation(math.radians(face),3,'Z'); T=lambda a,b,c:tuple(V((x,y,0))+R@V((a,b,c))); G.bbox(T(0,0,.90),(L,.75,.06),'wood',.008,R); G.box(T(0,.0,.845),(L-.1,.62,.05),'steel',R,.8); G.box(T(0,.05,.22),(L-.2,.5,.03),'steel',R,.8)
    for a in(-L/2+.08,L/2-.08):
        for b in(-.3,.3): G.box(T(a,b,.43),(.06,.06,.86),'steel',R,.5)
bench(-2.0,10.3,3.2,0); bench(8.95,6.9,2.2,-90)
# floor hoses, wall reel, extinguisher sign
G.path([(gx+.7,-4.3,1.15),(gx+.6,-4.2,.5),(gx+.2,-3.9,.03),(gx-.6,-3.2,.018),(gx-1.6,-3.5,.018),(gx-2.3,-2.9,.018),(gx-2.0,-2.2,.018),(gx-1.2,-2.4,.018)],.016,'hose',8,10)
for k in range(9): G.lathe((9.30-.035*(k%3)-.03,.95,1.75),[(.24+.026*(k//3),-.015),(.258+.026*(k//3),0),(.24+.026*(k//3),.015),(.222+.026*(k//3),0),(.24+.026*(k//3),-.015)],'black',40,'X')
G.bbox((9.36,.95,1.75),(.12,.16,.16),'red',.01)
# lettering stencilled on the concrete
def text(t,p,rot,h,mt,font='/home/claude/build/fonts/BarlowSemiCondensed-SemiBold.ttf'):
    c=D.curves.new('t','FONT'); c.body=t; c.size=h; c.font=D.fonts.load(font); c.align_x='CENTER'; c.resolution_u=3; o=D.objects.new('t',c); C.collection.objects.link(o); C.view_layer.update(); me=bpy.data.meshes.new_from_object(o.evaluated_get(C.evaluated_depsgraph_get())); R=Matrix.Translation(p)@rot.to_4x4()
    for f in me.polygons: G.face([tuple(R@me.vertices[i].co) for i in f.vertices],mt)
    D.objects.remove(o)
NW=Matrix.Rotation(math.pi/2,3,'X'); EW=Matrix.Rotation(-math.pi/2,3,'Z')@Matrix.Rotation(math.pi/2,3,'X')
text('MERIDIAN',(-1.0,Y1-.012,3.9),NW,1.5,'white'); text('RACING DEPARTMENT',(-1.0,Y1-.012,3.35),NW,.42,'white'); text('07',(W1-.012,-7.35,4.2),EW,1.9,'white'); text('BOX 3',(W1-.012,3.2,4.7),EW,.7,'white')
# roller doors in the north wall
def roller(x,w,h):
    n=int(h/.105)
    for i in range(n): z=.02+i*h/n; G.lathe((x,Y1-.10,z+h/n/2),[(.030,-w/2),(.030,w/2)],'galv',10,'X') if 0 else [G.face([(x+w/2,Y1-.06-a0,z+z0),(x-w/2,Y1-.06-a0,z+z0),(x-w/2,Y1-.06-a1,z+z1),(x+w/2,Y1-.06-a1,z+z1)],'galv') for (a0,z0),(a1,z1) in zip([(0,0),(.035,.012),(.045,h/n/2),(.035,h/n-.012)],[(.035,.012),(.045,h/n/2),(.035,h/n-.012),(0,h/n)])]
    for s in(-1,1): G.box((x+s*(w/2+.05),Y1-.10,h/2),(.12,.20,h),'steel',sub=1.0)
    G.box((x,Y1-.22,h+.22),(w+.24,.44,.44),'steel',sub=1.0); G.box((x,Y1-.13,.05),(w,.12,.10),'yellow',sub=1.0)
roller(6.0,4.6,3.0)
for x0 in(-9.2,-7.9): pass
arch=A.done(); gear=G.done()
# ---------------------------------------------------------------- Poly Haven models
PR=[]
def ph(k,p,rz=0,s=1.0,dec=None,keep=None,rx=0,mats=None):
    pre=set(D.objects); bpy.ops.import_scene.gltf(filepath=PH+f'models/{k}/{k}.gltf'); new=[o for o in D.objects if o not in pre]; C.view_layer.update(); R=Matrix.Translation(p)@Matrix.Rotation(math.radians(rz),4,'Z')@Matrix.Rotation(math.radians(rx),4,'X')@Matrix.Scale(s,4); ob=[]
    for o in new:
        if o.type!='MESH' or not o.data.materials or not o.data.materials[0] or (keep and not any(q in o.name for q in keep)): continue
        me=o.data.copy(); mw=o.matrix_world.copy(); n=D.objects.new('ph_'+k,me); C.collection.objects.link(n); n.matrix_world=R@mw; ob.append(n)
    for o in new: D.objects.remove(o)
    tris=sum(len(p.vertices)-2 for n in ob for p in n.data.polygons); lo=V((1e9,)*3); hi=-lo
    for n in ob:
        for c in n.bound_box: q=n.matrix_world@V(c); lo=V(map(min,lo,q)); hi=V(map(max,hi,q))
    bud=700+2700*(hi-lo).length; r=min(1.0,bud/max(tris,1))
    for n in ob:
        if r<.98 and len(n.data.polygons)>60: m=n.modifiers.new('d','DECIMATE'); m.ratio=r
    PR.extend(ob); return ob
Z=V
ph('hanging_industrial_lamp',(3.2,-3.0,5.95),0,1.0); ph('hanging_industrial_lamp',(3.2,1.2,5.95),0,1.0); ph('hanging_industrial_lamp',(-3.6,-3.0,5.95)); ph('hanging_industrial_lamp',(-3.6,1.2,5.95)); ph('hanging_industrial_lamp',(3.2,5.4,5.95)); ph('hanging_industrial_lamp',(-3.6,5.4,5.95))
ph('korean_fire_extinguisher_01',(.35,-9.35,0),160); ph('hand_truck',(3.95,-9.15,0),172); ph('korean_fire_extinguisher_01',(3.95,-9.0,.05),180,1.25)
ph('power_box_01',(9.28,-1.35,2.05),-90); ph('power_box_01',(9.28,2.9,1.9),-90); ph('utility_box_02',(9.2,3.6,0),-90,1.0); ph('utility_box_01',(-10.7,9.4,0),90)
ph('modular_industrial_pipes_01',(9.32,-6.2,1.9),-90,1.6); ph('modular_industrial_pipes_01',(9.32,-7.2,1.9),-90,1.6)
ph('metal_tool_chest',(8.72,-1.35,1.30),-90,.85); ph('metal_toolbox',(8.7,-3.6,1.17),-70); ph('spray_paint_bottles',(8.62,-2.75,1.13),20); ph('spray_paint_bottles',(8.66,2.2,1.09),80); ph('lubricant_spray',(8.60,-2.95,1.13)); ph('small_oil_can_01',(8.68,1.7,1.09),40); ph('Drill_01',(8.66,2.45,1.09),-60)
ph('metal_toolbox',(1.35,-8.75,1.18),170); ph('plastic_crate_02',(7.4,-8.9,1.12),5)
ph('tool_cart',(6.1,4.6,0),-70,1.0,.5); ph('industrial_storage_cart',(-6.2,-8.7,0),4,1.0,.6); ph('portable_generator',(-8.3,-8.6,0),20,1.0,.5); ph('metal_jerrycan',(-7.55,-8.9,0),30,1,.35); ph('metal_jerrycan',(-7.25,-8.65,0),-10,1,.35); ph('plastic_jerrycan',(-6.3,-8.7,.78),0,1,.5)
ph('barrel_03',(9.0,8.9,0),0); ph('Barrel_01',(8.35,9.5,0),40); ph('barrel_03',(-10.4,-8.9,0),100); ph('barrel_03',(-10.3,-8.15,0),10); ph('Barrel_01',(-9.75,-9.2,0),70)
ph('drill_press_01',(-3.0,10.35,1.47),180,1.0,.25); ph('bench_vice_01',(-1.0,10.02,1.02),180); ph('classic_laptop',(-1.95,10.35,.93),180,.8,.6); ph('portable_welding_cart',(.6,10.1,0),200,1.0,.5); ph('propane_tank',(1.3,10.3,0)); ph('old_military_compressor',(-9.6,8.6,0),90,.85,.35)
ph('steel_frame_shelves_01',(-6.6,10.45,0),0,.118); ph('steel_frame_shelves_01',(-8.1,10.45,0),0,.118); ph('worn_metal_rack',(9.05,8.0,0),-90)
for i,(x,z) in enumerate([(-6.9,.35),(-6.3,.36),(-6.6,.99),(-8.3,.98),(-7.8,.36),(-8.4,1.6)]): ph(('cardboard_box_01','plastic_crate_02')[i%2],(x,10.42,z),random.uniform(-12,12),.85,.25 if i%2==0 else None)
ph('ladder_sectioned_01',(-3.95,10.72,0),0,1.25,.4,None,-6); ph('metal_stool_01',(-1.4,9.45,0),30); ph('metal_trash_can',(-4.9,10.35,0),0,1.0,.6,['handle_lef','lid','metal_trash_can','handle_rig']) if 0 else None
ph('garden_hose_wall_mounted_01',(9.3,5.55,1.6),-90,1.3); ph('security_camera_02',(9.1,-8.9,4.4),-60); ph('wall_clock',(9.45,-1.0,3.0),-90,1.9)
for k,(n,x,z,r) in enumerate([('adjustable_wrench',-2.6,1.55,0),('ratchet_wrench',-2.35,1.55,0),('cross_pein_hammer',-2.1,1.56,0),('pipe_wrench',-1.85,1.6,0),('adjustable_wrench',-1.6,1.55,180),('cross_pein_hammer',-1.35,1.56,0),('ratchet_wrench',-1.1,1.55,0)]): ph(n,(x,10.93,z),r,1.0,.5)
for x in(-9.0,-8.0): ph('rollershutter_door',(3.2+(x+9)*0,0,0)) if 0 else None
for i in range(3): ph('rollershutter_door',(4.0+i*1.0,Y1-.02,0),180,1.0,None,['rollershutter_door'][:1]) if 0 else None
# ---------------------------------------------------------------- light
w=D.worlds.new('w'); S.world=w; w.use_nodes=True; t=w.node_tree; e=t.nodes.new('ShaderNodeTexEnvironment'); e.image=img(PH+'hdri/zwartkops_straight_sunset_4k.hdr',False); e.image.colorspace_settings.name='Linear Rec.709'; tc=t.nodes.new('ShaderNodeTexCoord'); mp=t.nodes.new('ShaderNodeMapping'); t.links.new(tc.outputs['Generated'],mp.inputs[0]); t.links.new(mp.outputs[0],e.inputs[0]); HR=float(os.environ.get('HDRROT','-115')); mp.inputs['Rotation'].default_value=(0,0,math.radians(HR)); bg=t.nodes['Background']; mul=t.nodes.new('ShaderNodeMix'); mul.data_type='RGBA'; mul.blend_type='MULTIPLY'; mul.inputs[0].default_value=1; mul.inputs[7].default_value=(1.06,.98,.88,1); t.links.new(e.outputs[0],mul.inputs[6]); t.links.new(mul.outputs[2],bg.inputs[0]); bg.inputs[1].default_value=float(os.environ.get('SKY','3.4'))
SUN=V((-.52,-.80,.31)).normalized()       # towards the sun: over the window wall, from the picture's right
sl=D.lights.new('sun','SUN'); sl.energy=float(os.environ.get('SUN','14')); sl.color=(1.0,.66,.36); sl.angle=math.radians(.9); so=D.objects.new('sun',sl); C.collection.objects.link(so); so.rotation_euler=SUN.to_track_quat('Z','Y').to_euler()
for x in(-3.6,3.2):
    for y in(-3.0,1.2,5.4): l=D.lights.new('p','SPOT'); l.energy=190; l.color=(1.0,.70,.42); l.spot_size=math.radians(125); l.spot_blend=.7; l.shadow_soft_size=.10; o=D.objects.new('p',l); o.location=(x,y,4.66); C.collection.objects.link(o)
C.view_layer.update(); C.view_layer.update(); dg=C.evaluated_depsgraph_get(); print('ph tris',sum(sum(len(p.vertices)-2 for p in o.evaluated_get(dg).data.polygons) for o in PR)); print('arch',len(arch.data.polygons),'gear',len(gear.data.polygons),'ph',sum(len(o.data.polygons) for o in PR),len(PR))
bpy.ops.wm.save_as_mainfile(filepath='/home/claude/hall/hall.blend')
