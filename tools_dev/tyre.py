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
