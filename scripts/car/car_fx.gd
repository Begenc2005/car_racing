class_name CarFX
extends Node3D
## Tyre smoke, skid marks, spray, exhaust jets, sparks, debris, glowing brakes, head lights.
var v: Vehicle; var skids: Skids; var smoke: Array[GPUParticles3D] = []; var flames: Array[MeshInstance3D] = []; var fmat: ShaderMaterial; var fpow := 0.0; var spark: GPUParticles3D; var spot: SpotLight3D; var glow: LampGlow; var dark := 0.0; var flight: OmniLight3D; var player := false; var night := 0.0; var wet := 0.0; var key := 0; var tail_l: OmniLight3D; var popn := 0; var popc := 0.0; var popf := 0.0; var thr := 0.0; var hot := 0.0
const NCOL := [[Color(1, 1, 1), Color(1, 1, 1)], [Color(0.85, 0.92, 1.0), Color(0.05, 0.25, 1.0)], [Color(0.9, 1.0, 1.0), Color(0.0, 0.8, 0.9)], [Color(1.0, 0.9, 1.0), Color(0.75, 0.05, 1.0)]]
static var _sm: ParticleProcessMaterial; static var _smm: QuadMesh; static var _spm: Mesh; static var _chm: Mesh; static var _flm: ArrayMesh
static func smoke_res() -> void:
	if _sm: return
	_sm = ParticleProcessMaterial.new(); _sm.direction = Vector3(0, 1, 0); _sm.spread = 35.0; _sm.initial_velocity_min = 0.5; _sm.initial_velocity_max = 1.8; _sm.gravity = Vector3(0, 0.5, 0); _sm.damping_min = 0.8; _sm.damping_max = 1.6; _sm.angle_min = -180; _sm.angle_max = 180; _sm.angular_velocity_min = -40; _sm.angular_velocity_max = 40; _sm.scale_min = 0.9; _sm.scale_max = 1.7; _sm.anim_offset_min = 0.0; _sm.anim_offset_max = 1.0; _sm.inherit_velocity_ratio = 0.12; _sm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE; _sm.emission_sphere_radius = 0.12
	var c := CurveTexture.new(); var cv := Curve.new(); cv.add_point(Vector2(0, 0.25)); cv.add_point(Vector2(0.3, 0.62)); cv.add_point(Vector2(1, 1)); c.curve = cv; _sm.scale_curve = c
	var g := GradientTexture1D.new(); var gr := Gradient.new(); gr.set_color(0, Color(1, 1, 1, 0.0)); gr.set_color(1, Color(1, 1, 1, 0.0)); gr.add_point(0.08, Color(1, 1, 1, 0.30)); gr.add_point(0.45, Color(1, 1, 1, 0.17)); g.gradient = gr; _sm.color_ramp = g
	_smm = QuadMesh.new(); _smm.size = Vector2(2.6, 2.6); var m := ShaderMaterial.new(); m.shader = load("res://shaders/smoke.gdshader"); m.set_shader_parameter("tex", load("res://assets/fx/smoke6.png")); _smm.material = m
	var qm := QuadMesh.new(); qm.size = Vector2(1, 1); var sm := ShaderMaterial.new(); sm.shader = load("res://shaders/spark.gdshader"); qm.material = sm; _spm = qm
	var bm := BoxMesh.new(); bm.size = Vector3(1, 1, 1); _chm = bm
	# exhaust jet: one long quad and nine soft discs behind each other
	var V := PackedVector3Array(); var U := PackedVector2Array(); var T := PackedVector2Array(); var I := PackedInt32Array()
	for k in 10:
		var o := V.size()
		for c2 in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]: V.append(Vector3(c2.x - 0.5, c2.y, 0)); U.append(c2); T.append(Vector2(0.0, 1.0) if k == 0 else Vector2((k - 1) / 8.0, 0.0))
		I.append_array([o, o + 1, o + 2, o, o + 2, o + 3])
	var A := []; A.resize(Mesh.ARRAY_MAX); A[Mesh.ARRAY_VERTEX] = V; A[Mesh.ARRAY_TEX_UV] = U; A[Mesh.ARRAY_TEX_UV2] = T; A[Mesh.ARRAY_INDEX] = I; _flm = ArrayMesh.new(); _flm.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, A); _flm.custom_aabb = AABB(Vector3(-0.4, -0.2, -0.4), Vector3(0.8, 3.0, 0.8))
