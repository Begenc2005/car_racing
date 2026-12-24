class_name CarFX
extends Node3D
## Tyre smoke, skid marks, spray, nitro flames, sparks, head lights.
var v: Vehicle; var skids: Skids; var smoke: Array[GPUParticles3D] = []; var flames: Array[MeshInstance3D] = []; var fmat: ShaderMaterial; var fpow := 0.0; var spark: GPUParticles3D; var spot: SpotLight3D; var pool: MeshInstance3D; var flight: OmniLight3D; var player := false; var night := 0.0; var wet := 0.0; var key := 0; var tail_l: OmniLight3D
const NCOL := [[Color(1, 1, 1), Color(1, 1, 1)], [Color(0.85, 0.92, 1.0), Color(0.05, 0.25, 1.0)], [Color(0.9, 1.0, 1.0), Color(0.0, 0.8, 0.9)], [Color(1.0, 0.9, 1.0), Color(0.75, 0.05, 1.0)]]
static var _sm: ParticleProcessMaterial; static var _smm: QuadMesh; static var _sp: ParticleProcessMaterial; static var _spm: Mesh
static func smoke_res() -> void:
	if _sm: return
	_sm = ParticleProcessMaterial.new(); _sm.direction = Vector3(0, 1, 0); _sm.spread = 35.0; _sm.initial_velocity_min = 0.5; _sm.initial_velocity_max = 1.8; _sm.gravity = Vector3(0, 0.5, 0); _sm.damping_min = 0.8; _sm.damping_max = 1.6; _sm.angle_min = -180; _sm.angle_max = 180; _sm.angular_velocity_min = -40; _sm.angular_velocity_max = 40; _sm.scale_min = 0.8; _sm.scale_max = 1.5; _sm.anim_offset_min = 0.0; _sm.anim_offset_max = 1.0; _sm.inherit_velocity_ratio = 0.12; _sm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE; _sm.emission_sphere_radius = 0.12
	var c := CurveTexture.new(); var cv := Curve.new(); cv.add_point(Vector2(0, 0.25)); cv.add_point(Vector2(0.3, 0.62)); cv.add_point(Vector2(1, 1)); c.curve = cv; _sm.scale_curve = c
	var g := GradientTexture1D.new(); var gr := Gradient.new(); gr.set_color(0, Color(1, 1, 1, 0.0)); gr.set_color(1, Color(1, 1, 1, 0.0)); gr.add_point(0.08, Color(1, 1, 1, 0.42)); gr.add_point(0.45, Color(1, 1, 1, 0.2)); g.gradient = gr; _sm.color_ramp = g
	_smm = QuadMesh.new(); _smm.size = Vector2(2.6, 2.6); var m := StandardMaterial3D.new(); m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; m.shading_mode = BaseMaterial3D.SHADING_MODE_PER_VERTEX; m.diffuse_mode = BaseMaterial3D.DIFFUSE_LAMBERT_WRAP; m.specular_mode = BaseMaterial3D.SPECULAR_DISABLED; m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES; m.billboard_keep_scale = true; m.particles_anim_h_frames = 2; m.particles_anim_v_frames = 2; m.vertex_color_use_as_albedo = true; m.albedo_texture = load("res://assets/fx/smoke.png"); m.disable_receive_shadows = true; _smm.material = m
	_sp = ParticleProcessMaterial.new(); _sp.direction = Vector3(0, 1, 0); _sp.spread = 70.0; _sp.initial_velocity_min = 3.0; _sp.initial_velocity_max = 12.0; _sp.gravity = Vector3(0, -12, 0); _sp.scale_min = 0.5; _sp.scale_max = 1.2; _sp.particle_flag_align_y = true; _sp.inherit_velocity_ratio = 0.6
	var gs := GradientTexture1D.new(); var g2 := Gradient.new(); g2.set_color(0, Color(1, 0.95, 0.7, 1)); g2.set_color(1, Color(1, 0.2, 0.0, 0)); gs.gradient = g2; _sp.color_ramp = gs
	var qm := QuadMesh.new(); qm.size = Vector2(0.018, 0.34); var sm := StandardMaterial3D.new(); sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; sm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD; sm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; sm.vertex_color_use_as_albedo = true; sm.cull_mode = BaseMaterial3D.CULL_DISABLED; sm.albedo_color = Color(4, 3, 2); qm.material = sm; _spm = qm
