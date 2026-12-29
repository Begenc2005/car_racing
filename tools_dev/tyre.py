import bpy,math
# tyre mesh around the x axis, outer side = -x (left wheel). ro outer radius, ri rim radius, w section width
def make(name,ro,ri,w,mat,seg=72,right=False):
    h=ro-ri; hw=w/2; tw=hw*.80; b=w*.04
    # (x,r,v,smooth) outer wall bead -> shoulder
    W=[(-hw*.80,ri-.004,.00),(-hw*.90,ri+h*.05,.06),(-hw*.985,ri+h*.22,.17),(-hw*1.0,ri+h*.42,.26),(-hw*.995,ri+h*.60,.33),(-hw*.965,ri+h*.78,.39),(-hw*.915,ri+h*.91,.43),(-tw*1.03,ro-h*.030,.45)]
    T=[(-tw*1.03,ro-h*.030,.45),(-tw*.90,ro-h*.008,.50),(-tw*.52,ro,.615),(0,ro+.0005,.725),(tw*.52,ro,.835),(tw*.90,ro-h*.008,.95),(tw*1.03,ro-h*.030,1.0)]
    I=[(-x,r,v) for x,r,v in reversed(W)]
    me=bpy.data.meshes.new(name); V=[];F=[];UV=[]
    def strip(P,flipu=False):
        o=len(V)
        for i in range(seg+1):
            a=2*math.pi*i/seg; c,s=math.cos(a),math.sin(a)
            for x,r,v in P: V.append((x,r*c,r*s))
        n=len(P)
        for i in range(seg):
            for j in range(n-1):
                q=[o+i*n+j,o+(i+1)*n+j,o+(i+1)*n+j+1,o+i*n+j+1]; F.append(q)
                u0,u1=i/seg,(i+1)/seg
                if flipu: u0,u1=1-u0,1-u1
                UV.extend([(u0,1-P[j][2]),(u1,1-P[j][2]),(u1,1-P[j+1][2]),(u0,1-P[j+1][2])])
    strip(W); strip(T); strip(I,True)
    me.from_pydata(V,[],F); uv=me.uv_layers.new(name='UVMap'); uv.data.foreach_set('uv',[c for t in UV for c in t]); me.materials.append(mat)
    for p in me.polygons: p.use_smooth=True
    me.update(); o=bpy.data.objects.new(name,me); bpy.context.scene.collection.objects.link(o)
    # outward normals: compare with radial direction of a tread face
    import mathutils
    p=me.polygons[seg*(len(W)-1)+3]; c=p.center
    if p.normal.dot(mathutils.Vector((0,c.y,c.z)))<0: me.flip_normals()
    # smooth across the seams between the strips and at u = 0/1
    acc={}
    for v in me.vertices: acc.setdefault((round(v.co.x,4),round(v.co.y,4),round(v.co.z,4)),mathutils.Vector((0,0,0))); acc[(round(v.co.x,4),round(v.co.y,4),round(v.co.z,4))]+=v.normal
    me.normals_split_custom_set_from_vertices([acc[(round(v.co.x,4),round(v.co.y,4),round(v.co.z,4))].normalized() for v in me.vertices])
    if right: me.transform(mathutils.Matrix.Rotation(math.pi,4,'Z'))
    return o
