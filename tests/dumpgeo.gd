extends Node3D
func _ready() -> void:
	for id in CarLibrary.CARS:
		var v := CarVisual.new(); add_child(v); v.setup(id, {"paint": Color.RED, "finish": 0}); _dump(v, id)
		print(id, " ", v.meta.size, " ", v.wheel_pos)
	for id in Props.traffic_types():
		var m := Props.make_car(id, Color.WHITE, false); add_child(m); _dump(m, "t_" + id); print(id, " ", Props.tmeta[id].size)
	get_tree().quit()
func _dump(root: Node3D, nm: String) -> void:
	var out := PackedVector3Array(); var inv := root.global_transform.affine_inverse()
	var L: Array = root.find_children("*", "MeshInstance3D", true, false); if root is MeshInstance3D: L.append(root)
	for mi: MeshInstance3D in L:
		if mi.mesh == null or mi.mesh is PlaneMesh or mi.visibility_range_begin > 0.0 or mi.name == "far" or (mi.has_meta("far") and mi.get_meta("far")) or not mi.visible: continue
		var x := inv * mi.global_transform
		for s in mi.mesh.get_surface_count():
			var a := mi.mesh.surface_get_arrays(s); if a.is_empty(): print("EMPTY ", mi.name); continue
			var P: PackedVector3Array = a[Mesh.ARRAY_VERTEX]; var I = a[Mesh.ARRAY_INDEX]
			if I == null or I.is_empty(): for p in P: out.append(x * p)
			else: for i in I: out.append(x * P[i])
	var f := FileAccess.open("/home/claude/ao/%s.bin" % nm, FileAccess.WRITE); f.store_buffer(out.to_byte_array()); f.close(); print("  tris ", out.size() / 3)