var spm: ShaderMaterial; var chip: GPUParticles3D; var chm: ShaderMaterial; var glass: GPUParticles3D; var gym: ShaderMaterial; var scrape: GPUParticles3D; var scm: ShaderMaterial
func _burst(n: int, life: float, mesh: Mesh, expl: float) -> Array:
	var p := GPUParticles3D.new(); var m := ShaderMaterial.new(); m.shader = load("res://shaders/spark_p.gdshader"); p.process_material = m; p.draw_pass_1 = mesh; p.amount = n; p.lifetime = life; p.one_shot = expl > 0.0; p.explosiveness = expl; p.emitting = false; p.local_coords = false; p.interpolate = false; p.fixed_fps = 0; p.visibility_aabb = AABB(Vector3(-25, -8, -25), Vector3(50, 20, 50)); p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(p); return [p, m]
func setup(car: Vehicle, sk: Skids, is_player: bool, k: int) -> CarFX:
	v = car; skids = sk; player = is_player; key = k * 8; smoke_res()
	for i in 2:
		var p := GPUParticles3D.new(); p.process_material = _sm; p.draw_pass_1 = _smm; p.amount = ([52, 60, 76, 96, 76][clampi(int(Game.s.preset), 0, 4)] if player else 26); p.lifetime = 1.9 if player else 1.3; p.local_coords = false; p.emitting = false; p.visibility_aabb = AABB(Vector3(-25, -3, -25), Vector3(50, 14, 50)); p.interpolate = false; p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; v.add_child(p); p.position = v._wp[2 + i] - Vector3(0, v._r[2] * 0.7, 0); smoke.append(p)
	fmat = ShaderMaterial.new(); fmat.shader = load("res://shaders/flame.gdshader"); fmat.set_shader_parameter("noise_tex", load("res://assets/tex/noise.png")); var L: float = v.vis.meta.size[1] * 0.5
	var ex: Array = v.vis.meta.get("ex", [0.42, 0.36, L - 0.06])
	for i in 2:
		var mi := MeshInstance3D.new(); mi.mesh = _flm; mi.material_override = fmat; mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; v.vis.body.add_child(mi); mi.position = Vector3(-ex[0] if i == 0 else ex[0], ex[1], ex[2] + 0.02); mi.rotation.x = deg_to_rad(86); mi.visible = false; flames.append(mi)
	var q: Array = _burst(90 if player else 26, 0.95, _spm, 0.92); spark = q[0]; spm = q[1]
	q = _burst(110 if player else 24, 0.60, _spm, 0.0); scrape = q[0]; scm = q[1]; scm.set_shader_parameter("spread", 0.42); scm.set_shader_parameter("vmin", 3.0); scm.set_shader_parameter("vmax", 11.0)
	if player:
		var cm := ShaderMaterial.new(); cm.shader = load("res://shaders/chip.gdshader"); cm.set_shader_parameter("paint", v.vis.paint_mat.get_shader_parameter("base_color") if v.vis.paint_mat and v.vis.paint_mat.get_shader_parameter("base_color") != null else Color(0.1, 0.1, 0.1)); q = _burst(34, 2.2, _chm, 0.96); chip = q[0]; chm = q[1]; chip.material_override = cm
		var gm := ShaderMaterial.new(); gm.shader = cm.shader; gm.set_shader_parameter("glass", 1.0); q = _burst(90, 1.8, _chm, 0.96); glass = q[0]; gym = q[1]; glass.material_override = gm
		for cq in [chm, gym]: cq.set_shader_parameter("bounce", 0.42); cq.set_shader_parameter("drag", 0.5); cq.set_shader_parameter("vmax", 7.0); cq.set_shader_parameter("vmin", 0.8); cq.set_shader_parameter("spread", 0.9)
	if player:
		spot = SpotLight3D.new(); spot.spot_range = 75.0; spot.spot_angle = 34.0; spot.spot_attenuation = 0.8; spot.spot_angle_attenuation = 1.3; spot.light_color = Color(0.92, 0.96, 1.0); spot.light_energy = 0.0; spot.light_specular = 0.18; spot.shadow_enabled = int(Game.g("lights")) > 2; spot.light_volumetric_fog_energy = 1.8; v.add_child(spot); spot.position = Vector3(0, 0.72, -L + 0.1); spot.rotation.x = deg_to_rad(-9.0)
		flight = OmniLight3D.new(); flight.omni_range = 5.0; flight.light_specular = 0.4; flight.light_energy = 0.0; v.add_child(flight); flight.position = Vector3(0, 0.5, L + 0.45)
	var lh: Array = v.vis.meta.get("lh", [0.7, 0.6, -L]); var lt: Array = v.vis.meta.get("lt", [0.7, 0.8, L]); glow = LampGlow.make(v, Vector3(lh[0], lh[1], lh[2] - 0.12), Vector3(lt[0], lt[1], lt[2] + 0.10))
	lampl = OmniLight3D.new(); lampl.omni_range = 7.5; lampl.omni_attenuation = 0.6; lampl.light_color = Color(1.0, 0.70, 0.42); lampl.light_cull_mask = 2; lampl.light_energy = 0.0; lampl.light_size = 0.25; add_child(lampl); lampl.visible = false
	if _gm == null: _gm = (load("res://assets/tex/groundmap.png") as Texture2D).get_image(); if _gm and _gm.is_compressed(): _gm.decompress()
	v.hit.connect(_on_hit); v.shifted.connect(func(u): if u and v.spec.idle > 0.0 and v.throttle > 0.8 and v.nitro_on == 0 and randf() < 0.75: popf = randf_range(0.6, 1.0))
	return self
