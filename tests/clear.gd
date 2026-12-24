extends Node3D
## Overhead clearance along every track: sample indices with something solid less than 8.5 m above the road.
func _ready():
	var w := World.new(); add_child(w); await w.load_all(); await get_tree().physics_frame; await get_tree().physics_frame
	var sp := get_world_3d().direct_space_state; var out := {}
	for id in Track.all():
		var t := Track.make(id); var bad := []
		for i in t.n:
			var hit := false
			for lat in [-4.0, -2.0, 0.0, 2.0, 4.0]:
				var a := t.at(i, lat); var q := PhysicsRayQueryParameters3D.create(a + Vector3.UP * 1.2, a + Vector3.UP * 8.5, 0xffffffff); q.hit_back_faces = true
				if not sp.intersect_ray(q).is_empty(): hit = true
			if hit: bad.append(i)
		out[id] = bad
	var f := FileAccess.open("/tmp/clear.json", FileAccess.WRITE); f.store_string(JSON.stringify(out)); f.close(); print("OK ", out.keys().map(func(k): return [k, out[k].size()])); OS.kill(OS.get_process_id())
