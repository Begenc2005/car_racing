extends SceneTree
func _init():
	for id in OS.get_environment("IDS").split(","):
		var v := CarVisual.new(); root.add_child(v); v.setup(id, {}); var D := {}
		for n in v.find_children("*", "MeshInstance3D", true, false):
			for s in n.mesh.get_surface_count():
				var m = n.mesh.surface_get_material(s); var nm := String(m.resource_name) if m else "?"; var bb: AABB = AABB(n.mesh.surface_get_arrays(s)[0][0], Vector3.ZERO)
				for p in n.mesh.surface_get_arrays(s)[0]: bb = bb.expand(p)
				if nm.contains("lamp") or nm.contains("light") or nm.contains("glass") or nm.contains("lens"): D[n.name + "/" + nm] = [bb.position.snappedf(0.01), bb.end.snappedf(0.01), n.mesh.surface_get_arrays(s)[0].size()]
		print(id); for k in D: print("   ", k, " ", D[k])
	quit()
