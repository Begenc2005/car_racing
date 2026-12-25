class_name Life
extends Node3D
## Small signs of life: pigeons that scatter in front of the cars, gulls over the shore, banners on the lamp posts, drifting leaves, steam, an airship.
var birds: MultiMeshInstance3D; var gulls: MultiMeshInstance3D; var P := []; var world: World; var rng := RandomNumberGenerator.new(); var flock := []; var track: Track; var ship: Node3D; var banners: MultiMeshInstance3D; var leaves: GPUParticles3D; var steam: Array[GPUParticles3D] = []; var t := 0.0; var hint := 0.0
const N := 3; const K := 14
func _bird_mesh(s: float) -> ArrayMesh:
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for q in [[0, 0, -0.17, 0.045, 0, 0.0, -0.045, 0, 0.0], [0.045, 0, 0, 0, 0, 0.20, -0.045, 0, 0], [0.03, 0.01, -0.07, 0.34, 0.01, 0.02, 0.03, 0.01, 0.08], [-0.03, 0.01, -0.07, -0.03, 0.01, 0.08, -0.34, 0.01, 0.02], [0, 0.0, 0.16, 0.05, 0, 0.26, -0.05, 0, 0.26], [0, -0.05, 0.0, 0, 0.05, -0.08, 0, 0.02, 0.12]]:
		for i in 3: st.add_vertex(Vector3(q[i * 3], q[i * 3 + 1], q[i * 3 + 2]) * s)
	return st.commit()
func _mm(m: Mesh, n: int, sh: String, far: float) -> MultiMeshInstance3D:
	var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_custom_data = true; mm.mesh = m; mm.instance_count = n; var mi := MultiMeshInstance3D.new(); mi.multimesh = mm; var x := ShaderMaterial.new(); x.shader = load("res://shaders/%s.gdshader" % sh); mi.material_override = x; mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; mi.custom_aabb = AABB(Vector3(-1200, -50, -1200), Vector3(2400, 400, 2400)); mi.layers = 4; add_child(mi); return mi
func setup(w: World) -> void:
	world = w; rng.seed = 7; birds = _mm(_bird_mesh(1.0), N * K, "bird", 200.0); gulls = _mm(_bird_mesh(2.3), 26, "bird", 900.0)
	for i in N * K: birds.multimesh.set_instance_transform(i, Transform3D(Basis(), Vector3(0, -80, 0))); birds.multimesh.set_instance_custom_data(i, Color(rng.randf() * TAU, 17.0, 0.0, rng.randf_range(0.6, 1.3)))
	for i in 26: gulls.multimesh.set_instance_custom_data(i, Color(rng.randf() * TAU, rng.randf_range(4.5, 7.0), 0.75, rng.randf_range(2.0, 2.8)))
	for f in N: flock.append({"c": Vector3(0, -80, 0), "idx": -1, "fly": -1.0, "b": []})
	# airship
	ship = Node3D.new(); add_child(ship); var hull := MeshInstance3D.new(); var sm := SphereMesh.new(); sm.radius = 7.0; sm.height = 14.0; sm.radial_segments = 28; sm.rings = 16; hull.mesh = sm; hull.scale = Vector3(1, 1, 3.4); var m := StandardMaterial3D.new(); m.albedo_color = Color(0.82, 0.84, 0.88); m.roughness = 0.45; hull.material_override = m; ship.add_child(hull)
	for a in 4:
		var fin := MeshInstance3D.new(); var pm := PrismMesh.new(); pm.size = Vector3(6.0, 7.0, 0.35); fin.mesh = pm; var fm := StandardMaterial3D.new(); fm.albedo_color = Color(1.0, 0.33, 0.12); fm.roughness = 0.5; fin.material_override = fm; ship.add_child(fin); var bz := Basis(Vector3.BACK, a * PI * 0.5); fin.transform = Transform3D(bz * Basis(Vector3.UP, PI * 0.5), bz * Vector3(0, 5.6, 0) + Vector3(0, 0, 19.0))
	var gon := MeshInstance3D.new(); var bx := BoxMesh.new(); bx.size = Vector3(2.2, 1.8, 7.0); gon.mesh = bx; var gm := StandardMaterial3D.new(); gm.albedo_color = Color(0.05, 0.055, 0.065); gm.roughness = 0.3; gon.material_override = gm; gon.position = Vector3(0, -7.4, -2.0); ship.add_child(gon)
	for sx in [-1.0, 1.0]:
		var l := Label3D.new(); l.text = "MERIDIAN RUSH"; l.font = load("res://assets/fonts/RussoOne-Regular.ttf"); l.font_size = 160; l.pixel_size = 0.018; l.modulate = Color(1.0, 0.33, 0.12); l.outline_size = 0; l.double_sided = false; l.shaded = false; ship.add_child(l); l.rotation.y = PI * 0.5 * sx; l.position = Vector3(7.25 * sx, 0.3, 0)
	for c in ship.get_children(): if c is GeometryInstance3D: c.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; c.layers = 4
	_leaves(); _steam(); _sail()
