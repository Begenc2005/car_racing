class_name Storms
extends Node3D
## Weather one can see coming: a wall of sand over the desert, a thunderstorm with real bolts, fog that fills the valleys.
const SAND := {"day": Color(0.70, 0.45, 0.27), "golden": Color(0.80, 0.42, 0.20), "dusk": Color(0.27, 0.165, 0.135), "night": Color(0.020, 0.015, 0.012), "overcast": Color(0.50, 0.385, 0.285)}
static func kinds(region: String) -> Array: return {"canyon": ["sand", "bolt"], "land": ["fog", "bolt"]}.get(region, ["bolt", "fog"])
var main; var world: World; var kind := ""; var t := 0.0; var k := 0.0; var phase := 0; var wait := 22.0; var pos := Vector2.ZERO; var dir := Vector2(1, 0); var at := 0.0; var dens := 0.0; var stay := 0.0; var churn := 0.0; var rng := RandomNumberGenerator.new(); var grains: GPUParticles3D; var puffs: GPUParticles3D; var gust := 0.0; var nz := FastNoiseLite.new(); var snd: AudioStreamPlayer; var bolts: Array = []; var wet := 0.0; var fogy := 0.0; var auto := true; var sun := 1.0; var said := false; var base := -999.0
func setup(m, c: Dictionary) -> Storms:
	main = m; world = m.world; kind = String(c.get("storm", "")); rng.seed = int(c.get("seed", 1)) * 13 + 5; wait = float(c.get("storm_in", rng.randf_range(16.0, 30.0))); nz.frequency = 0.35; process_mode = Node.PROCESS_MODE_PAUSABLE; add_to_group("storms")
	if Snd.has("pro/amb/storm.ogg"): snd = AudioStreamPlayer.new(); var s: AudioStreamOggVorbis = load("res://assets/audio/pro/amb/storm.ogg"); s.loop = true; snd.stream = s; snd.bus = "SFX"; snd.volume_db = -80.0; add_child(snd); snd.play()
	return self
func _exit_tree() -> void: clear()
func clear() -> void:
	var R := RenderingServer; R.global_shader_parameter_set("storm_q", Vector4(0, 300, 0, 0)); R.global_shader_parameter_set("fog_b", Vector4(0, 0.03, 0, 0)); Vehicle.wind = Vector3.ZERO
func _eye() -> Vector3: var c := get_viewport().get_camera_3d(); return c.global_position if c else Vector3.ZERO
func _process(dt: float) -> void:
	if main.race == null or main.race.state < Race.S.RUN or (main.race.rec and main.race.rec.mode != Recorder.OFF): return
	dt = minf(dt, 0.5); t += dt; churn += dt
	match kind:
		"sand": _sand(dt)
		"bolt": _bolt(dt)
		"fog": _fog(dt)
# ---------------------------------------------------------------- sand
func _sand(dt: float) -> void:
	var p := _eye(); var R := RenderingServer
	if phase == 0:
		wait -= dt; if wait > 0.0: return
		phase = 1; var f := Vector3.FORWARD; if main.race.player: f = -main.race.player.global_basis.z
		var a := atan2(f.z, f.x) + rng.randf_range(-0.7, 0.7); dir = -Vector2(cos(a), sin(a)); pos = Vector2(p.x, p.z) - dir * 2300.0; dens = 0.0; stay = rng.randf_range(42.0, 70.0); said = false
	pos += dir * 21.0 * dt; var s := (Vector2(p.x, p.z) - pos).dot(dir); dens = move_toward(dens, 1.0 if phase < 3 else 0.0, dt / (5.0 if phase < 3 else 24.0))
	if not said and s < 1500.0: said = true; main.race.event.emit("aid", {"k": "st_sand"})
	var inn := smoothstep(70.0, -120.0, s) * dens
	if phase == 1 and inn > 0.6: phase = 2
	if phase == 2: stay -= dt; if stay <= 0.0: phase = 3
	if phase == 3 and dens <= 0.0: phase = 0; wait = rng.randf_range(90.0, 170.0); clear(); _fx(0.0, p, dt); world.storm_sun = 1.0; return
	k = lerpf(k, inn, 1.0 - exp(-dt * 1.6)); var tod := world.env.cur; var c: Color = SAND.get(tod, SAND.day); var kk := lerpf(1.0, 0.80, k); base = lerpf(base, p.y - 2.0, 1.0 - exp(-dt * 0.25)) if base > -900.0 else p.y - 2.0; gust = nz.get_noise_1d(t * 1.3)
	R.global_shader_parameter_set("storm_p", Vector4(pos.x, pos.y, dir.x, dir.y)); R.global_shader_parameter_set("storm_q", Vector4(0.030 * dens * (1.0 + 0.35 * gust), 330.0, churn, k)); R.global_shader_parameter_set("storm_c", Vector4(c.r * kk, c.g * kk, c.b * kk, base)); world.storm_sun = lerpf(1.0, 0.10, k); _fx(k, p, dt)
	Vehicle.wind = Vector3(dir.x, 0, dir.y) * k * (1.1 + 1.5 * maxf(gust, -0.2)); if snd: snd.volume_db = linear_to_db(maxf(0.0002, smoothstep(700.0, 0.0, s) * dens * (0.35 + 0.65 * k) * (0.9 + 0.5 * gust) * (0.55 if main.cam.cab and main.cam.cab.on else 1.0)))
