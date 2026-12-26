import bpy,numpy as np,math
from mathutils import Euler,Matrix
W='/home/claude/build/tree/linden/'; bpy.ops.wm.open_mainfile(filepath='/home/claude/assets/raw/trees/ec0a4334.blend')
def tri(o,ratio=1.):
    if ratio<1: m=o.modifiers.new('d','DECIMATE'); m.ratio=ratio
    me=o.evaluated_get(bpy.context.evaluated_depsgraph_get()).to_mesh(); me.calc_loop_triangles(); n=len(me.loop_triangles); co=np.empty(len(me.vertices)*3,'f4'); me.vertices.foreach_get('co',co); co=co.reshape(-1,3); vi=np.empty(n*3,'i4'); me.loop_triangles.foreach_get('vertices',vi); mi=np.empty(n,'i4'); me.loop_triangles.foreach_get('material_index',mi); return co[vi].reshape(-1,3,3),mi,[m.name if m else 'none' for m in o.data.materials]
def leafuv(t):
    q=np.round(t.reshape(-1,3)/2e-4).astype(np.int64); _,inv=np.unique(q,axis=0,return_inverse=True); f=inv.ravel().reshape(-1,3); n=f.max()+1; lab=np.arange(n)
    while 1:
        m=lab[f].min(1); l2=lab.copy(); np.minimum.at(l2,f.ravel(),np.repeat(m,3)); l2=l2[l2]
        if (l2==lab).all(): break
        lab=l2
    k=lab[f[:,0]]; uv=np.zeros((len(t),3,2),'f4')
    for i in np.unique(k):
        s=k==i; P=t[s].reshape(-1,3); c=P.mean(0); w,v=np.linalg.eigh((P-c).T@(P-c)); a=(P-c)@v[:,2]; b=(P-c)@v[:,1]
        if len(P)<9: continue
        # the wide end of a leaf is its base
        if (np.abs(b)*(a>0)).sum()>(np.abs(b)*(a<0)).sum(): a=-a
        uv[s]=np.stack([(a-a.min())/max(np.ptp(a),1e-6)*.98+.01,b/max(np.abs(b).max(),1e-6)*.49+.5],1).reshape(-1,3,2)
    return uv,k
T=[];M=[];UV=[];mats=['bark','twig','l1','l2','l3','l4']
for k in range(16):
    a=bpy.data.objects['Leaf shoot variant %02d'%k]; t,mi,mn=tri(a,.42); idx=np.array([1 if 'shoot' in x.lower() else (2+int(x[-1])-1 if 'tone' in x else -1) for x in mn])[mi]; keep=idx>=0; t=t[keep]; idx=idx[keep]; uv,_=leafuv(t)
    c=bpy.data.objects['Leaf shoot variant %02d • canopy'%k]; me=c.data; n=len(me.vertices); g=lambda nm:np.array([v.vector[:] for v in me.attributes[nm].data]); P=g('position'); O=g('Orientation'); S=g('Size'); w=np.array(c.matrix_world); print(k,len(t),n,S.min(0),S.max(0))
    for i in range(n):
        R=np.array(Euler(O[i],'XYZ').to_matrix())*S[i][None]; T.append((t.reshape(-1,3)@R.T+P[i]).astype('f4').reshape(-1,3,3)); M.append(idx); UV.append(uv)
T=np.concatenate(T);M=np.concatenate(M); print('leaf tris',len(T),T.reshape(-1,3).min(0),T.reshape(-1,3).max(0))
for m in bpy.data.materials:
    if 'tone' in m.name or 'shoot' in m.name or 'bark' in m.name:
        b=next((n for n in m.node_tree.nodes if n.type=='BSDF_PRINCIPLED'),None); print('MAT',m.name,[round(x,3) for x in m.diffuse_color], [ (i.name,[round(x,3) for x in i.default_value] if hasattr(i.default_value,'__len__') else round(i.default_value,3)) for i in b.inputs if i.name in('Base Color','Subsurface Weight','Transmission Weight')] if b else None, b.inputs['Base Color'].is_linked if b else None)
z=np.load(W+'raw.npz'); bt,bn=z['t'],z['n']; n0=np.cross(T[:,1]-T[:,0],T[:,2]-T[:,0]); n0/=np.linalg.norm(n0,axis=1)[:,None]+1e-12
np.savez(W+'raw2.npz',t=np.concatenate([bt,T]),u=np.concatenate([z['u'],np.concatenate(UV)]),n=np.concatenate([bn,np.repeat(n0[:,None],3,1).astype('f4')]),m=np.concatenate([np.zeros(len(bt),int),M]),leaf=np.concatenate([np.zeros(len(bt),bool),np.ones(len(T),bool)]),mats=np.array(mats))
