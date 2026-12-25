import bpy,re,numpy as np,math
from mathutils import Matrix,Vector
bpy.ops.wm.read_factory_settings(use_empty=True); bpy.ops.import_scene.gltf(filepath='/home/claude/assets/raw/v3/e68665.glb')
for o in [o for o in bpy.context.scene.objects if o.type=='MESH']:
    m=o.matrix_world.copy(); o.parent=None; o.data=o.data.copy(); o.data.transform(m); o.matrix_world=Matrix()
for o in list(bpy.context.scene.objects):
    if o.type!='MESH': bpy.data.objects.remove(o)
for rx in(r'^(Tyre_0|Disc1_)',r'^(Tyre\.002_|Disc1\.002_)'):
    G=[o for o in bpy.context.scene.objects if re.search(rx,o.name)]; T=[o for o in G if o.name.startswith('Tyre')]; P=np.concatenate([np.array([v.co[:] for v in o.data.vertices]) for o in T]); c=(P.min(0)+P.max(0))/2
    best=min(((lambda q:q[:,0].max()-q[:,0].min())((P-c)@np.array([[math.cos(a),math.sin(a),0],[-math.sin(a),math.cos(a),0],[0,0,1]])),a) for a in np.radians(np.arange(-40,40,.5))); a=best[1]
    R=Matrix(((math.cos(a),-math.sin(a),0),(math.sin(a),math.cos(a),0),(0,0,1))).to_4x4(); C=Matrix.Translation(Vector(c)); M=C@R@C.inverted(); [o.data.transform(M) for o in G]; print('UN',rx,math.degrees(a),best[0],c)
import bmesh
for o in bpy.context.scene.objects:   # one-sided sheets of the splitter get a back
    if o.name.startswith(('FrontBumperTagi','SideTagi','RearLightsHolder')):
        b=bmesh.new(); b.from_mesh(o.data); g=bmesh.ops.duplicate(b,geom=b.verts[:]+b.edges[:]+b.faces[:]); F=[x for x in g['geom'] if isinstance(x,bmesh.types.BMFace)]; bmesh.ops.reverse_faces(b,faces=F)
        for f in F: f.normal_update()
        for v in {v for f in F for v in f.verts}: v.co+=v.normal*-.004
        b.to_mesh(o.data); b.free()
bpy.ops.export_scene.gltf(filepath='/home/claude/assets/raw/flat/e68665.glb',export_format='GLB')
