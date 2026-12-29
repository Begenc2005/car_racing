# curved subdivision that keeps every original point: rounds coarse outlines without shrinking the shape or opening seams
import bpy,numpy as np
def once(P,N,U):
    T=len(P); k=np.round(P.reshape(-1,3)/2e-5).astype(np.int64); _,ids=np.unique(k,axis=0,return_inverse=True); ids=ids.reshape(T,3)
    E=np.concatenate([ids[:,[0,1]],ids[:,[1,2]],ids[:,[2,0]]]); sw=E[:,0]>E[:,1]; tri=np.tile(np.arange(T),3); a=np.repeat([0,1,2],T); b=np.repeat([1,2,0],T)
    a2=np.where(sw,b,a); b2=np.where(sw,a,b); key=np.minimum(E[:,0],E[:,1])*(ids.max()+1)+np.maximum(E[:,0],E[:,1]); _,e=np.unique(key,return_inverse=True); e=e.ravel(); n=e.max()+1
    na=N[tri,a2]; nb=N[tri,b2]; pa=P[tri,a2]; pb=P[tri,b2]; cnt=np.bincount(e,minlength=n)
    S=lambda x: np.stack([np.bincount(e,x[:,i],minlength=n) for i in range(3)],1)
    ma=S(na); mb=S(nb); la=np.linalg.norm(ma,axis=1)/cnt; lb=np.linalg.norm(mb,axis=1)/cnt; ok=(la>.985)&(lb>.985)&(cnt<=2); ma/=np.linalg.norm(ma,axis=1)[:,None]+1e-9; mb/=np.linalg.norm(mb,axis=1)[:,None]+1e-9
    m=(pa+pb)/2; A=ma[e]; B=mb[e]; L=np.linalg.norm(pb-pa,axis=1); d=-((m-pa)*A).sum(1)[:,None]*A-((m-pb)*B).sum(1)[:,None]*B; d=d*.25; dl=np.linalg.norm(d,axis=1); d*=np.minimum(1,.06*L/np.maximum(dl,1e-9))[:,None]; d*=(ok[e]&((A*B).sum(1)>.55))[:,None]
    M=(m+d); M=M.reshape(3,T,3); NM=((na+nb)); NM/=np.linalg.norm(NM,axis=1)[:,None]+1e-9; NM=NM.reshape(3,T,3); UM=((U[tri,a2]+U[tri,b2])/2).reshape(3,T,2)
    f=lambda X,Y: np.concatenate([np.stack([X[:,0],Y[0],Y[2]],1),np.stack([Y[0],X[:,1],Y[1]],1),np.stack([Y[2],Y[1],X[:,2]],1),np.stack([Y[0],Y[1],Y[2]],1)])
    return f(P,M),f(N,NM),f(U,UM)
def run(o,n=2):
    me=o.data; me.calc_loop_triangles(); T=len(me.loop_triangles); lt=np.empty(T*3,np.int32); me.loop_triangles.foreach_get('loops',lt); vt=np.empty(T*3,np.int32); me.loop_triangles.foreach_get('vertices',vt); mi=np.empty(T,np.int32); me.loop_triangles.foreach_get('material_index',mi)
    v=np.empty(len(me.vertices)*3,np.float32); me.vertices.foreach_get('co',v); P=v.reshape(-1,3)[vt].reshape(T,3,3).astype(np.float64); cn=np.empty(len(me.loops)*3,np.float32); me.corner_normals.foreach_get('vector',cn); N=cn.reshape(-1,3)[lt].reshape(T,3,3).astype(np.float64)
    uv=me.uv_layers.active; U=np.zeros((T,3,2))
    if uv: u=np.empty(len(me.loops)*2,np.float32); uv.data.foreach_get('uv',u); U=u.reshape(-1,2)[lt].reshape(T,3,2).astype(np.float64)
    for _ in range(n): P,N,U=once(P,N,U); mi=np.tile(mi,4)
    K=np.concatenate([np.round(P.reshape(-1,3)/1e-5),np.round(N.reshape(-1,3)*300),np.round(U.reshape(-1,2)*2e4)],1); _,ix,inv=np.unique(K,axis=0,return_index=True,return_inverse=True); inv=inv.ravel(); t3=inv.reshape(-1,3); good=(t3[:,0]!=t3[:,1])&(t3[:,1]!=t3[:,2])&(t3[:,0]!=t3[:,2]); inv=t3[good].ravel(); mi=mi[good].astype(np.int32); U=U[good]
    used=np.unique(inv); mp=np.zeros(len(ix),np.int64); mp[used]=np.arange(len(used)); ix=ix[used]; inv=mp[inv]
    q=bpy.data.meshes.new(me.name+'_pn'); q.from_pydata(P.reshape(-1,3)[ix].tolist(),[],inv.reshape(-1,3).tolist()); ly=q.uv_layers.new(name='UVMap'); ly.data.foreach_set('uv',U.reshape(-1,2).astype(np.float32).ravel()); assert len(q.loops)==len(inv)
    for m in me.materials: q.materials.append(m)
    q.polygons.foreach_set('material_index',mi); q.polygons.foreach_set('use_smooth',[True]*len(q.polygons)); q.update(); nn=N.reshape(-1,3)[ix]; nn=nn/(np.linalg.norm(nn,axis=1)[:,None]+1e-9); q.normals_split_custom_set_from_vertices([tuple(float(c) for c in x) for x in nn]); q.update(); o.data=q; return T,len(q.polygons)
