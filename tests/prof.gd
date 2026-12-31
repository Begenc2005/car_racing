extends RefCounted
## the surface the wheels feel, along the driving lines of a track: steps and bumps
static func go(main, name: String, a := -1, b := -1) -> void:
	var T: Track = Track.make(name); var S: PhysicsDirectSpaceState3D = main.world.get_world_3d().direct_space_state; var st := 0.25; var bad := {}; var N := int(T.n * T.step / st); var i0 := 0; var i1 := N
	if a >= 0: i0 = int(a * T.step / st); i1 = int(b * T.step / st)
	for i in range(i0, i1, 300): main.world._tiles_near(T.at(i * st / T.step, 0.0), 130.0, true)
	for i in 4: await main.get_tree().physics_frame
	S = main.world.get_world_3d().direct_space_state
	for lane in [-2.2, 0.0, 2.2]:
		var ys := PackedFloat32Array(); var q0 := -1
		for i in range(i0, i1):
			var f := i * st / T.step; var p: Vector3 = T.at(f, lane)
			var r: Dictionary = S.intersect_ray(PhysicsRayQueryParameters3D.create(p + Vector3.UP * 1.2, p + Vector3.DOWN * 2.5, 1)); ys.append(r.position.y - p.y if not r.is_empty() else NAN)
			if a >= 0 and i % 8 == 0: print("f %.1f lane %.1f spline %.2f diff %s" % [f, lane, p.y, ys[-1]])
		# second difference over 1.5 m
		for i in range(6, ys.size() - 6):
			if is_nan(ys[i]) or is_nan(ys[i - 6]) or is_nan(ys[i + 6]): bad["nan"] = bad.get("nan", 0) + 1; continue
			var k := (ys[i + 6] - ys[i]) - (ys[i] - ys[i - 6]); var key := int((i0 + i) * st / T.step / 4.0) * 4
			if absf(k) > 0.05 and absf(k) > absf(bad.get(key, 0.0)): bad[key] = snappedf(k, 0.001)
	print("PROF ", name, " ", bad)