func pop_now(a: float) -> void: popf = clampf(0.6 + a * 0.6, 0.6, 1.2)
var in_tun := false; var lampl: OmniLight3D; static var _gm: Image; var lk := 0.0
static func lamp(p: Vector3) -> float:
	if _gm == null or _gm.is_empty(): return 0.0
	var w := _gm.get_width(); var h := _gm.get_height(); var c := _gm.get_pixel(clampi(int((p.x / 2200.0 + 0.5) * w), 0, w - 1), clampi(int((p.z / 2200.0 + 0.5) * h), 0, h - 1)); return c.g * c.g * 2.0 * exp(-maxf(p.y - (c.r * 80.0 - 10.0) - 1.0, 0.0) * 0.13)
const HEAD := 1.0
func _v4(a: Vector3) -> Vector4: return Vector4(a.x, a.y, a.z, 0.0)
func _exit_tree() -> void: if player: RenderingServer.global_shader_parameter_set("head_p", Vector4.ZERO)
var dns := [0.2, 0.2]; var spr: GPUParticles3D; var sprm: ShaderMaterial; static var _sprd: ShaderMaterial; static var _cam_v := Vector3.ZERO
## dust from loose ground, in the colour of what lies there; wet ground throws clods instead of clouds
const DUST := {"gravel": Vector3(0.62, 0.55, 0.46), "scree": Vector3(0.58, 0.56, 0.52), "dirt": Vector3(0.40, 0.30, 0.21), "grass": Vector3(0.44, 0.40, 0.26), "sand": Vector3(0.80, 0.70, 0.54), "rock": Vector3(0.52, 0.51, 0.49), "snow": Vector3(1.0, 1.0, 1.04), "pack": Vector3(1.0, 1.0, 1.04)}
## how deep a tyre sinks in: these leave a rut
const PRINT := {"snow": 0.95, "pack": 0.52, "sand": 0.80, "dirt": 0.50, "gravel": 0.34, "scree": 0.30, "grass": 0.26}
var dust: Array[GPUParticles3D] = []; var dmat: Array[ShaderMaterial] = []; var dlv := [0.0, 0.0]; static var _dm: ParticleProcessMaterial
func _mk_dust() -> void:
	if _dm == null: _dm = _sm.duplicate(); _dm.initial_velocity_min = 0.6; _dm.initial_velocity_max = 2.6; _dm.gravity = Vector3(0.25, -0.25, 0.1); _dm.damping_min = 1.0; _dm.damping_max = 2.4; _dm.scale_min = 1.0; _dm.scale_max = 2.3; _dm.inherit_velocity_ratio = 0.22; _dm.spread = 55.0
	for i in 2:
		var p := GPUParticles3D.new(); p.process_material = _dm; var q: QuadMesh = _smm.duplicate(); var m: ShaderMaterial = _smm.material.duplicate(); q.material = m; p.draw_pass_1 = q; p.amount = [54, 64, 84, 110, 84][clampi(int(Game.s.preset), 0, 4)] if player else 30; p.lifetime = 2.4 if player else 1.8; p.local_coords = false; p.emitting = false; p.visibility_aabb = AABB(Vector3(-40, -4, -40), Vector3(80, 18, 80)); p.interpolate = false; p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; v.add_child(p); p.position = v._wp[2 + i] - Vector3(0, v._r[2] * 0.6, 0); dust.append(p); dmat.append(m)