func _mk(n: int, sz: Vector2, life: float, sh: String, along: bool) -> GPUParticles3D:
	var g := GPUParticles3D.new(); g.amount = n; g.lifetime = life; g.local_coords = false; g.fixed_fps = 0; g.interpolate = false; g.visibility_aabb = AABB(Vector3(-60, -20, -60), Vector3(120, 50, 120)); g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; var m := ParticleProcessMaterial.new(); m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX; m.emission_box_extents = Vector3(24, 4.5, 24); m.gravity = Vector3.ZERO; m.spread = 4.0; m.initial_velocity_min = 17.0; m.initial_velocity_max = 30.0; m.turbulence_enabled = true; m.turbulence_noise_strength = 1.6; m.turbulence_noise_scale = 4.0; m.particle_flag_align_y = along; m.scale_min = 0.6; m.scale_max = 1.5; g.process_material = m; var q := QuadMesh.new(); q.size = sz; var mt := ShaderMaterial.new(); mt.shader = load("res://shaders/%s.gdshader" % sh); q.material = mt; g.draw_pass_1 = q; g.emitting = false; add_child(g); return g
func _fx(a: float, p: Vector3, _dt: float) -> void:
	if grains == null:
		if a < 0.02: return
		var d := int(Game.g("detail")); grains = _mk([350, 700, 1300, 2200][d], Vector2(0.006, 0.55), 1.1, "sand_grain", true); puffs = _mk([10, 18, 30, 46][d], Vector2(7.0, 4.5), 2.6, "sand_puff", false); (puffs.process_material as ParticleProcessMaterial).turbulence_enabled = false
	var v: Vector3 = main.race.player.linear_velocity if main.race.player else Vector3.ZERO
	for g in [grains, puffs]: g.emitting = a > 0.05; g.global_position = p + v * 0.55 - Vector3(dir.x, 0, dir.y) * 11.0 + Vector3.UP * 1.2; (g.process_material as ParticleProcessMaterial).direction = Vector3(dir.x, 0.02, dir.y); g.amount_ratio = clampf(a, 0.05, 1.0); ((g.draw_pass_1 as QuadMesh).material as ShaderMaterial).set_shader_parameter("amt", a)
# ---------------------------------------------------------------- thunder
func _bolt(dt: float) -> void:
	if phase == 0:
		wait -= dt; if wait < 8.0 and not said: said = true; main.race.event.emit("aid", {"k": "st_bolt"})
		if wait <= 0.0: phase = 1; at = 2.0; stay = rng.randf_range(70.0, 120.0)
	k = move_toward(k, 1.0 if phase == 1 else 0.0, dt / (16.0 if phase == 1 else 40.0)); world.storm_sun = lerpf(1.0, 0.14, k); var cl = main.climate; if is_instance_valid(cl): cl.want = 1.0 if k > 0.25 and phase == 1 else 0.0; cl.held = true
	world.set_veil(world.veil_a, lerpf(1.0, 0.34, smoothstep(0.0, 1.0, k))); Vehicle.wind = Vector3(dir.x, 0, dir.y) * k * 0.7 * maxf(nz.get_noise_1d(t * 0.9), 0.0); if snd: snd.volume_db = linear_to_db(maxf(0.0002, k * 0.22))
	if phase == 1:
		stay -= dt; at -= dt
		if at <= 0.0 and k > 0.45: at = rng.randf_range(3.5, 11.0); strike()
		if stay <= 0.0: phase = 0; wait = rng.randf_range(80.0, 150.0); said = false
	for i in range(bolts.size() - 1, -1, -1):
		var b: Array = bolts[i]; b[1] += dt; var a: float = b[1]; var l := exp(-a * 15.0) + 0.9 * exp(-absf(a - 0.13) * 30.0) + 0.5 * exp(-absf(a - 0.31) * 16.0)
		if a > 0.7: b[0].queue_free(); bolts.remove_at(i)
		else: (b[0].material_override as ShaderMaterial).set_shader_parameter("amt", l)
