import bpy,random,math
bpy.ops.wm.read_factory_settings(use_empty=True); random.seed(4); L=44.0; W=2.6; sc=bpy.context.scene; mats=[]
for k in range(5):
    m=bpy.data.materials.new('w%d'%k); m.use_nodes=True; nt=m.node_tree; b=nt.nodes['Principled BSDF']; c=.20+.05*k; tc=nt.nodes.new('ShaderNodeTexCoord'); mp=nt.nodes.new('ShaderNodeMapping'); mp.inputs['Scale'].default_value=(1.2,22,22); nz=nt.nodes.new('ShaderNodeTexNoise'); nz.inputs['Scale'].default_value=2.2; nz.inputs['Detail'].default_value=5; cr=nt.nodes.new('ShaderNodeValToRGB'); cr.color_ramp.elements[0].color=(c*.55,c*.46,c*.36,1); cr.color_ramp.elements[1].color=(c*1.25,c*1.12,c*.95,1); cr.color_ramp.elements[0].position=.3; cr.color_ramp.elements[1].position=.7
    nt.links.new(tc.outputs['Object'],mp.inputs[0]); nt.links.new(mp.outputs[0],nz.inputs[0]); nt.links.new(nz.outputs['Fac'],cr.inputs[0]); nt.links.new(cr.outputs[0],b.inputs['Base Color']); b.inputs['Roughness'].default_value=.8; mats.append(m)
st=bpy.data.materials.new('steel'); st.use_nodes=True; q=st.node_tree.nodes['Principled BSDF']; q.inputs['Base Color'].default_value=(.10,.09,.08,1); q.inputs['Roughness'].default_value=.6
O=[]
def box(x,y,z,sx,sy,sz,m):
    bpy.ops.mesh.primitive_cube_add(size=1,location=(x,y,z)); o=bpy.context.object; o.scale=(sx,sy,sz); bpy.ops.object.transform_apply(location=True,rotation=False,scale=True); o.data.materials.append(m); O.append(o)
y=.1
while y<L: box(random.uniform(-.01,.01),-y,random.uniform(-.006,.006)-.03,W,.185,.05,random.choice(mats)); y+=.20
for x in(-W/2+.12,W/2-.12): box(x,-L/2,-.16,.14,L,.2,mats[1])
for k in range(12):
    yy=-1.2-k*(L-2.4)/11
    for x in(-W/2-.10,W/2+.10):
        bpy.ops.mesh.primitive_cylinder_add(vertices=12,radius=.13,depth=6.4,location=(x,yy,-2.4)); o=bpy.context.object; o.data.materials.append(mats[0]); O.append(o)
    if k%2==1:
        for x in(-W/2+.18,W/2-.18):   # low bollard light
            bpy.ops.mesh.primitive_cylinder_add(vertices=12,radius=.09,depth=.75,location=(x,yy,.37)); o=bpy.context.object; o.data.materials.append(st); O.append(o)
bpy.ops.object.select_all(action='SELECT'); bpy.ops.export_scene.gltf(filepath='/home/claude/assets/raw/props/pier.glb',export_format='GLB')
bpy.ops.wm.save_as_mainfile(filepath='/tmp/pier.blend')