func _dust(dt: float) -> void:
	var sv := v.linear_velocity.length(); var ls: String = v.surface[2]
	if v.contact[2] and DUST.has(ls) and ls != "rock":     # a few kilometres of gravel and the paint has another colour; asphalt in the rain washes it off again
		var mc: Vector3 = DUST[ls]; if v.vis: v.vis.set_mud(v.vis.mud + dt * clampf(sv / 30.0, 0.0, 1.5) * (0.022 if ls == "gravel" else 0.034) * (1.0 + 1.6 * wet) * (1.0 - 0.6 * v.vis.mud), Color(mc.x, mc.y, mc.z) * 0.82)
	elif Vehicle.wind.length_squared() > 0.8 and v.vis: v.vis.set_mud(minf(v.vis.mud + dt * 0.010, 0.75), Color(0.66, 0.50, 0.34) * 0.82)      # a sandstorm dusts everything
	elif wet > 0.5 and v.vis and v.vis.mud > 0.0: v.vis.set_mud(v.vis.mud - dt * 0.006 * clampf(sv / 20.0, 0.2, 1.5))
	for i in 2:
		var w := 2 + i; var sf: String = v.surface[w]; var on: bool = v.contact[w] and DUST.has(sf) and sv > 3.5
		if on and dust.is_empty(): _mk_dust()
		if dust.is_empty(): return
		var t := (clampf(sv / 32.0, 0.0, 1.0) * 0.55 + clampf((float(v.slip[w]) - 0.8) * 0.5, 0.0, 0.8)) * (1.0 - 0.88 * wet) * (0.35 if sf in ["grass", "rock"] else 1.0) if on else 0.0
		dlv[i] = lerpf(dlv[i], t, 1.0 - exp(-dt * 6.0)); dust[i].emitting = on and dlv[i] > 0.04; dust[i].amount_ratio = clampf(0.4 + dlv[i], 0.3, 1.0); dust[i].set_instance_shader_parameter("dn", clampf(dlv[i] * 0.95, 0.0, 0.9)); dust[i].set_instance_shader_parameter("gy", v.global_position.y)
		if on: dmat[i].set_shader_parameter("tint", DUST[sf])
func _spray() -> void:
	if _sprd == null: _sprd = ShaderMaterial.new(); _sprd.shader = load("res://shaders/spray.gdshader"); _sprd.set_shader_parameter("tex", load("res://assets/fx/spray.png"))
	var qm := QuadMesh.new(); qm.size = Vector2(1, 1); qm.material = _sprd; sprm = ShaderMaterial.new(); sprm.shader = load("res://shaders/spray_p.gdshader")
	sprm.set_shader_parameter("whl", Vector3(absf(v._wp[2].x), v._wp[0].z, v._wp[2].z)); spr = GPUParticles3D.new(); spr.process_material = sprm; spr.draw_pass_1 = qm
	spr.amount = [128, 150, 180, 220, 180][clampi(int(Game.s.preset), 0, 4)] if player else [48, 56, 70, 90, 70][clampi(int(Game.s.preset), 0, 4)]; spr.lifetime = 1.0; spr.local_coords = false; spr.emitting = false; spr.interpolate = false; spr.fixed_fps = 0
	spr.visibility_aabb = AABB(Vector3(-14, -3, -6), Vector3(28, 10, 44)); spr.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; v.add_child(spr)
func set_env(n: float, w: float) -> void:
	if w > 0.5 and spr == null: _spray()
	if player and n <= 0.2: RenderingServer.global_shader_parameter_set("head_p", Vector4.ZERO)
	night = n; wet = w; v.set_wet(w)
	dark = LampGlow.dark(n, w); lampl.visible = n > 0.3
func _on_hit(s: float, p: Vector3, _o: Node) -> void:
	Prof.mark("hit%d" % int(s))
	if s > 3.5:
		var q := v.vis.body.global_transform.affine_inverse() * p; var hx: float = v.vis.meta.size[0] * 0.5; var hz: float = v.vis.meta.size[1] * 0.5; v.vis.dent(Vector3(clampf(q.x, -hx, hx), clampf(q.y, 0.3, v.vis.meta.size[2]), clampf(q.z, -hz, hz)), clampf((s - 3.0) * 0.007, 0.012, 0.09))
	if s > 12.0 and randf() < clampf((s - 8.0) / 16.0, 0.2, 0.9): v.vis.crack((v.global_transform.affine_inverse() * p).z < 0.0, s)
	if s > 2.0: _throw(spark, spm, p, s)
	if player and s > 7.0:
		_throw(chip, chm, p, s)
		if s > 11.0: _throw(glass, gym, p, s)
