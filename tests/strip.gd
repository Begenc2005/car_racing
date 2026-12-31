extends SceneTree
func _init():
	var v := CarVisual.new(); root.add_child(v); v.setup("meltem", {})
	for q in [["body", "lamp_tail"], ["bodyglass", "glass_red"]]:
		var n: MeshInstance3D = v.body.get_node(q[0])
		for s in n.mesh.get_surface_count():
			if String(n.mesh.surface_get_material(s).resource_name) != q[1]: continue
			var P: PackedVector3Array = n.mesh.surface_get_arrays(s)[0]; var R := {}
			for p in P: if p.z > 1.5: var k := snappedf(p.x, 0.1); var r: Array = R.get(k, [9.0, -9.0, 9.0, -9.0, 0]); R[k] = [minf(r[0], p.y), maxf(r[1], p.y), minf(r[2], p.z), maxf(r[3], p.z), r[4] + 1]
			var K := R.keys(); K.sort(); print(q, " albedo ", n.mesh.surface_get_material(s).albedo_color, " tex ", n.mesh.surface_get_material(s).albedo_texture); for k in K: print("  x %.1f y %.3f..%.3f z %.3f..%.3f n %d" % [k, R[k][0], R[k][1], R[k][2], R[k][3], R[k][4]])
	quit()