## yachts under way in the bay and balloons over the hills
var fleet := []; var ball := []
func _sail() -> void:
	for q in [["yacht", Vector3(-60, 0.3, 640), 320.0, 95.0, 5.2], ["sail1", Vector3(230, 0.3, 560), 120.0, 60.0, 2.6], ["speedboat", Vector3(40, 0.3, 560), 260.0, 70.0, 13.0], ["sail2", Vector3(-300, 0.3, 700), 140.0, 60.0, 2.4], ["fish1", Vector3(360, 0.3, 680), 170.0, 80.0, 3.6]]:
		var mi := MeshInstance3D.new(); mi.mesh = Props.decor_mesh(q[0], 1.0); mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; mi.visibility_range_end = 1900.0; add_child(mi); fleet.append([mi, q[1] + Vector3(0, Props.DRAFT[q[0]], 0), q[2], q[3], q[4], rng.randf() * TAU, PI * 0.5 if q[0] in ["speedboat", "fish1"] else 0.0])
	var bm := Props.decor_mesh("balloon")
	for p in [Vector3(-420, 175, -640), Vector3(120, 235, -760), Vector3(470, 160, -560), Vector3(-720, 210, 120), Vector3(760, 190, 420)]:
		var mi := MeshInstance3D.new(); mi.mesh = bm; mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(mi); mi.position = p; mi.rotation.y = rng.randf() * TAU; ball.append([mi, p, rng.randf() * TAU])
func _cruise() -> void:
	for f in fleet:
		var w: float = t * f[4] / (0.5 * (f[2] + f[3])) + f[5]; var p: Vector3 = f[1] + Vector3(cos(w) * f[2], 0, sin(w) * f[3]); var d := Vector3(-sin(w) * f[2], 0, cos(w) * f[3]); f[0].position = p; f[0].rotation.y = atan2(-d.x, -d.z) + f[6]
	for b in ball: b[0].position = b[1] + Vector3(sin(t * 0.013 + b[2]) * 60.0, sin(t * 0.05 + b[2]) * 9.0, cos(t * 0.011 + b[2]) * 60.0)
func _leaves() -> void:
	leaves = GPUParticles3D.new(); var pm := ParticleProcessMaterial.new(); pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX; pm.emission_box_extents = Vector3(13, 3.0, 15); pm.gravity = Vector3(0.5, -0.9, 0.25); pm.direction = Vector3(0.4, -0.3, 0.2); pm.spread = 60.0; pm.initial_velocity_min = 0.3; pm.initial_velocity_max = 1.4; pm.angular_velocity_min = -220; pm.angular_velocity_max = 220; pm.angle_min = -180; pm.angle_max = 180; pm.scale_min = 0.5; pm.scale_max = 1.2; pm.turbulence_enabled = true; pm.turbulence_noise_strength = 1.4; pm.turbulence_noise_scale = 3.0; pm.turbulence_influence_min = 0.06; pm.turbulence_influence_max = 0.16
	var g := GradientTexture1D.new(); var gr := Gradient.new(); gr.set_color(0, Color(0.20, 0.26, 0.06)); gr.set_color(1, Color(0.42, 0.24, 0.05)); g.gradient = gr; pm.color_initial_ramp = g
	var q := QuadMesh.new(); q.size = Vector2(0.075, 0.05); var m := StandardMaterial3D.new(); m.vertex_color_use_as_albedo = true; m.cull_mode = BaseMaterial3D.CULL_DISABLED; m.shading_mode = BaseMaterial3D.SHADING_MODE_PER_VERTEX; m.roughness = 0.9; m.specular_mode = BaseMaterial3D.SPECULAR_DISABLED; q.material = m
	leaves.process_material = pm; leaves.draw_pass_1 = q; leaves.amount = 90; leaves.lifetime = 5.0; leaves.preprocess = 3.0; leaves.local_coords = false; leaves.interpolate = false; leaves.visibility_aabb = AABB(Vector3(-40, -12, -40), Vector3(80, 24, 80)); leaves.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(leaves)