# all-terrain tyre: the same side walls, but the tread is made of real rubber blocks that stand on the carcass
def make_at(name,ro,ri,w,mat,matb,seg=72,right=False,depth=.0135,pitch=.060,style=0):
    import random
    from mathutils import Vector,Matrix
    o=make(name+'_s',ro-.004,ri,w*.97,mat,seg,False); rf=ro-depth; hw=w/2; rng=random.Random(4)
    # tread floor: push the smooth tread band of the carcass down
    me=o.data; h=ro-ri; keep=[]
    for v in me.vertices:
        r=math.hypot(v.co.y,v.co.z)
        if r>rf-.001: k=(rf-.0015-.010*(abs(v.co.x)/hw)**4)/r; v.co.y*=k; v.co.z*=k
    V=[];F=[];S=[]
    def add(vs,fs,sm=False):
        b=len(V); V.extend(vs); F.extend([[b+i for i in f] for f in fs]); S.extend([sm]*len(fs))
    P=lambda x,s,r: (x,r*math.cos(s/ro),r*math.sin(s/ro))
    crown=lambda x: ro-.0055*(x/hw)**2-.004*max(0,abs(x)/hw-.6)
    N=int(round(2*math.pi*ro/pitch)); p=2*math.pi*ro/N
    def block(poly,d=0.0,ch=.0016,dr=.0022):
        n=len(poly); cx=sum(q[0] for q in poly)/n; cs=sum(q[1] for q in poly)/n; a=sum(poly[i][0]*poly[(i+1)%n][1]-poly[(i+1)%n][0]*poly[i][1] for i in range(n)); poly=poly if a>0 else poly[::-1]
        def off(e):
            r=[]
            for x,s in poly: L=math.hypot(x-cx,s-cs); r.append((x+(x-cx)/L*e,s+(s-cs)/L*e))
            return r
        vs=[P(x,s,rf-.004) for x,s in off(dr)]+[P(x,s,crown(x)-d-ch) for x,s in off(0)]+[P(x,s,crown(x)-d) for x,s in off(-ch)]+[P(cx,cs,crown(cx)-d)]
        fs=[]
        for k in(0,1):
            for i in range(n): j=(i+1)%n; fs.append([k*n+i,k*n+j,k*n+n+j,k*n+n+i])
        for i in range(n): fs.append([2*n+i,2*n+(i+1)%n,3*n])
        add(vs,fs)
    def lug(sg,s0,s1,long,sk):
        e=.050 if long else .034
        prof=[(.605*hw,rf-.004),(.615*hw,crown(.615*hw)-.0012),(.63*hw,crown(.63*hw)),(.875*hw,crown(.875*hw)-.0012),(.955*hw,ro-.0125),(1.0*hw+.0012,ro-e*.72),(.998*hw,ro-e),(.975*hw,ro-e-.004)]
        n=len(prof); vs=[]
        for s,t in((s0,-.0014),(s1,.0014)):
            for i,(x,r) in enumerate(prof): k=1 if i in(0,n-1) else 0; vs.append(P(sg*x,s+t*k+sk*(x/hw-.6),r))
        fs=[[i,i+1,n+i+1,n+i] for i in range(n-1)]+[list(range(n))[::-1],list(range(n,2*n))]
        if sg<0: fs=[f[::-1] for f in fs]
        add(vs,fs)
    for i in range(N):
        s=i*p; j=(rng.random()-.5)*p*.05
        for sg in(1,-1):
            t=s+(p*.5 if sg<0 else 0); X=lambda q: [(sg*x*hw,t+y*p) for x,y in q]
            if style==0:      # interlocking chevron blocks, open shoulders
                block(X([(.035,.06),(.17,-.02),(.285,.10),(.285,.62),(.16,.74),(.035,.66)]),0,.0016)
                block(X([(.335,.24),(.47,.17),(.565,.30),(.555,.92),(.44,.98),(.325,.86)]),.0004,.0016)
                lug(sg,t+.02*p,t+.66*p,i%2==0,.012)
            else:             # deep paddles for sand and mud: long slanting bars
                block(X([(.02,.02),(.30,.30),(.58,.36),(.58,.86),(.27,.80),(.02,.48)]),0,.0022,.003); lug(sg,t+.22*p,t+.80*p,i%2==0,.016)
    mb=bpy.data.meshes.new(name+'_b'); mb.from_pydata(V,[],F); mb.materials.append(matb); mb.polygons.foreach_set('use_smooth',S); uv=mb.uv_layers.new(name='UVMap'); co=[mb.vertices[l.vertex_index].co for l in mb.loops]; uv.data.foreach_set('uv',[c for q in co for c in (q.x*4+.5,math.atan2(q.z,q.y)*ro*4)]); mb.update()
    import bmesh
    b=bpy.data.objects.new(name+'_b',mb); bpy.context.scene.collection.objects.link(b)
    # every face has to look away from the carcass
    bm=bmesh.new(); bm.from_mesh(mb); bmesh.ops.recalc_face_normals(bm,faces=bm.faces[:]); bm.to_mesh(mb); bm.free(); mb.update()
    if right:
        for q in(me,mb): q.transform(Matrix.Rotation(math.pi,4,'Z'))
    return o,b
