extends Node3D
func _ready():
	var w := World.new(); add_child(w); await w.load_all(); await get_tree().physics_frame; await get_tree().physics_frame
	var sp := get_world_3d().direct_space_state
	for id in ["marina", "downtown", "skybridge", "oldtown", "tunnel", "grand", "marina_r", "downtown_r", "skybridge_r", "oldtown_r", "tunnel_r", "grand_r"]:
		var t := Track.make(id); var bad := {}
		for i in t.n:
			for lat in [-0.6, -0.3, 0.0, 0.3, 0.6]:
				var W: float = t.w[i] * lat; var a := t.at(i, W) + Vector3.UP * 0.9; var b := t.at(i + 1, t.w[(i + 1) % t.n] * lat) + Vector3.UP * 0.9; var q := PhysicsRayQueryParameters3D.create(a, b, 2 | 1); q.hit_back_faces = true; var h := sp.intersect_ray(q)
				if not h.is_empty(): bad[i] = [String(h.collider.name) if h.collider else "server", snappedf(lat, 0.1), h.position.snapped(Vector3.ONE * 0.1)]
				var g := sp.intersect_ray(PhysicsRayQueryParameters3D.create(a, a + Vector3.DOWN * 2.2, 1)); if g.is_empty(): bad[i] = ["NOGROUND", lat, a.snapped(Vector3.ONE * 0.1)]
		var ceil := []
		for i in range(0, t.n, 2):
			var h2 := sp.intersect_ray(PhysicsRayQueryParameters3D.create(t.at(i) + Vector3.UP, t.at(i) + Vector3.UP * 16, 2 | 1 | 16)); if not h2.is_empty(): ceil.append([i, snappedf(h2.position.y - t.at(i).y, 0.1)])
		print(id, " ", bad, " ramps ", t.raw.ramps, " ceil ", ceil.slice(0, 2), " .. ", ceil.slice(-1), " n ", ceil.size())
	OS.kill(OS.get_process_id())
