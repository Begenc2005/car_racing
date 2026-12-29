# cliffbake.py -- id... : photogrammetry cliffs -> relief tiles. x right, y up the slope, z out of the rock; new uv; colour, normal and occlusion baked from the full scan
import bpy,sys,os,math,time,numpy as np,mathutils
D='/home/claude/assets/raw/cliff/'; O='/home/claude/build/cliff/'; os.makedirs(O,exist_ok=True); ids=sys.argv[sys.argv.index('--')+1:]; RES=2048
TRI={'168de7db':16000,'7b608818':16000,'7cd762e8':14000,'15daec44':14000,'21f15b52':13000,'54e9f861':12000,'5ad56b0e':11000,'4517ce88':12000}
for i in ids:
    t0=time.time(); bpy.ops.wm.read_factory_settings(use_empty=True)
    with bpy.data.libraries.load(D+i+'.blend') as (a,b): b.objects=a.objects
    hi=max([o for o in bpy.data.objects if o.type=='MESH'],key=lambda o:len(o.data.polygons)); sc=bpy.context.scene; sc.collection.objects.link(hi); bpy.context.view_layer.update(); M=hi.matrix_world.copy(); hi.parent=None; hi.data.transform(M); hi.matrix_world=mathutils.Matrix.Identity(4); me=hi.data
    n=len(me.vertices); V=np.empty(n*3,np.float32); me.vertices.foreach_get('co',V); V=V.reshape(-1,3); f=len(me.polygons); A=np.empty(f,np.float32); N=np.empty(f*3,np.float32); me.polygons.foreach_get('area',A); me.polygons.foreach_get('normal',N); N=N.reshape(-1,3)
    n0=(N*A[:,None]).sum(0); conf=np.linalg.norm(n0)/A.sum(); n0/=np.linalg.norm(n0); up=np.array([0,0,1.])-n0*n0[2]; flat=np.linalg.norm(up)<.35; up=np.array([0,1.,0])-n0*n0[1] if flat else up; up/=np.linalg.norm(up); sd=np.cross(up,n0); R=np.stack([sd,up,n0]); Q=V@R.T
    # rim of the sheet lies on the ground plane
    ev=np.empty(len(me.edges)*2,np.int32); me.edges.foreach_get('vertices',ev); ev=ev.reshape(-1,2); ne=len(me.loops); le=np.empty(ne,np.int32); me.loops.foreach_get('edge_index',le); cnt=np.bincount(le,minlength=len(ev)); rim=np.unique(ev[cnt==1]); z0=float(np.median(Q[rim,2])) if len(rim)>20 else float(np.percentile(Q[:,2],15)); lo,hi_=Q.min(0),Q.max(0); c=np.array([(lo[0]+hi_[0])/2,(lo[1]+hi_[1])/2,z0]); Q=(Q-c).astype(np.float32); me.vertices.foreach_set('co',Q.ravel()); me.update()
    print('CLIFF',i,'faces',f,'out',np.round(n0,2),'conf %.2f'%conf,'flat',flat,'size',np.round(hi_-lo,1),'relief',np.round(np.percentile(Q[:,2],[1,50,99]),2),flush=True)
    # materials of the scan: plain colour out, its own normal map kept
    col=nor=None
    for m in me.materials:
        for nd in m.node_tree.nodes:
            if nd.type=='TEX_IMAGE' and nd.image:
                if 'normal' in nd.image.name.lower() or '_nor' in nd.image.name.lower(): nor=nd.image
                elif col is None and ('diff' in nd.image.name.lower() or nd.image.colorspace_settings.name=='sRGB'): col=nd.image
    print('  images',col and col.name,nor and nor.name)
    mt=bpy.data.materials.new('src'); mt.use_nodes=True; T=mt.node_tree; T.nodes.clear(); ou=T.nodes.new('ShaderNodeOutputMaterial'); bs=T.nodes.new('ShaderNodeBsdfDiffuse'); em=T.nodes.new('ShaderNodeEmission'); ti=T.nodes.new('ShaderNodeTexImage'); ti.image=col; T.links.new(ti.outputs[0],em.inputs[0]); T.links.new(ti.outputs[0],bs.inputs[0])
    if nor: nor.colorspace_settings.name='Non-Color'; tn=T.nodes.new('ShaderNodeTexImage'); tn.image=nor; nm=T.nodes.new('ShaderNodeNormalMap'); T.links.new(tn.outputs[0],nm.inputs[1]); T.links.new(nm.outputs[0],bs.inputs['Normal'])
    me.materials.clear(); me.materials.append(mt)
    # light mesh
    lp=hi.copy(); lp.data=me.copy(); sc.collection.objects.link(lp); bpy.context.view_layer.objects.active=lp; [o.select_set(o==lp) for o in sc.objects]
    L=[]
    for k,tr in enumerate((TRI.get(i,9000),2200,420)):
        q=lp if k==0 else L[0].copy(); 
        if k: q.data=L[0].data.copy(); sc.collection.objects.link(q)
        bpy.context.view_layer.objects.active=q; [o.select_set(o==q) for o in sc.objects]; cur=sum(len(p.vertices)-2 for p in q.data.polygons)
        if cur>tr: md=q.modifiers.new('d','DECIMATE'); md.ratio=tr/cur; md.use_collapse_triangulate=True; bpy.ops.object.modifier_apply(modifier='d')
        if k==0:
            bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.select_all(action='SELECT'); bpy.ops.mesh.quads_convert_to_tris()
            while q.data.uv_layers: q.data.uv_layers.remove(q.data.uv_layers[0])
            # crumbs away, then one single piece of skin: laid flat from the front and relaxed until nothing is stretched much
            bpy.ops.mesh.select_all(action='DESELECT'); bpy.ops.object.mode_set(mode='OBJECT'); import bmesh
            bm=bmesh.new(); bm.from_mesh(q.data); bm.verts.ensure_lookup_table(); seen=set(); drop=[]
            for v0 in bm.verts:
                if v0 in seen: continue
                st=[v0]; seen.add(v0); comp=[v0]
                while st:
                    v1=st.pop()
                    for e1 in v1.link_edges:
                        w=e1.other_vert(v1)
                        if w not in seen: seen.add(w); st.append(w); comp.append(w)
                if len(comp)<max(60,len(bm.verts)*.02): drop+=comp
            bmesh.ops.delete(bm,geom=drop,context='VERTS'); bm.to_mesh(q.data); bm.free(); q.data.update(); uvl=q.data.uv_layers.new(name='uv'); pt=np.empty(len(q.data.vertices)*3,np.float32); q.data.vertices.foreach_get('co',pt); pt=pt.reshape(-1,3); lv=np.empty(len(q.data.loops),np.int32); q.data.loops.foreach_get('vertex_index',lv); e=pt[:,:2]; sz=(e.max(0)-e.min(0)).max(); w0=(e-e.min(0))/sz; uvl.data.foreach_set('uv',w0[lv].astype(np.float32).ravel())
            bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.select_all(action='SELECT')
            try: bpy.ops.uv.unwrap(method='MINIMUM_STRETCH',fill_holes=True,no_flip=True,iterations=30,margin=.004)
            except Exception as ee: print('  slim',ee); bpy.ops.uv.unwrap(method='ANGLE_BASED',margin=.004)
            bpy.ops.uv.select_all(action='SELECT'); bpy.ops.uv.pack_islands(rotate=True,margin=.004); bpy.ops.object.mode_set(mode='OBJECT')
        for p in q.data.polygons: p.use_smooth=True
        q.name='lod%d'%k; L.append(q)
    for p in me.polygons: p.use_smooth=True
    # bake
    sc.render.engine='CYCLES'; sc.cycles.device='CPU'; sc.cycles.use_denoising=False; bk=bpy.data.materials.new('bk'); bk.use_nodes=True; tx=bk.node_tree.nodes.new('ShaderNodeTexImage'); bk.node_tree.nodes.active=tx; L[0].data.materials.clear(); L[0].data.materials.append(bk); sc.render.bake.use_selected_to_active=True; ex=float((hi_-lo)[:2].max())*.012; sc.render.bake.cage_extrusion=ex; sc.render.bake.max_ray_distance=ex*3; sc.render.bake.margin=10
    for o in sc.objects: o.select_set(o in(hi,L[0])); o.hide_render=o not in(hi,L[0])
    bpy.context.view_layer.objects.active=L[0]
    for kind,sp,res in(('c',1,RES),('n',1,RES),('o',20,RES//2)):
        im=bpy.data.images.new('b_'+kind,res,res,alpha=False,float_buffer=False); im.colorspace_settings.name='sRGB' if kind=='c' else 'Non-Color'; tx.image=im; sc.cycles.samples=sp; T.links.new((em if kind=='c' else bs).outputs[0],ou.inputs[0])
        if kind=='o': sc.world=bpy.data.worlds.new('w'); sc.world.light_settings.distance=float((hi_-lo)[:2].max())*.12
        bpy.ops.object.bake(type={'c':'EMIT','n':'NORMAL','o':'AO'}[kind]); im.filepath_raw=O+i+'_'+kind+'.png'; im.file_format='PNG'; im.save(); print('  ',kind,round(time.time()-t0),'s',flush=True)
    out={}
    for k,q in enumerate(L):
        m=q.data; m.calc_loop_triangles(); nt=len(m.loop_triangles); lt=np.empty(nt*3,np.int32); m.loop_triangles.foreach_get('loops',lt); vi=np.empty(len(m.loops),np.int32); m.loops.foreach_get('vertex_index',vi); co=np.empty(len(m.vertices)*3,np.float32); m.vertices.foreach_get('co',co); co=co.reshape(-1,3); vn=np.empty(len(m.vertices)*3,np.float32); m.vertex_normals.foreach_get('vector',vn) if hasattr(m,'vertex_normals') else m.vertices.foreach_get('normal',vn); vn=vn.reshape(-1,3); uv=np.empty(len(m.loops)*2,np.float32); m.uv_layers[0].data.foreach_get('uv',uv); uv=uv.reshape(-1,2)
        K=np.column_stack([vi[lt],np.round(uv[lt]*8192).astype(np.int32)]); U,ix,inv=np.unique(K,axis=0,return_index=True,return_inverse=True); g=lt[ix]; out['v%d'%k]=co[vi[g]]; out['n%d'%k]=vn[vi[g]]; out['u%d'%k]=uv[g]; out['i%d'%k]=inv.reshape(-1,3).astype(np.int32); print('   lod',k,nt,'tris',len(g),'verts')
    np.savez_compressed(O+i+'.npz',size=hi_-lo,flat=flat,up=n0,rim=(Q[rim][:,:2] if len(rim) else Q[:1,:2]),**out); print('DONE',i,round(time.time()-t0),'s',flush=True)