func _steam() -> void:
	for i in 2:
		var p := GPUParticles3D.new(); var pm := ParticleProcessMaterial.new(); pm.direction = Vector3(0.15, 1, 0); pm.spread = 9.0; pm.initial_velocity_min = 0.7; pm.initial_velocity_max = 1.6; pm.gravity = Vector3(0.35, 0.25, 0.1); pm.scale_min = 0.7; pm.scale_max = 1.5; pm.angle_min = -180; pm.angle_max = 180; pm.anim_offset_max = 1.0; pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE; pm.emission_sphere_radius = 0.25
		var c := CurveTexture.new(); var cv := Curve.new(); cv.add_point(Vector2(0, 0.25)); cv.add_point(Vector2(1, 1)); c.curve = cv; pm.scale_curve = c; var g := GradientTexture1D.new(); var gr := Gradient.new(); gr.set_color(0, Color(1, 1, 1, 0)); gr.set_color(1, Color(1, 1, 1, 0)); gr.add_point(0.15, Color(1, 1, 1, 0.20)); gr.add_point(0.5, Color(1, 1, 1, 0.09)); g.gradient = gr; pm.color_ramp = g
		CarFX.smoke_res(); p.process_material = pm; p.draw_pass_1 = CarFX._smm; p.amount = 16; p.lifetime = 3.2; p.local_coords = false; p.interpolate = false; p.visibility_aabb = AABB(Vector3(-5, -1, -5), Vector3(10, 12, 10)); p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; p.visibility_range_end = 90.0; add_child(p); p.position = Vector3(0, -90, 0); steam.append(p)
## banners along the course and fresh flocks for a race (null: menu / none)
func start(tr: Track) -> void:
	track = tr; if banners: banners.queue_free(); banners = null
	for f in flock: f.idx = -1; f.fly = -1.0
	hint = -1.0
	if tr == null: return
	var L := []
	for nm in ["lamp1", "lamp2"]:
		for q in world.props.data.inst.get(nm, []):
			var p := Vector3(q[0], q[1], q[2]); var best := 1e9; var bi := -1
			for i in range(0, tr.n, 6): var d := tr.c[i].distance_squared_to(p); if d < best: best = d; bi = i
			if best < 420.0: L.append([p, float(q[3]), bi, nm])
	var qm := PlaneMesh.new(); qm.size = Vector2(0.78, 1.95); qm.subdivide_width = 1; qm.subdivide_depth = 7; qm.orientation = PlaneMesh.FACE_Z; banners = _mm(qm, L.size(), "banner", 260.0); (banners.material_override as ShaderMaterial).set_shader_parameter("tex", load("res://assets/tex/banners.png")); banners.layers = 1
	for i in L.size():
		var e: Array = L[i]; var a := tr.c[e[2]]; var b := tr.c[(int(e[2]) + 1) % tr.n]; var f := (b - a); f.y = 0.0; f = f.normalized(); var rt := f.cross(Vector3.UP); var side := signf((e[0] - a).dot(rt)); var bs := Basis(rt, Vector3.UP, rt.cross(Vector3.UP)); banners.multimesh.set_instance_transform(i, Transform3D(bs, (e[0] as Vector3) + rt * side * 0.52 + Vector3.UP * 4.3)); banners.multimesh.set_instance_custom_data(i, Color(float((int(e[2]) / 90) % 4), 0, 0, 0))
func _land(f: int, idx: int) -> void:
	var fl: Dictionary = flock[f]; var c := track.at(float(idx % track.n), rng.randf_range(-2.5, 2.5)); fl.c = c; fl.idx = idx % track.n; fl.fly = -1.0; fl.b = []
	for i in K: var o := Vector3(rng.randfn(0, 1.3), 0.05, rng.randfn(0, 1.9)); fl.b.append({"p": c + o, "v": Vector3.ZERO, "y": rng.randf() * TAU, "d": rng.randf() * 0.35}); _put(f, i, 0.0)