func _throw(p: GPUParticles3D, m: ShaderMaterial, at: Vector3, s: float) -> void:
	var out := v.global_position + Vector3.UP * 0.6 - at; var d := (v.scr_d * 0.8 + out.normalized() * 0.5 + Vector3.UP * 0.5) if v.scr_v > 3.0 else (out.normalized() + Vector3.UP * 0.8)
	m.set_shader_parameter("dir", d); m.set_shader_parameter("base_v", v.linear_velocity * 0.6); m.set_shader_parameter("floor_y", v.global_position.y); p.global_position = at; p.amount_ratio = clampf(s / 14.0, 0.25, 1.0); p.restart(); p.emitting = true
func _physics_process(dt_: float) -> void: var t0_ := Time.get_ticks_usec(); _phys(dt_); Prof.add("car_fx.p", t0_)
func _phys(_dt: float) -> void:
	if v == null: return
	for i in 2:
		var w := 2 + i; var s := 0.0; var vl := v.linear_velocity.length()
		if v.contact[w]:
			s = clampf((v.slip[w] - 1.35) * 0.55, 0.0, 1.0) * clampf(vl / 6.0 + v.slip_long[w] * 0.3, 0.0, 1.0)
			if v.drift: s = maxf(s, 0.75)
			if v.surface[w] == "ice": s *= 0.1
			if DUST.has(v.surface[w]): s *= 0.0 if v.surface[w] != "gravel" else 0.15
		if wet > 0.5: smoke[i].emitting = s > 0.6; smoke[i].amount_ratio = 0.6; smoke[i].set_instance_shader_parameter("dn", 0.25); s *= 0.25
		else: smoke[i].emitting = s > 0.12; smoke[i].amount_ratio = 0.7 + 0.3 * clampf(s, 0.0, 1.0); dns[i] = move_toward(dns[i], clampf(s * 1.1, 0.12, 1.0), _dt * 2.5); smoke[i].set_instance_shader_parameter("dn", dns[i])
		if skids: skids.mark(key + w, v.cpoint[w], v.cnormal[w], 0.27, s * 0.8 if v.contact[w] else 0.0)
	_dust(_dt); _ruts(vl_())
	if spr:
		var sv := v.linear_velocity.length(); var gr: bool = v.contact[2] or v.contact[3]; spr.emitting = gr and sv > 6.0 and not in_tun
		if spr.emitting: spr.amount_ratio = clampf(sv / 45.0, 0.25, 1.0); sprm.set_shader_parameter("pw", smoothstep(6.0, 52.0, sv)); sprm.set_shader_parameter("base_v", v.linear_velocity); sprm.set_shader_parameter("pud", Vector4(v.pud[0], v.pud[1], v.pud[2], v.pud[3]))
	if scrape:
		var on := v.scr_v > 5.0; scrape.emitting = on
		if on: scrape.global_position = v.scr_p; scrape.amount_ratio = clampf(v.scr_v / 45.0, 0.12, 1.0); scm.set_shader_parameter("dir", v.scr_d * 0.9 + v.scr_n * 0.35 + Vector3.UP * 0.25); scm.set_shader_parameter("base_v", v.linear_velocity * 0.35); scm.set_shader_parameter("floor_y", v.global_position.y)
	for i in 2:
		if player and skids: skids.mark(key + i, v.cpoint[i], v.cnormal[i], 0.22, clampf((v.slip[i] - 1.5) * 0.5, 0.0, 0.7) if v.contact[i] else 0.0)
func vl_() -> float: return v.linear_velocity.length()
func _ruts(vl: float) -> void:
	var T: Tracks = world_tracks; if T == null or not is_instance_valid(T): return
	if player: T.follow(v.global_position)
	elif v.global_position.distance_squared_to(Vector3(T.mid.x, v.global_position.y, T.mid.y)) > 160.0 * 160.0: return
	for i in 4:
		var k: float = PRINT.get(v.surface[i], 0.0) if v.contact[i] else 0.0
		if k <= 0.0 or vl < 0.3: T.lift(key + i); continue
		k *= 1.0 + (0.35 if wet > 0.5 and v.surface[i] in ["dirt", "grass", "gravel"] else 0.0) + clampf((v.slip[i] - 1.0) * 0.25, 0.0, 0.35); T.mark(key + i, v.cpoint[i], 0.26 if not v.offroad() else 0.31, minf(k, 1.0))
