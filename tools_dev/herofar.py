# blender -b -P herofar.py -- id... : a light body for cars further away (same materials, about 26k triangles)
import bpy,bmesh,sys,re,numpy as np
G='/home/claude/game/assets/cars/hero/'; ids=sys.argv[sys.argv.index('--')+1:]
W={'paint':1.0,'matte_black':.45,'gloss_black':.7,'chrome':.7,'chrome_dark':.5,'glass_dark':.35,'glass':.35,'glass_clear':.4,'lamp_tail':1.2,'lamp_head':1.2,'plate':1,'interior':.25,'interior_tan':.25,'interior_accent':.2,'dash':.25,'mech':.15,'void':.2}
for c in ids:
    bpy.ops.wm.read_factory_settings(use_empty=True); bpy.ops.import_scene.gltf(filepath=G+c+'.glb'); keep=[]; tot=0
    for nm,new,B in(('body','far',24000),('bodyglass','farglass',3200)):
        S=[o for o in bpy.context.scene.objects if o.type=='MESH' and o.name.split('.')[0]==nm]
        if not S: continue
        o=S[0]; bpy.ops.object.select_all(action='DESELECT'); o.select_set(True); bpy.context.view_layer.objects.active=o; b0=set(bpy.context.scene.objects); src=o.copy(); src.data=o.data.copy(); bpy.context.scene.collection.objects.link(src); src.name='src'; src.select_set(False)
        bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.select_all(action='SELECT'); bpy.ops.mesh.separate(type='MATERIAL'); bpy.ops.object.mode_set(mode='OBJECT'); P=[o]+[x for x in bpy.context.scene.objects if x not in b0 and x is not src]
        w=[]
        for p in P:
            m=re.sub(r'\.\d+$','',p.data.materials[p.data.polygons[0].material_index].name if len(p.data.polygons) else ''); ar=sum(f.area for f in p.data.polygons); w.append(max(ar,.02)**.6*W.get(m,.6))
        for p,q in zip(P,w):
            n0=len(p.data.polygons); t=max(int(B*q/sum(w)),24)
            bm=bmesh.new(); bm.from_mesh(p.data); bmesh.ops.remove_doubles(bm,verts=bm.verts,dist=2e-4); bm.to_mesh(p.data); bm.free(); bpy.ops.object.select_all(action='DESELECT'); p.select_set(True); bpy.context.view_layer.objects.active=p
            for it in range(3):
                n=len(p.data.polygons)
                if n<=t*1.15: break
                d=p.modifiers.new('d','DECIMATE'); d.ratio=t/n; bpy.ops.object.modifier_apply(modifier='d')
            for ds in(.004,.008,.014,.02):   # lattices and meshes: melt neighbouring points together
                if len(p.data.polygons)<=t*1.4: break
                bm=bmesh.new(); bm.from_mesh(p.data); bmesh.ops.remove_doubles(bm,verts=bm.verts,dist=ds); bmesh.ops.dissolve_degenerate(bm,edges=bm.edges,dist=1e-5); bm.to_mesh(p.data); bm.free(); n=len(p.data.polygons)
                if n>t*1.1: d=p.modifiers.new('d','DECIMATE'); d.ratio=t/n; bpy.ops.object.modifier_apply(modifier='d')
            if len(p.data.polygons)>t*1.4:   # still too heavy: thousands of tiny pieces, drop the smallest ones
                bm=bmesh.new(); bm.from_mesh(p.data); bm.faces.ensure_lookup_table(); seen=set(); I=[]
                for f in bm.faces:
                    if f.index in seen: continue
                    st=[f]; seen.add(f.index); L=[]
                    while st:
                        x=st.pop(); L.append(x)
                        for e in x.edges:
                            for y in e.link_faces:
                                if y.index not in seen: seen.add(y.index); st.append(y)
                    I.append((sum(x.calc_area() for x in L)/len(L)**.35,L))
                I.sort(key=lambda a:a[0]); n=len(bm.faces); kill=[]
                for a,L in I:
                    if n<=t*1.3 or n-len(L)<t*.5: break
                    kill+=L; n-=len(L)
                print('    islands',len(I),'faces left',n); bmesh.ops.delete(bm,geom=kill,context='FACES'); bm.to_mesh(p.data); bm.free()
            for f in p.data.polygons: f.use_smooth=True
            if p.data.has_custom_normals: bpy.ops.mesh.customdata_custom_splitnormals_clear()
            bpy.ops.object.shade_smooth_by_angle(angle=.75); own=np.empty(len(p.data.loops)*3,np.float32); p.data.corner_normals.foreach_get('vector',own); own=own.reshape(-1,3)
            tr=p.modifiers.new('t','DATA_TRANSFER'); tr.object=src; tr.use_loop_data=True; tr.data_types_loops={'CUSTOM_NORMAL'}; tr.loop_mapping='POLYINTERP_NEAREST'; bpy.ops.object.modifier_apply(modifier='t'); q=np.empty(len(p.data.loops)*3,np.float32); p.data.corner_normals.foreach_get('vector',q); q=q.reshape(-1,3); bad=(q*own).sum(1)<.80; q[bad]=own[bad]; p.data.normals_split_custom_set([tuple(float(v) for v in n) for n in q]); print('  ',c,nm,p.data.materials[p.data.polygons[0].material_index].name if len(p.data.polygons) else '-',n0,'->',len(p.data.polygons))
        bpy.data.objects.remove(src); bpy.ops.object.select_all(action='DESELECT'); [p.select_set(True) for p in P]; bpy.context.view_layer.objects.active=P[0]; bpy.ops.object.join(); j=bpy.context.view_layer.objects.active; j.name=new; j.data.name=new; keep.append(j); tot+=len(j.data.polygons)
    bpy.ops.object.select_all(action='DESELECT'); [k.select_set(True) for k in keep]
    bpy.ops.export_scene.gltf(filepath=G+c+'_far.glb',use_selection=True,export_format='GLB',export_vertex_color='ACTIVE',export_all_vertex_colors=False,export_animations=False,export_tangents=False,export_image_format='NONE'); print('FAR',c,tot)