func setup(car: Vehicle, sk: Skids, is_player: bool, k: int) -> CarFX:
	v = car; skids = sk; player = is_player; key = k * 8; smoke_res()
	for i in 2:
		var p := GPUParticles3D.new(); p.process_material = _sm; p.draw_pass_1 = _smm; p.amount = 44 if player else 18; p.lifetime = 1.7 if player else 1.2; p.local_coords = false; p.emitting = false; p.visibility_aabb = AABB(Vector3(-25, -3, -25), Vector3(50, 14, 50)); p.interpolate = false; p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; v.add_child(p); p.position = v._wp[2 + i] - Vector3(0, v._r[2] * 0.7, 0); smoke.append(p)
	fmat = ShaderMaterial.new(); fmat.shader = load("res://shaders/flame.gdshader"); fmat.set_shader_parameter("noise_tex", load("res://assets/tex/noise.png")); var L: float = v.vis.meta.size[1] * 0.5
	for i in 2:
		var cm := CylinderMesh.new(); cm.top_radius = 0.055; cm.bottom_radius = 0.085; cm.height = 1.0; cm.radial_segments = 16; cm.rings = 8; cm.cap_top = false; cm.cap_bottom = false; var mi := MeshInstance3D.new(); mi.mesh = cm; mi.material_override = fmat; mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; var h := Node3D.new(); v.vis.body.add_child(h); h.position = Vector3(-0.42 + 0.84 * i, 0.36, L - 0.06); h.rotation.x = deg_to_rad(90); mi.position.y = 0.5; h.add_child(mi); mi.visible = false; flames.append(mi)
	spark = GPUParticles3D.new(); spark.process_material = _sp; spark.draw_pass_1 = _spm; spark.amount = 46 if player else 18; spark.lifetime = 0.6; spark.one_shot = true; spark.explosiveness = 0.75; spark.emitting = false; spark.local_coords = false; spark.interpolate = false; spark.visibility_aabb = AABB(Vector3(-20, -5, -20), Vector3(40, 15, 40)); v.add_child(spark)
	if player:
		spot = SpotLight3D.new(); spot.spot_range = 75.0; spot.spot_angle = 34.0; spot.spot_attenuation = 0.8; spot.spot_angle_attenuation = 0.9; spot.light_color = Color(0.92, 0.96, 1.0); spot.light_energy = 0.0; spot.light_specular = 0.6; spot.shadow_enabled = int(Game.g("lights")) > 2; spot.light_volumetric_fog_energy = 1.8; v.add_child(spot); spot.position = Vector3(0, 0.72, -L + 0.1); spot.rotation.x = deg_to_rad(-4.5)
		flight = OmniLight3D.new(); flight.omni_range = 9.0; flight.light_energy = 0.0; v.add_child(flight); flight.position = Vector3(0, 0.6, L + 0.8)
	pool = MeshInstance3D.new(); var pm := PlaneMesh.new(); pm.size = Vector2(9, 17); pool.mesh = pm; pool.material_override = pool_mat(); pool.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; v.add_child(pool); pool.position = Vector3(0, 0.06, -L - 8.0); pool.visible = false
	lampl = OmniLight3D.new(); lampl.omni_range = 7.5; lampl.omni_attenuation = 0.6; lampl.light_color = Color(1.0, 0.70, 0.42); lampl.light_cull_mask = 2; lampl.light_energy = 0.0; lampl.light_size = 0.25; add_child(lampl); lampl.visible = false
	if _gm == null: _gm = (load("res://assets/tex/groundmap.png") as Texture2D).get_image(); if _gm and _gm.is_compressed(): _gm.decompress()
	v.hit.connect(_on_hit); return self