static var world_tracks: Tracks
func _process(dt_: float) -> void: var t0_ := Time.get_ticks_usec(); _frame(dt_); Prof.add("car_fx.f", t0_)
func _frame(dt: float) -> void:
	if v == null: return
	_lamps(dt); if player: _wear(dt)
	var tp := v.global_position; var tn := tp.z < -903.0 and absf(tp.x) < 262.0 and tp.y > 38.0 and tp.y < 50.0   # inside the mountain: ceiling lamps sweep over the car one after another
	if tn != in_tun: in_tun = tn; lampl.visible = tn or night > 0.3; lampl.light_color = Color(0.94, 0.97, 1.0) if tn else Color(1.0, 0.70, 0.42); lampl.omni_range = 17.0 if tn else 7.5; lampl.omni_attenuation = 0.35 if tn else 0.6; lampl.light_specular = 1.6 if tn else 0.5; lampl.light_size = 0.5 if tn else 0.25
	if tn: var gt := v.shown(); var ph := fposmod(gt.origin.x / 8.8, 1.0); var u := ph - 0.5; lampl.global_position = gt.origin + Vector3(-u * 8.8, 6.6, 3.4 * signf(gt.basis.z.x)); lampl.light_energy = (0.35 + 1.0 * pow(cos(u * PI), 2.0)) * (1.0 if night < 0.5 else 0.45)
	elif lampl.visible: var g := v.shown(); lk = lerpf(lk, lamp(g.origin), 1.0 - exp(-dt * 14.0)); lampl.global_position = g.origin + Vector3.UP * 4.6 - g.basis.z * 1.6 * sin(v.odo * 0.21) + g.basis.x * 1.8; lampl.light_energy = (lk * 1.5 + 0.12) * night
	# overrun crackle: rivals throw a flame now and then, the player's follow the sound (pop_now)
	var hr: float = v.rpm / v.spec.red; popf = maxf(popf - dt * 11.0, 0.0)
	if not player and v.spec.idle > 0.0:
		hot = lerpf(hot, 1.0 if v.throttle > 0.85 and hr > 0.6 else 0.0, dt * 1.6); popc -= dt
		if thr > 0.8 and v.throttle < 0.25 and v.shift_t <= 0.0 and hot > 0.4 and hr > 0.55: popn = randi_range(2, 5); popc = 0.06
		thr = v.throttle if v.throttle < thr else lerpf(thr, v.throttle, minf(dt * 8.0, 1.0))
		if popn > 0 and popc <= 0.0: popn -= 1; popc = randf_range(0.05, 0.16); popf = randf_range(0.7, 1.15); if v.global_position.distance_squared_to(get_viewport().get_camera_3d().global_position) < 2500.0 and randf() < 0.6: Snd.at("pop", v.global_position, -4.0, randf_range(0.9, 1.2))
	var tgt: float = [0.0, 0.85, 1.0, 1.25][v.nitro_on]; fpow = move_toward(fpow, tgt, dt * 7.0); var on := fpow > 0.02; var pp := popf > 0.02 and not on
	for f in flames: f.visible = on or pp
	if on:
		var c: Array = NCOL[maxi(v.nitro_on, 1)]; fmat.set_shader_parameter("power", fpow); fmat.set_shader_parameter("core", c[0]); fmat.set_shader_parameter("edge", c[1])
		fmat.set_shader_parameter("len", [0.7, 0.85, 1.25, 1.8][v.nitro_on] * (0.4 + 0.6 * fpow)); fmat.set_shader_parameter("rad", [0.06, 0.075, 0.085, 0.10][v.nitro_on])
		if flight: flight.light_color = c[1].lerp(Color.WHITE, 0.3); flight.light_energy = fpow * lerpf(0.14, 0.75, clampf(night * 1.2, 0.0, 1.0))
	elif pp:
		fmat.set_shader_parameter("power", popf); fmat.set_shader_parameter("core", Color(1.0, 0.92, 0.75)); fmat.set_shader_parameter("edge", Color(1.0, 0.34, 0.06)); fmat.set_shader_parameter("len", 0.16 + 0.30 * popf); fmat.set_shader_parameter("rad", 0.085 + 0.03 * popf)
		if flight: flight.light_color = Color(1.0, 0.55, 0.2); flight.light_energy = popf * 1.3
	elif flight: flight.light_energy = 0.0
	if player:
		v.vis.heat = v.btemp
		if hk > 0.01:
			var fx := v.global_transform; var fw := -fx.basis.z; RenderingServer.global_shader_parameter_set("head_p", Vector4(0, 0, 0, HEAD * maxf(smoothstep(0.2, 1.0, night), 0.10) * 0.85 * hk) + _v4(fx * Vector3(0, 0.66, 0.15 - float(v.vis.meta.size[1]) * 0.5))); RenderingServer.global_shader_parameter_set("head_d", _v4(fw) + Vector4(0, 0, 0, hb)); beam = true
		elif beam: beam = false; RenderingServer.global_shader_parameter_set("head_p", Vector4.ZERO)
		if spot:
			spot.visible = hk > 0.01 and night > 0.05
			if spot.visible: spot.light_energy = (1.5 if Tyre.ground.is_valid() else 2.7) * maxf(smoothstep(0.35, 1.0, night), 0.06) * hk * (1.0 + 0.7 * hb); spot.spot_range = 75.0 + 75.0 * hb; spot.rotation.x = deg_to_rad(-9.0 + 5.5 * hb)
	for p in smoke: p.set_instance_shader_parameter("gy", v.global_position.y)
	if player: _cam_v = v.linear_velocity
	if spr:
		var gx := v.shown(); var bl := v.in_brake > 0.1 and not v.rev and v.enabled
		spr.set_instance_shader_parameter("gy", gx.origin.y); spr.set_instance_shader_parameter("cv", _cam_v); spr.set_instance_shader_parameter("tl", _v4(gx * Vector3(0, 0.72, float(v.vis.meta.size[1]) * 0.5 + 0.1)) + Vector4(0, 0, 0, (0.055 * hk) + (0.22 if bl else 0.0)))
	var bk := v.in_brake > 0.1 and not v.rev and v.enabled; glow.power(0.0 if player else dark * hk, dark * (2.8 if bk else hk), 1.0 if v.grounded >= 2 and v.global_transform.basis.y.y > 0.93 else 0.0)
	v.vis.set_lights(hk, 1.0 if (v.in_brake > 0.1 and not v.rev and v.enabled) else 0.0, v.rev and v.in_brake > 0.1, blink, v.lamps != 1, hb)
