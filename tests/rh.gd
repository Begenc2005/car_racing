extends Node3D
## visual road against collision road, along every track
func _ready():
	var w := World.new(); add_child(w); await w.load_all(); await get_tree().physics_frame; await get_tree().physics_frame
	var T := []
	for n in w.city.find_children("*", "MeshInstance3D", true, false):
		var p := String(n.get_path()); if p.contains("/road/") or p.contains("/arch") or p.contains("terrain"): T.append([n, n.global_transform * n.mesh.get_aabb(), null, p.get_slice("/", p.get_slice_count("/") - 2)])
	print("meshes ", T.size()); var S := {}
	for nm in ["downtown", "marina", "oldtown", "skybridge", "grand", "tunnel"]:
		var t := Track.make(nm); var ds := []; var worst := []
		for i in range(0, t.n, 9):
			for lat in [-4.0, 2.0, 6.0]:
				var o: Vector3 = t.xf(i, lat, 0.0).origin; var q := PhysicsRayQueryParameters3D.create(o + Vector3.UP * 2.0, o + Vector3.DOWN * 2.0, 1); var r := w.get_world_3d().direct_space_state.intersect_ray(q)
				if r.is_empty(): continue
				var best := -1e9; var bn := ""
				for e in T:
					var b: AABB = e[1]
					if o.x < b.position.x or o.x > b.end.x or o.z < b.position.z or o.z > b.end.z: continue
					if e[2] == null: e[2] = e[0].mesh.generate_triangle_mesh()
					var inv: Transform3D = e[0].global_transform.affine_inverse(); var h: Dictionary = e[2].intersect_ray(inv * (o + Vector3.UP * 1.2), Vector3.DOWN)
					if h.size(): var y: float = (e[0].global_transform * h.position).y; if y > best: best = y; bn = e[3]
				if best > -1e8: var d: float = best - r.position.y; ds.append(d); if absf(d) > 0.025: worst.append([i, lat, snappedf(d, 0.001), bn])
		ds.sort(); print(nm, " n ", ds.size(), " min ", snappedf(ds[0], 0.001), " 5% ", snappedf(ds[ds.size() / 20], 0.001), " med ", snappedf(ds[ds.size() / 2], 0.001), " 95% ", snappedf(ds[ds.size() * 19 / 20], 0.001), " max ", snappedf(ds[-1], 0.001), " bad ", worst.size(), " ", worst.slice(0, 8))
	print("RHEND"); OS.kill(OS.get_process_id())
