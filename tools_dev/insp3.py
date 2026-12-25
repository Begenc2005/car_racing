import bpy,sys,mathutils
for f in sys.argv[sys.argv.index('--')+1:]:
    bpy.ops.wm.read_factory_settings(use_empty=True); bpy.ops.import_scene.gltf(filepath=f); print('FILE',f)
    L=[]
    for o in bpy.context.scene.objects:
        if o.type!='MESH': continue
        P=[o.matrix_world@mathutils.Vector(c) for c in o.bound_box]; a=[min(p[i] for p in P) for i in range(3)]; b=[max(p[i] for p in P) for i in range(3)]
        L.append((max(y-x for x,y in zip(a,b)),o.name[:40],len(o.data.polygons),[round(y-x,2) for x,y in zip(a,b)],[round((y+x)/2,2) for x,y in zip(a,b)],[m.name[:26] for m in o.data.materials if m]))
    for r in sorted(L,key=lambda r:-r[0])[:int(__import__('os').environ.get('N','14'))]: print('  ',*r[1:])
    print('  ANIM',[(a.name,a.frame_range[:]) for a in bpy.data.actions][:4])