## head lamps: by themselves when it gets dark, off, on; main beam; hazard lights.  They fade like real lamps do
var hk := 0.0; var hb := 0.0; var blink := 0.0; var bt := 0.0; var beam := false; var bl4: Array[MeshInstance3D] = []; static var _bq: QuadMesh; static var _bm: ShaderMaterial
func _lamps(dt: float) -> void:
	var want := (night > 0.2 or in_tun) if v.lamps == 0 else v.lamps == 2
	hk = move_toward(hk, 1.0 if want else 0.0, dt * 7.0); hb = move_toward(hb, 1.0 if v.high and want else 0.0, dt * 8.0)
	var was := blink
	if v.hazard or v.sig != 0: bt = fposmod(bt + dt, 0.76); blink = move_toward(blink, 1.0 if bt < 0.40 else 0.0, dt * 12.0)
	else: bt = 0.0; blink = move_toward(blink, 0.0, dt * 12.0)
	if player and (v.hazard or v.sig != 0) and (was < 0.05 and blink >= 0.05 or was > 0.95 and blink <= 0.95): Snd.ui("tick", -17.0, 0.75 if blink > was else 0.62)
	if blink <= 0.001 and bl4.is_empty(): return
	if bl4.is_empty():
		if _bq == null: _bq = QuadMesh.new(); _bq.size = Vector2.ONE; _bm = ShaderMaterial.new(); _bm.shader = load("res://shaders/blink.gdshader")
		var lh: Array = v.vis.meta.get("lh", [0.7, 0.6, -2.0]); var lt: Array = v.vis.meta.get("lt", [0.7, 0.8, 2.0])
		for i in 4: var L: Array = lh if i < 2 else lt; var m := MeshInstance3D.new(); m.mesh = _bq; m.material_override = _bm; m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; m.position = Vector3((float(L[0]) + 0.05) * (-1.0 if i % 2 == 0 else 1.0), float(L[1]) - 0.02, float(L[2]) + (-0.10 if i < 2 else 0.10)); m.set_instance_shader_parameter("face", -1.0 if i < 2 else 1.0); m.extra_cull_margin = 2.0; v.vis.body.add_child(m); bl4.append(m)
	if v.hazard: bside = 0
	elif v.sig != 0: bside = v.sig
	for i in 4: var lit := bside == 0 or (i % 2 == 0) == (bside < 0); bl4[i].visible = blink > 0.01 and lit; bl4[i].set_instance_shader_parameter("pw", blink)
