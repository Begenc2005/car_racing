# blender -b -P houseraw.py -- file.blend OUTDIR dropregex targettris [voxel] : real house -> (a) full mesh for baking, (b) light mesh with its own tiled materials, (c) closed hull for the distance
import bpy,sys,re,os,numpy as np,json
from mathutils import Vector
a=sys.argv[sys.argv.index('--')+1:]; f,out,drop,target=a[0],a[1],a[2],int(a[3]); vox=float(a[4]) if len(a)>4 else .10; os.makedirs(out,exist_ok=True)
bpy.ops.wm.open_mainfile(filepath=f,use_scripts=False,load_ui=False); sc=bpy.context.scene; vl=bpy.context.view_layer
for m in bpy.data.materials:      # only the materials matter for names
    pass
dg=bpy.context.evaluated_depsgraph_get(); src=[]
for i in dg.object_instances:
    o=i.object
    if o.type not in('MESH','CURVE') or not (i.show_self or i.is_instance): continue
    n=o.original.name; mats=' '.join(m.material.name for m in o.material_slots if m.material)
    if re.search(drop,n) or re.search(drop,mats) and len(o.material_slots)==1: continue
    src.append((n,i.matrix_world.copy(),bpy.data.meshes.new_from_object(o)))
new=[]; col=bpy.data.collections.new('NEW'); sc.collection.children.link(col)
for n,mw,me in src:
    me.transform(mw); 
    if mw.determinant()<0: me.flip_normals()
    o=bpy.data.objects.new(n,me); col.objects.link(o); new.append(o)
for o in list(sc.objects):
    if o not in new: bpy.data.objects.remove(o,do_unlink=True)
def ntri(o): return sum(len(p.vertices)-2 for p in o.data.polygons)
tot=sum(ntri(o) for o in new); print('OBJ',len(new),'tris',tot,sorted([(ntri(o),o.name) for o in new],reverse=True)[:12])
mats=[]; info=[]
def up(sock,depth=0,seen=None):      # first picture feeding a socket
    seen=seen or set()
    for l in sock.links:
        n=l.from_node
        if n in seen: continue
        seen.add(n)
        if n.type=='TEX_IMAGE' and n.image: return n
        if n.type=='GROUP' and n.node_tree:
            for g in n.node_tree.nodes:
                if g.type=='TEX_IMAGE' and g.image and re.search(r'col|diff|alb|base',g.image.name,re.I): return g
        order=sorted(n.inputs,key=lambda s:0 if s.name in('Color','Image','A','B','Color1','Color2','Base Color') else 1)
        for s in order:
            if s.name in('Fac','Factor','Vector','Scale','Height') : continue
            r=up(s,depth+1,seen)
            if r: return r
def info_of(m):
    d=dict(name=m.name,col=[.6,.6,.6],rough=.7,metal=0.,img='',nrm='',rgh='',trans=0.)
    if not m.use_nodes: d['col']=list(m.diffuse_color)[:3]; return d
    b=next((n for n in m.node_tree.nodes if n.type=='BSDF_PRINCIPLED'),None)
    if not b:
        g=next((n for n in m.node_tree.nodes if n.type in('BSDF_GLASS','BSDF_GLOSSY','BSDF_DIFFUSE')),None)
        if g: d['col']=list(g.inputs['Color'].default_value)[:3]; d['trans']=1. if g.type=='BSDF_GLASS' else 0.
        t=next((n for n in m.node_tree.nodes if n.type=='TEX_IMAGE' and n.image and re.search(r'col|diff|alb|base',n.image.name,re.I)),None); d['img']=t.image.name if t else ''; return d
    d['col']=list(b.inputs['Base Color'].default_value)[:3]; d['rough']=b.inputs['Roughness'].default_value; d['metal']=b.inputs['Metallic'].default_value; d['trans']=b.inputs['Transmission Weight'].default_value; d['alpha']=b.inputs['Alpha'].default_value
    for k,s in(('img','Base Color'),('nrm','Normal'),('rgh','Roughness')):
        t=up(b.inputs[s]); 
        if t: d[k]=t.image.name
        if t and k=='img':
            mp=next((l.from_node for l in t.inputs['Vector'].links if l.from_node.type=='MAPPING'),None)
            if mp: d['map']=[list(mp.inputs['Scale'].default_value),list(mp.inputs['Location'].default_value),list(mp.inputs['Rotation'].default_value)]
            uvn=None; q=mp.inputs['Vector'] if mp else t.inputs['Vector']
            for l in q.links: d['uvsrc']=l.from_node.type+':'+l.from_socket.name+':'+getattr(l.from_node,'uv_map','')
    return d
