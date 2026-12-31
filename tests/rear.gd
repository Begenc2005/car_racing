extends SceneTree
# rear profile of a car: for heights y the furthest z in |x| < w
func _init():
	for id in OS.get_environment("IDS").split(","):
		var v := CarVisual.new(); root.add_child(v); v.setup(id, {}); var pts := PackedVector3Array(); var pl := []
		for n in v.find_children("*", "MeshInstance3D", true, false):
			var x: Transform3D = Transform3D.IDENTITY; var q: Node = n; while q != v: x = q.transform * x; q = q.get_parent()
			for s in n.mesh.get_surface_count():
				var a: Array = n.mesh.surface_get_arrays(s); var nm := String(n.mesh.surface_get_material(s).resource_name) if n.mesh.surface_get_material(s) else "?"; if nm.begins_with("plate"): pl.append([nm, n.name, (x * (a[0][0] as Vector3)).snappedf(0.01)])
				var ix: PackedInt32Array = a[Mesh.ARRAY_INDEX] if a[Mesh.ARRAY_INDEX] else PackedInt32Array(range(a[0].size()))
				for t in range(0, ix.size(), 3): var c: Vector3 = x * ((a[0][ix[t]] + a[0][ix[t + 1]] + a[0][ix[t + 2]]) / 3.0); pts.append(c)
		print(id, " plates ", pl, " tris ", pts.size())
		for yi in range(5, 24):
			var y := yi * 0.05; var mz := -9.0
			for p in pts:
				if absf(p.x) < 0.24 and absf(p.y - y) < 0.026 and p.z > mz: mz = p.z
			print("  y %.2f z %.3f" % [y, mz])
	quit()