var bside := 0
## what breaks: steam and smoke from the bonnet, sparks from a bare rim, the winch cable
var steam: GPUParticles3D; static var _stm: ParticleProcessMaterial; static var _stq: QuadMesh; var rope: MeshInstance3D; var spk_t := 0.0
func _wear(dt: float) -> void:
	var e := v.dmg_eng
	if e > 0.30 and steam == null:
		if _stm == null:
			_stm = _sm.duplicate(); _stm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX; _stm.emission_box_extents = Vector3(0.45, 0.02, 0.20); _stm.spread = 16.0; _stm.initial_velocity_min = 0.9; _stm.initial_velocity_max = 2.0; _stm.gravity = Vector3(0.3, 1.0, 0.1); _stm.scale_min = 0.45; _stm.scale_max = 0.95; _stm.inherit_velocity_ratio = 0.72
			var g := Gradient.new(); g.set_color(0, Color(1, 1, 1, 0.0)); g.set_color(1, Color(1, 1, 1, 0.0)); g.add_point(0.10, Color(1, 1, 1, 0.62)); g.add_point(0.45, Color(1, 1, 1, 0.34)); var gt := GradientTexture1D.new(); gt.gradient = g; _stm.color_ramp = gt
			_stq = QuadMesh.new(); _stq.size = Vector2(2.6, 2.6)
		steam = GPUParticles3D.new(); steam.process_material = _stm; steam.draw_pass_1 = _stq; steam.amount = 40; steam.lifetime = 1.6; steam.local_coords = false; steam.fixed_fps = 0; steam.interpolate = false; steam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; steam.visibility_aabb = AABB(Vector3(-14, -2, -14), Vector3(28, 12, 28))
		var m := ShaderMaterial.new(); m.shader = load("res://shaders/smoke.gdshader"); m.set_shader_parameter("tex", load("res://assets/fx/smoke6.png")); steam.material_override = m
		v.add_child(steam); steam.position = Vector3(0, float(v.vis.meta.size[2]) * 0.62, -float(v.vis.meta.size[1]) * 0.36)
	if steam:
		steam.emitting = e > 0.30; var k := clampf((e - 0.3) / 0.6, 0.0, 1.0); steam.amount_ratio = 0.35 + 0.65 * k
		(steam.material_override as ShaderMaterial).set_shader_parameter("tint", Vector3(0.86, 0.87, 0.90).lerp(Vector3(0.09, 0.09, 0.10), k)); steam.set_instance_shader_parameter("dn", 0.7 + 0.5 * k)      # white steam first, black smoke when it is really bad
	spk_t -= dt
	for i in 4: if v.dmg_t[i] > 0.5 and v.contact[i] and absf(v.speed) > 9.0 and spk_t <= 0.0: spk_t = 0.11; v.scr_v = 8.0; v.scr_d = v.linear_velocity.normalized() * -1.0; _throw(spark, spm, v.cpoint[i] + Vector3.UP * 0.05, 4.0)
	if v.winch != Vector3.INF:
		if rope == null: rope = MeshInstance3D.new(); var cm := CylinderMesh.new(); cm.top_radius = 0.012; cm.bottom_radius = 0.012; cm.height = 1.0; cm.radial_segments = 6; cm.rings = 0; rope.mesh = cm; var rm := StandardMaterial3D.new(); rm.albedo_color = Color(0.30, 0.31, 0.33); rm.metallic = 0.7; rm.roughness = 0.5; rope.material_override = rm; rope.top_level = true; add_child(rope)
		var a := v.shown() * Vector3(0, 0.55, -float(v.vis.meta.size[1]) * 0.5 + 0.05); var d := v.winch - a; var l := maxf(d.length(), 0.1); var yb := d / l; var xb := yb.cross(Vector3.UP if absf(yb.y) < 0.95 else Vector3.RIGHT).normalized(); rope.global_transform = Transform3D(Basis(xb, yb * l, xb.cross(yb)), a + d * 0.5); rope.visible = true
	elif rope: rope.visible = false
