# cliffort.py -- id cx cy size out : straight view on a baked cliff: colour, normal (x right, y up, z out) and height as pictures, size in metres
import bpy,sys,math,numpy as np
A=sys.argv[sys.argv.index('--')+1:]; O='/home/claude/build/cliff/'
for q in range(0,len(A),5):
    i,cx,cy,S,out=A[q],float(A[q+1]),float(A[q+2]),float(A[q+3]),A[q+4]
    bpy.ops.wm.read_factory_settings(use_empty=True); z=np.load(O+i+'.npz'); v,u,t=z['v0'],z['u0'],z['i0']; me=bpy.data.meshes.new('m'); me.from_pydata(v.tolist(),[],t.tolist()); ul=me.uv_layers.new(name='uv'); ul.data.foreach_set('uv',u[t.ravel()].ravel()); o=bpy.data.objects.new('o',me); sc=bpy.context.scene; sc.collection.objects.link(o)
    for p in me.polygons: p.use_smooth=True
    mt=bpy.data.materials.new('m'); mt.use_nodes=True; T=mt.node_tree; T.nodes.clear(); ou=T.nodes.new('ShaderNodeOutputMaterial'); em=T.nodes.new('ShaderNodeEmission'); T.links.new(em.outputs[0],ou.inputs[0]); me.materials.append(mt)
    ti=T.nodes.new('ShaderNodeTexImage'); ti.image=bpy.data.images.load(O+i+'_c.png'); tn=T.nodes.new('ShaderNodeTexImage'); tn.image=bpy.data.images.load(O+i+'_n.png'); tn.image.colorspace_settings.name='Non-Color'; nm=T.nodes.new('ShaderNodeNormalMap'); T.links.new(tn.outputs[0],nm.inputs[1]); ad=T.nodes.new('ShaderNodeVectorMath'); ad.operation='MULTIPLY_ADD'; ad.inputs[1].default_value=(.5,.5,.5); ad.inputs[2].default_value=(.5,.5,.5); T.links.new(nm.outputs[0],ad.inputs[0])
    ge=T.nodes.new('ShaderNodeNewGeometry'); sx=T.nodes.new('ShaderNodeSeparateXYZ'); T.links.new(ge.outputs['Position'],sx.inputs[0]); mr=T.nodes.new('ShaderNodeMapRange'); z0,z1=np.percentile(v[:,2],[.5,99.5]); mr.inputs[1].default_value=float(z0); mr.inputs[2].default_value=float(z1); T.links.new(sx.outputs[2],mr.inputs[0])
    cam=bpy.data.objects.new('c',bpy.data.cameras.new('c')); sc.collection.objects.link(cam); sc.camera=cam; cam.data.type='ORTHO'; cam.data.ortho_scale=S; cam.location=(cx,cy,5000); cam.data.clip_end=1e4
    sc.render.engine='CYCLES'; sc.cycles.samples=4; sc.cycles.use_denoising=False; sc.cycles.max_bounces=0; sc.render.resolution_x=sc.render.resolution_y=2304; sc.render.film_transparent=True; sc.view_settings.view_transform='Raw'; sc.render.image_settings.file_format='PNG'; sc.render.image_settings.color_mode='RGBA'
    for k,src in(('c',ti.outputs[0]),('n',ad.outputs[0]),('z',mr.outputs[0])):
        T.links.new(src,em.inputs[0]); sc.view_settings.view_transform='Standard' if k=='c' else 'Raw'; sc.render.image_settings.color_depth='8' if k!='z' else '16'; sc.render.filepath=O+'ort_%s_%s.png'%(out,k); bpy.ops.render.render(write_still=True)
    print('ORT',i,out,'z',z0,z1,flush=True)
