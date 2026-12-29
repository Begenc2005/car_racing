# blender -b -P treeraw.py -- file.blend|gltf OUT leafregex ROOTregex : flatten a tree (instances included) into triangles + pictures
import bpy,sys,re,numpy as np,os
a=sys.argv[sys.argv.index('--')+1:]; f,out,lre,rre=a[:4]; only=a[4] if len(a)>4 else ''; os.makedirs(out,exist_ok=True)
if f.endswith('.blend'): bpy.ops.wm.open_mainfile(filepath=f,use_scripts=False,load_ui=False)
else: bpy.ops.wm.read_factory_settings(use_empty=True); bpy.ops.import_scene.gltf(filepath=f)
if only:
    for o in list(bpy.context.scene.objects):
        if o.type=='CURVE' and o.name!=only: o.hide_viewport=True; o.hide_render=True
dg=bpy.context.evaluated_depsgraph_get(); G=[]; C={}; T=[];U=[];M=[];N=[]; mats=[]
for i in dg.object_instances:
    o=i.object
    if o.type not in('MESH',): continue
    par=(i.parent.original.name if i.is_instance and i.parent else o.original.name)
    if not re.search(rre,par): continue
    key=(o.original.name,len(o.data.polygons) if o.type=='MESH' else -1)
    if o.type!='MESH': continue
    if key not in C:
        me=o.data; me.calc_loop_triangles(); uv=me.uv_layers.active.data if me.uv_layers else None; lt=me.loop_triangles; n=len(lt); co=np.empty(len(me.vertices)*3,'f4'); me.vertices.foreach_get('co',co); co=co.reshape(-1,3); vi=np.empty(n*3,'i4'); lt.foreach_get('vertices',vi); li=np.empty(n*3,'i4'); lt.foreach_get('loops',li); mi=np.empty(n,'i4'); lt.foreach_get('material_index',mi)
        cn=np.empty(len(me.loops)*3,'f4'); me.corner_normals.foreach_get('vector',cn); cn=cn.reshape(-1,3)[li]
        if not uv:
            at=[x for x in me.attributes if x.data_type in('FLOAT2','FLOAT_VECTOR') and x.domain in('CORNER','POINT') and x.name not in('position','.sculpt_mask') and not x.name.startswith('.')]; print('ATTR',o.original.name,[(x.name,x.data_type,x.domain) for x in me.attributes][:12])
        if uv: q=np.empty(len(me.loops)*2,'f4'); uv.foreach_get('uv',q); q=q.reshape(-1,2)[li]
        elif at:
            x=next((y for y in at if y.name.startswith('UV')),at[0]); d=2 if x.data_type=='FLOAT2' else 3; w=np.empty(len(x.data)*d,'f4'); x.data.foreach_get('vector',w); w=w.reshape(-1,d)[:,:2]; q=w[li] if x.domain=='CORNER' else w[vi]
        else: q=np.zeros((n*3,2),'f4')
        ml=[]
        for m in (me.materials if len(me.materials) else [None]):
            nm=m.name if m else 'none'
            if nm not in mats: mats.append(nm)
            ml.append(mats.index(nm))
        C[key]=(co[vi],q,np.array(ml)[np.clip(mi,0,len(ml)-1)],cn); print('S',o.original.name,n)
    p,q,m,cn=C[key]; w=np.array(i.matrix_world); T.append((p@w[:3,:3].T+w[:3,3]).astype('f4').reshape(-1,3,3)); U.append(q.reshape(-1,3,2)); M.append(m); G.append(np.full(len(m),len(G),'i4')); N.append((cn@np.linalg.inv(w[:3,:3])).astype('f2').reshape(-1,3,3))
T=np.concatenate(T);U=np.concatenate(U);M=np.concatenate(M);N=np.concatenate(N); leaf=np.array([bool(re.search(lre,m)) for m in mats])[M]
cols=[]
for m in mats:
    k=bpy.data.materials.get(m); b=next((n for n in k.node_tree.nodes if n.type=='BSDF_PRINCIPLED'),None) if k and k.use_nodes else None; cols.append(list(b.inputs['Base Color'].default_value)[:3] if b else [.5,.5,.5]); print('COL',m,[round(x,3) for x in cols[-1]], bool(b and b.inputs['Base Color'].is_linked))
print('T',len(T),'leaf',leaf.sum(),T.reshape(-1,3).min(0),T.reshape(-1,3).max(0),mats); np.savez(out+'/raw.npz',t=T,u=U,m=M,n=N,leaf=leaf,g=np.concatenate(G),mats=np.array(mats),cols=np.array(cols))
for m in bpy.data.materials:
    if m.name in mats and m.use_nodes:
        for n in m.node_tree.nodes:
            if n.type=='TEX_IMAGE' and n.image: 
                im=n.image; p=f"{out}/{re.sub('[^A-Za-z0-9_.-]','_',m.name)}__{re.sub('[^A-Za-z0-9_.-]','_',im.name)}"
                if im.packed_file: open(p,'wb').write(im.packed_file.data)
                elif os.path.exists(bpy.path.abspath(im.filepath)): open(p+os.path.splitext(im.filepath)[1],'wb').write(open(bpy.path.abspath(im.filepath),'rb').read())
                print('IMG',m.name,[l.to_socket.name for l in n.outputs[0].links],im.name)