def grab(objs,path):
    T=[];U=[];M=[];N=[]
    for o in objs:
        me=o.data; me.calc_loop_triangles(); lt=me.loop_triangles; n=len(lt)
        if not n: continue
        co=np.empty(len(me.vertices)*3,'f4'); me.vertices.foreach_get('co',co); co=co.reshape(-1,3); vi=np.empty(n*3,'i4'); lt.foreach_get('vertices',vi); li=np.empty(n*3,'i4'); lt.foreach_get('loops',li); mi=np.empty(n,'i4'); lt.foreach_get('material_index',mi); cn=np.empty(len(me.loops)*3,'f4'); me.corner_normals.foreach_get('vector',cn); cn=cn.reshape(-1,3)[li]
        uvl=next((u for u in me.uv_layers if u.active_render),me.uv_layers.active) if me.uv_layers else None
        if uvl: q=np.empty(len(me.loops)*2,'f4'); uvl.data.foreach_get('uv',q); q=q.reshape(-1,2)[li]
        else: q=np.zeros((n*3,2),'f4')
        ml=[]
        for m in (me.materials if len(me.materials) else [None]):
            nm=m.name if m else 'none'
            if nm not in mats: mats.append(nm); info.append(info_of(m) if m else dict(name='none',col=[.5,.5,.5],rough=.8,metal=0,img='',nrm='',rgh='',trans=0))
            ml.append(mats.index(nm))
        T.append(co[vi].reshape(-1,3,3)); U.append(q.reshape(-1,3,2)); M.append(np.array(ml)[np.clip(mi,0,len(ml)-1)]); N.append(cn.reshape(-1,3,3).astype('f2'))
    T=np.concatenate(T); np.savez(path,t=T,u=np.concatenate(U),m=np.concatenate(M),n=np.concatenate(N)); return T
T=grab(new,out+'/raw.npz'); lo,hi=T.reshape(-1,3).min(0),T.reshape(-1,3).max(0); print('SIZE',(hi-lo).round(2),'lo',lo.round(2))
# hull
bpy.ops.object.select_all(action='DESELECT'); hs=[]
for o in new: h=bpy.data.objects.new('h',o.data.copy()); col.objects.link(h); h.select_set(True); hs.append(h)
vl.objects.active=hs[0]; bpy.ops.object.join(); H=vl.objects.active; md=H.modifiers.new('r','REMESH'); md.mode='VOXEL'; md.voxel_size=vox; md.adaptivity=0; bpy.ops.object.modifier_apply(modifier='r'); bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.select_all(action='SELECT'); bpy.ops.mesh.separate(type='LOOSE'); bpy.ops.object.mode_set(mode='OBJECT')
ps=[o for o in bpy.context.selected_objects]; ps.sort(key=lambda o:-len(o.data.vertices)); keep=ps[:6]; [bpy.data.objects.remove(o,do_unlink=True) for o in ps[6:]]; bpy.ops.object.select_all(action='DESELECT'); [o.select_set(True) for o in keep]; vl.objects.active=keep[0]
if len(keep)>1: bpy.ops.object.join()
H=vl.objects.active; H.data.materials.clear(); n=ntri(H); md=H.modifiers.new('p','DECIMATE'); md.decimate_type='COLLAPSE'; md.ratio=min(1,2200/max(n,1)); bpy.ops.object.modifier_apply(modifier='p'); print('HULL',n,'->',ntri(H))
bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.select_all(action='SELECT'); bpy.ops.mesh.normals_make_consistent(inside=False); bpy.ops.uv.smart_project(angle_limit=1.0,island_margin=.004,area_weight=.3); bpy.ops.object.mode_set(mode='OBJECT'); mm=mats[:]; ii=info[:]; grab([H],out+'/hull.npz'); mats[:]=mm; info[:]=ii; bpy.data.objects.remove(H,do_unlink=True)
# light mesh: heavy parts are thinned, simple ones stay
heavy=[o for o in new if ntri(o)>50000]; parts=[o for o in new if ntri(o)<=50000]
for o in heavy:
    bpy.ops.object.select_all(action='DESELECT'); vl.objects.active=o; o.select_set(True)
    if len(o.data.materials)>1: bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.separate(type='MATERIAL'); bpy.ops.object.mode_set(mode='OBJECT')
    for q in list(bpy.context.selected_objects):
        n=ntri(q); mn=q.data.materials[q.data.polygons[0].material_index].name if len(q.data.materials) and len(q.data.polygons) else ''; print('PART',o.name,mn,n)
        if n>(60000 if "tudor" in out else 50000): bpy.ops.object.select_all(action='DESELECT'); vl.objects.active=q; q.select_set(True); md=q.modifiers.new('d','DECIMATE'); md.ratio=target/n; md.use_collapse_triangulate=True; bpy.ops.object.modifier_apply(modifier='d')
        parts.append(q)
new=parts
grab(new,out+'/lod0.npz'); print('LOD0',sum(ntri(o) for o in new))
for d in info:
    for k in('img','nrm','rgh'):
        im=bpy.data.images.get(d[k]) if d[k] else None
        if not im: d[k]=''; continue
        p=re.sub('[^A-Za-z0-9_.-]','_',im.name)[-60:]
        if im.packed_file: open(out+'/'+p,'wb').write(im.packed_file.data)
        d[k]=p
    print('MAT',json.dumps(d)[:330])
json.dump(info,open(out+'/mats.json','w'))