var lampl: OmniLight3D; static var _gm: Image; var lk := 0.0
static func lamp(p: Vector3) -> float:
	if _gm == null or _gm.is_empty(): return 0.0
	var w := _gm.get_width(); var h := _gm.get_height(); var c := _gm.get_pixel(clampi(int((p.x / 2200.0 + 0.5) * w), 0, w - 1), clampi(int((p.z / 2200.0 + 0.5) * h), 0, h - 1)); return c.g * c.g * 2.0 * exp(-maxf(p.y - (c.r * 80.0 - 10.0) - 1.0, 0.0) * 0.13)
static var _pm: StandardMaterial3D
static func pool_mat() -> StandardMaterial3D:
	if _pm: return _pm
	_pm = StandardMaterial3D.new(); _pm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; _pm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD; _pm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; _pm.albedo_texture = load("res://assets/fx/pool.png"); _pm.albedo_color = Color(0.20, 0.19, 0.16); _pm.disable_receive_shadows = true; _pm.render_priority = 1; return _pm
func set_env(n: float, w: float) -> void:
	night = n; wet = w; v.set_wet(w)
	if spot: spot.light_energy = 5.5 * smoothstep(0.2, 0.8, n); spot.visible = n > 0.2
	pool.visible = n > 0.5 and not player; lampl.visible = n > 0.3
func _on_hit(s: float, p: Vector3, _o: Node) -> void:
	if s > 2.0: spark.global_position = p; spark.restart(); spark.emitting = true
func _physics_process(_dt: float) -> void:
	if v == null: return
	for i in 2:
		var w := 2 + i; var s := 0.0; var vl := v.linear_velocity.length()
		if v.contact[w]:
			s = clampf((v.slip[w] - 1.35) * 0.55, 0.0, 1.0) * clampf(vl / 6.0 + v.slip_long[w] * 0.3, 0.0, 1.0)
			if v.drift: s = maxf(s, 0.75)
		if wet > 0.5: smoke[i].emitting = v.contact[w] and vl > 14.0; smoke[i].amount_ratio = clampf(vl / 70.0, 0.15, 0.7); s *= 0.25
		else: smoke[i].emitting = s > 0.12; smoke[i].amount_ratio = clampf(s, 0.15, 1.0)
		if skids: skids.mark(key + w, v.cpoint[w], v.cnormal[w], 0.27, s * 0.8 if v.contact[w] else 0.0)
	for i in 2:
		if player and skids: skids.mark(key + i, v.cpoint[i], v.cnormal[i], 0.22, clampf((v.slip[i] - 1.5) * 0.5, 0.0, 0.7) if v.contact[i] else 0.0)
func _process(dt: float) -> void:
	if v == null: return
	if lampl.visible: var g := v.get_global_transform_interpolated(); lk = lerpf(lk, lamp(g.origin), 1.0 - exp(-dt * 14.0)); lampl.global_position = g.origin + Vector3.UP * 4.6 - g.basis.z * 1.6 * sin(v.odo * 0.21) + g.basis.x * 1.8; lampl.light_energy = (lk * 1.5 + 0.12) * night
	var tgt: float = [0.0, 0.85, 1.0, 1.25][v.nitro_on]; fpow = move_toward(fpow, tgt, dt * 7.0); var on := fpow > 0.02
	for f in flames: f.visible = on
	if on:
		var c: Array = NCOL[maxi(v.nitro_on, 1)]; fmat.set_shader_parameter("power", fpow); fmat.set_shader_parameter("core", c[0]); fmat.set_shader_parameter("edge", c[1])
		for f in flames: var L: float = [1.0, 1.1, 1.6, 2.3][v.nitro_on]; f.scale = Vector3(1.0 + 0.4 * fpow, L, 1.0 + 0.4 * fpow); f.position.y = 0.5 * L
		if flight: flight.light_color = c[1].lerp(Color.WHITE, 0.3); flight.light_energy = fpow * 3.0
	elif flight: flight.light_energy = 0.0
	v.vis.set_lights(night > 0.2, 1.0 if (v.in_brake > 0.1 and not v.rev and v.enabled) else 0.0, v.rev and v.in_brake > 0.1, 0)
