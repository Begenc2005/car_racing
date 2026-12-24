import bpy,sys,mathutils
for f in sys.argv[sys.argv.index('--')+1:]:
    bpy.ops.wm.read_factory_settings(use_empty=True); bpy.ops.import_scene.gltf(filepath=f)
    print('##',f.split('/')[-1])
    for o in bpy.context.scene.objects:
        if o.type!='MESH': continue
        bb=[o.matrix_world@mathutils.Vector(c) for c in o.bound_box]
        l=[min(v[i] for v in bb) for i in range(3)]; h=[max(v[i] for v in bb) for i in range(3)]
        print('O|%s|%d|c(%s)|s(%s)|%s'%(o.name[:26],sum(len(p.vertices)-2 for p in o.data.polygons),','.join('%.2f'%((a+b)/2) for a,b in zip(l,h)),','.join('%.2f'%(b-a) for a,b in zip(l,h)),','.join(m.name[:18] if m else '-' for m in o.data.materials)))
    for m in bpy.data.materials:
        if not m.use_nodes: continue
        b=[n for n in m.node_tree.nodes if n.type=='BSDF_PRINCIPLED']
        if b:
            b=b[0]; 
            def v(k):
                i=b.inputs[k]
                if i.is_linked:
                    n=i.links[0].from_node; return 'T:'+(n.image.name if n.type=='TEX_IMAGE' and n.image else n.type)
                x=i.default_value; return ('%.2f'%x if isinstance(x,float) else ','.join('%.2f'%c for c in list(x)[:3]))
            print('M|%s|%s|m%s|r%s|a%s|e%s*%s|t%s|cc%s|n%s'%(m.name[:24],v('Base Color'),v('Metallic'),v('Roughness'),v('Alpha'),v('Emission Color'),v('Emission Strength'),v('Transmission Weight'),v('Coat Weight'),v('Normal') if b.inputs['Normal'].is_linked else ''))