func strike(d := -1.0, yaw := 9.0) -> void:
	var c := get_viewport().get_camera_3d(); if c == null: return
	if d < 0.0: d = lerpf(420.0, 2600.0, pow(rng.randf(), 0.8))
	var p := c.global_position; var f := -c.global_basis.z; var a := atan2(f.z, f.x) + (rng.randf_range(-0.75, 0.75) if rng.randf() < 0.75 else rng.randf_range(-PI, PI))
	if yaw < 9.0: a = atan2(f.z, f.x) + yaw
	var g := p + Vector3(cos(a), 0, sin(a)) * d; g.y = (world as Land).height(clampf(g.x, -4090, 4090), clampf(g.z, -4090, 4090)) if world is Land else 0.0; var top := g + Vector3(rng.randf_range(-260, 260), 1050.0, rng.randf_range(-260, 260)); var mi := MeshInstance3D.new(); mi.mesh = _tree(top, g, p, d); var m := ShaderMaterial.new(); m.shader = load("res://shaders/bolt.gdshader"); m.set_shader_parameter("amt", 1.0); mi.material_override = m; mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; mi.extra_cull_margin = 3000.0; add_child(mi); bolts.append([mi, 0.0])
	var near := clampf(1.0 - d / 2800.0, 0.05, 1.0); main.amb.flash.emit(0.25 + 0.75 * near); get_tree().create_timer(d / 340.0, false).timeout.connect(func(): Snd.any("thunder", lerpf(-12.0, 2.0, near), lerpf(0.78, 1.02, near)))
func _path(a: Vector3, b: Vector3, amp: float, n: int) -> PackedVector3Array:
	var P := PackedVector3Array([a, b])
	for i in n:
		var Q := PackedVector3Array()
		for j in P.size() - 1: var m := (P[j] + P[j + 1]) * 0.5; var l := P[j].distance_to(P[j + 1]) * amp; Q.append(P[j]); Q.append(m + Vector3(rng.randfn(0, l), rng.randfn(0, l * 0.35), rng.randfn(0, l)))
		Q.append(P[-1]); P = Q
	return P
func _tree(a: Vector3, b: Vector3, eye: Vector3, d: float) -> ArrayMesh:
	var V := PackedVector3Array(); var U := PackedVector2Array(); var K := PackedColorArray(); var I := PackedInt32Array(); var w0 := clampf(d * 0.0026, 1.1, 5.0); var L := [[_path(a, b, 0.17, 7), 1.0]]; var M: PackedVector3Array = L[0][0]
	for i in rng.randi_range(7, 12): var s := rng.randi_range(8, M.size() - 20); var q := M[s]; var e := q + Vector3(rng.randfn(0, 1), -absf(rng.randfn(0.9, 0.35)), rng.randfn(0, 1)).normalized() * rng.randf_range(90.0, 420.0); var br := _path(q, e, 0.20, 5); L.append([br, rng.randf_range(0.20, 0.50)]); if rng.randf() < 0.6: var s2 := rng.randi_range(4, br.size() - 6); L.append([_path(br[s2], br[s2] + (e - q).normalized().rotated(Vector3.UP, rng.randf_range(-1.1, 1.1)) * 110.0, 0.22, 4), 0.16])
	for l in L:
		var P: PackedVector3Array = l[0]; var n := P.size()
		for i in n:
			var tg := (P[mini(i + 1, n - 1)] - P[maxi(i - 1, 0)]).normalized(); var sd := tg.cross((P[i] - eye).normalized()).normalized() * w0 * 4.0; var f := float(i) / (n - 1); var s: float = l[1] * (1.0 if l[1] > 0.9 else 1.0 - f * 0.8); var o := V.size(); V.append(P[i] - sd); V.append(P[i] + sd); U.append(Vector2(0, f)); U.append(Vector2(1, f)); K.append(Color(s, 0, 0)); K.append(Color(s, 0, 0))
			if i > 0: I.append_array([o - 2, o - 1, o, o - 1, o + 1, o])
	var A := []; A.resize(Mesh.ARRAY_MAX); A[Mesh.ARRAY_VERTEX] = V; A[Mesh.ARRAY_TEX_UV] = U; A[Mesh.ARRAY_COLOR] = K; A[Mesh.ARRAY_INDEX] = I; var me := ArrayMesh.new(); me.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, A); return me
# ---------------------------------------------------------------- fog
func _fog(dt: float) -> void:
	if phase == 0:
		phase = 1; var ys := PackedFloat32Array(); var c: PackedVector3Array = main.race.track.c if main.race.cfg.mode != "free" else PackedVector3Array([main.race.player.global_position]); for i in range(0, c.size(), maxi(1, c.size() / 200)): ys.append(c[i].y)
		ys.sort(); fogy = ys[int(ys.size() * 0.42)] + 5.0 if ys.size() > 4 else ys[0] + 10.0; if world is not Land: fogy = 9.0
	if not said: said = true; main.race.event.emit("aid", {"k": "st_fog"})
	k = move_toward(k, 1.0, dt / 14.0); var lo := smoothstep(fogy + 14.0, fogy - 6.0, _eye().y) * k; world.storm_sun = lerpf(1.0, 0.45, lo); RenderingServer.global_shader_parameter_set("storm_q", Vector4(0, 300, churn, 0)); RenderingServer.global_shader_parameter_set("fog_b", Vector4(fogy + 3.0 * sin(t * 0.05), 0.085, 0.019 * k, 0.75))