func _put(f: int, i: int, spread: float) -> void:
	var b: Dictionary = flock[f].b[i]; var k := f * K + i; var bs := Basis(Vector3.UP, b.y); if b.v.length() > 1.0: bs = Basis.looking_at(b.v.normalized(), Vector3.UP)
	birds.multimesh.set_instance_transform(k, Transform3D(bs, b.p)); var cd := birds.multimesh.get_instance_custom_data(k); cd.b = spread; birds.multimesh.set_instance_custom_data(k, cd)
func _process(dt_: float) -> void: var t0_ := Time.get_ticks_usec(); _frame(dt_); Prof.add("life.f", t0_)
func _frame(dt: float) -> void:
	if world == null or not world.ready_ok or world.studio: return
	t += dt; _cruise(); var cam := get_viewport().get_camera_3d(); if cam == null: return
	var fc: Node3D = world.follow if is_instance_valid(world.follow) else cam; var p := fc.global_position; var wet := world.env.rain; var nt: float = SkyEnv.P[world.env.cur].night if world.env.cur != "" else 0.0
	var a := t * 0.012; ship.visible = not wet; ship.position = Vector3(cos(a) * 420.0, 190.0 + sin(t * 0.1) * 4.0, sin(a) * 330.0 - 40.0); ship.rotation.y = -a + PI
	gulls.visible = nt < 0.6 and not wet
	for bl in ball: bl[0].visible = nt < 0.4 and not wet
	if gulls.visible:
		for i in 26: var h := float(i) * 2.399; var r := 18.0 + 9.0 * (i % 5); var w := (0.20 + 0.05 * (i % 4)) * (1.0 if i % 3 else -1.0); var c := Vector3(-380.0 + 260.0 * (i % 4), 24.0 + 5.0 * (i % 6), 330.0); var q := t * w + h; gulls.multimesh.set_instance_transform(i, Transform3D(Basis(Vector3.UP, -q + (0.0 if w < 0.0 else PI)) * Basis(Vector3.BACK, 0.35 * signf(w)), c + Vector3(cos(q) * r, sin(q * 1.7) * 2.0, sin(q) * r)))
	birds.visible = track != null and not wet; leaves.emitting = not wet and track != null
	if leaves.emitting: var fw := -cam.global_transform.basis.z; fw.y = 0.0; leaves.global_position = cam.global_position + fw.normalized() * 13.0 + Vector3.UP * 1.6
	if track == null: return
	hint = track.locate(p, hint); var pi := int(hint) % track.n
	for f in N:
		var fl: Dictionary = flock[f]
		if fl.idx < 0: if birds.visible: _land(f, pi + 70 + f * 60 + rng.randi() % 25)
		elif fl.fly < 0.0:
			var ah := posmod(int(fl.idx) - pi, track.n)
			if ah > track.n / 2 + 60: fl.idx = -1; continue
			for v in world.traffic.racers:
				if v.global_position.distance_squared_to(fl.c) < pow(16.0 + v.linear_velocity.length() * 0.55, 2.0): fl.fly = 0.0; if v == fc: Snd.play("sfx/whoosh.wav", -16.0, 1.7)
			if fl.fly >= 0.0: for b in fl.b: var o: Vector3 = b.p - fl.c; b.v = Vector3(o.x * 1.2 + rng.randf_range(-3, 3), rng.randf_range(4.5, 8.0), o.z * 1.2 + rng.randf_range(-3, 3)) - fc.global_transform.basis.z * rng.randf_range(2.0, 9.0)
		else:
			fl.fly += dt
			for i in K: var b: Dictionary = fl.b[i]; if fl.fly > b.d: b.v += Vector3(sin(t * 2.0 + i) * 2.0, 1.2 - b.v.y * 0.35, cos(t * 1.7 + i * 2.0) * 2.0) * dt; b.p += b.v * dt; _put(f, i, 1.0)
			if fl.fly > 6.0: fl.idx = -1
	for i in 2:
		var s := steam[i]
		if s.position.y < -50.0 or s.global_position.distance_squared_to(p) > 12000.0: var j := (pi + 30 + i * 28) % track.n; var hw := track.w[j]; s.global_position = track.at(float(j), hw * (0.72 if i == 0 else -0.72)) + Vector3.UP * 0.05; s.restart()
