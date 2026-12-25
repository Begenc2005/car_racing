# blender -b -P treebark.py -- DIR RMIN TRIS0 TRIS1 : trunk and limbs of a flattened tree -> two light meshes
import bpy,sys,numpy as np,bmesh
a=sys.argv[sys.argv.index('--')+1:]; d=a[0]; rmin=float(a[1]); N=[int(a[2]),int(a[3])]
z=np.load(d+'/raw.npz'); mats=list(z['mats']); keep=[i for i,m in enumerate(mats) if m in a[4].split('|')]; s=np.isin(z['m'],keep); t=z['t'][s]; u=z['u'][s]; n=len(t)
if len(a)>5:   # limb thickness: ray through the wood
    sys.path.insert(0,'/usr/local/lib/python3/dist-packages'); T=np.load(d+'/thick.npy')[s]; z0=float(a[8]) if len(a)>8 else -99; k=(T>float(a[5]))&(t[...,2].max(1)>z0); T=T[k]; t=t[k]; u=u[k]
print('in',n,'thick',len(t))
bpy.ops.wm.read_factory_settings(use_empty=True); t0_,u0_=t,u
def mk(t,u,nm):
    me=bpy.data.meshes.new(nm); me.from_pydata(t.reshape(-1,3).tolist(),[],np.arange(len(t)*3).reshape(-1,3).tolist()); uv=me.uv_layers.new(); uv.data.foreach_set('uv',u.reshape(-1).astype('f4')); o=bpy.data.objects.new(nm,me); bpy.context.scene.collection.objects.link(o); return o
o=mk(t,u,'b'); bm=bmesh.new(); bm.from_mesh(o.data); bmesh.ops.remove_doubles(bm,verts=bm.verts,dist=1e-4); bm.verts.ensure_lookup_table(); bm.faces.ensure_lookup_table()
seen=set(); drop=[]; C=0; K=[]
for v in bm.verts:
    if v.index in seen: continue
    st=[v]; seen.add(v.index); fs=set()
    while st:
        x=st.pop()
        for f in x.link_faces: fs.add(f)
        for e in x.link_edges:
            y=e.other_vert(x)
            if y.index not in seen: seen.add(y.index); st.append(y)
    A=sum(f.calc_area() for f in fs); V=abs(sum(f.verts[0].co.dot(f.normal)*f.calc_area()/3 for f in fs)); C+=1; K.append((A,len(fs)))
    P=np.array([w.co[:] for f in fs for w in f.verts]) if fs else np.zeros((1,3)); L=np.linalg.norm(P.max(0)-P.min(0)); r=A/(2*np.pi*max(L,1e-3))
    if r<rmin or A<float(a[6] if len(a)>6 else 0): drop+=list({w for f in fs for w in f.verts})
print('components',C,sorted(K,reverse=True)[:6]); bmesh.ops.delete(bm,geom=list(set(drop)),context='VERTS'); bm.to_mesh(o.data); bm.free(); base=sum(len(p.vertices)-2 for p in o.data.polygons); print('kept',base)
for k in(0,1):
    q=o.copy(); q.data=o.data.copy(); bpy.context.scene.collection.objects.link(q)
    if k==1 and len(a)>7:
        t2=t0_[T>float(a[7])]; u2=u0_[T>float(a[7])]; q=mk(t2,u2,'c'); bm=bmesh.new(); bm.from_mesh(q.data); bmesh.ops.remove_doubles(bm,verts=bm.verts,dist=1e-4); bm.to_mesh(q.data); bm.free(); w=q.modifiers.new('w','WELD'); w.merge_threshold=.03; base=len(q.data.polygons)
    m=q.modifiers.new('d','DECIMATE'); m.ratio=min(1,N[k]/base); e=q.evaluated_get(bpy.context.evaluated_depsgraph_get()).to_mesh(); e.calc_loop_triangles(); uv=e.uv_layers.active.data; P=[];U=[];Q=[]
    for t in e.loop_triangles:
        P.append([e.vertices[i].co[:] for i in t.vertices]); U.append([uv[l].uv[:] for l in t.loops]); Q.append([e.corner_normals[l].vector[:] for l in t.loops])
    np.savez(d+'/bark%d.npz'%k,t=np.array(P,'f4'),u=np.array(U,'f4'),n=np.array(Q,'f4')); print('BARK',k,len(P))
