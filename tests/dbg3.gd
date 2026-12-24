extends Node3D
func _ready():
	var w := World.new(); add_child(w); await w.load_all(); await get_tree().physics_frame; await get_tree().physics_frame
	var sp := get_world_3d().direct_space_state; var tot := {}
	for id in ["marina", "downtown", "skybridge", "oldtown", "tunnel", "grand", "skybridge_r", "tunnel_r", "grand_r"]:
		var t := Track.make(id); var bad := []; var mx := 0.0
		for i in t.n:
			for lat in [-1.25, -1.0, -0.7, -0.35, 0.0, 0.35, 0.7, 1.0, 1.25]:
				var a := t.at(i, t.w[i] * lat); var h := sp.intersect_ray(PhysicsRayQueryParameters3D.create(a + Vector3.UP * 6.0, a + Vector3.DOWN * 1.0, 16)); var g := sp.intersect_ray(PhysicsRayQueryParameters3D.create(a + Vector3.UP * 0.8, a + Vector3.DOWN * 2.0, 1))
				if not h.is_empty() and not g.is_empty() and h.position.y > a.y + 0.015 and absf(lat) <= 1.0: mx = maxf(mx, h.position.y - a.y); if bad.is_empty() or bad.back() != i: bad.append(i)
		print(id, " n ", bad.size(), " max ", snappedf(mx, 0.01), " ", bad.slice(0, 30))
	OS.kill(OS.get_process_id())
