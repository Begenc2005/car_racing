class_name LampLights
extends Node3D
## Pool of real spot lights that jumps between the nearest street lamps: moving highlights, wet reflections, light shafts.
var L := PackedVector3Array(); var pool: Array[SpotLight3D] = []; var grid := {}; var tick := 0; var on := {}; var strength := 1.0
func setup(lamps: Array, n: int, shadows: int) -> void:
	if L.is_empty():
		for l in lamps:
			var p := Vector3(l[0], l[1], l[2]); var k := Vector2i(floori(p.x / 50.0), floori(p.z / 50.0))
			if not grid.has(k): grid[k] = []
			grid[k].append(p); L.append(p)
	for s in pool: s.queue_free()
	pool.clear(); on.clear()
	for i in n:
		var s := SpotLight3D.new(); s.spot_range = 15.0; s.spot_angle = 62.0; s.spot_angle_attenuation = 1.1; s.spot_attenuation = 1.1; s.light_color = Color(1.0, 0.72, 0.44); s.light_energy = 0.0; s.light_specular = 2.2; s.light_volumetric_fog_energy = 2.6; s.light_size = 0.12; s.shadow_enabled = i < shadows; s.shadow_blur = 1.4; s.rotation.x = -PI * 0.5; s.light_bake_mode = Light3D.BAKE_DISABLED; s.visible = false; add_child(s); pool.append(s)
func _process(dt_: float) -> void: var t0_ := Time.get_ticks_usec(); _frame(dt_); Prof.add("lamp_lights.f", t0_)
func _frame(dt: float) -> void:
	if pool.is_empty() or not visible: return
	tick += 1; var cam := get_viewport().get_camera_3d(); if cam == null: return
	if tick % 6 == 0:
		var c := cam.global_position - cam.global_basis.z * 24.0; var k := Vector2i(floori(c.x / 50.0), floori(c.z / 50.0)); var a := []
		for x in range(-1, 2):
			for z in range(-1, 2):
				for p in grid.get(k + Vector2i(x, z), []): a.append([p.distance_squared_to(c), p])
		a.sort_custom(func(u, v): return u[0] < v[0]); var want := {}
		for i in mini(a.size(), pool.size()): want[a[i][1]] = true
		for p in on.keys(): if not want.has(p): on[p].visible = false; on.erase(p)
		for p in want:
			if on.has(p): continue
			for s in pool: if not s.visible: s.visible = true; s.global_position = p - Vector3.UP * 0.15; s.light_energy = 0.0; on[p] = s; break
	for p in on: var s: SpotLight3D = on[p]; s.light_energy = move_toward(s.light_energy, 1.35 * strength, dt * 5.0)
