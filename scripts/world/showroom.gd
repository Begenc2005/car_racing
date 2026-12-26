class_name Showroom
extends Node3D
## Photo studio: one big overhead diffuser, two light bars and side panels, polished floor with a true mirrored reflection, turntable.
var car: CarVisual; var mir: CarVisual; var env := Environment.new(); var tubes: StandardMaterial3D; var soft: ShaderMaterial; var lights: Array = []; var lvl := 0.0; var tgt := 1.0; var spin := 0.0; var id := ""; var opts := {}; var yaw := PI - 0.75; var pitch := 0.14; var dist := 6.2; var cyaw := PI - 1.6; var cpitch := 0.14; var cdist := 6.2; var auto := true; var focus := Vector3(0, 0.62, 0); var cfocus := Vector3(0, 0.62, 0); var probe: ReflectionProbe; var side := 0.0; var busy := false; var idle := 0.0
func _ready() -> void:
	var sky := Sky.new(); var pm := PanoramaSkyMaterial.new(); pm.panorama = load("res://assets/hdri/studio_small_09.hdr"); pm.energy_multiplier = 0.55; sky.sky_material = pm; sky.radiance_size = Sky.RADIANCE_SIZE_256
	env.background_mode = Environment.BG_COLOR; env.background_color = Color(0.006, 0.007, 0.010); env.sky = sky; env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY; env.ambient_light_energy = 0.30; env.ambient_light_sky_contribution = 1.0; env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY; env.tonemap_mode = Environment.TONE_MAPPER_AGX; env.tonemap_exposure = 1.75; env.glow_enabled = true; env.glow_intensity = 0.5; env.glow_bloom = 0.04; env.glow_hdr_threshold = 1.2; env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SOFTLIGHT; env.adjustment_enabled = true; env.adjustment_contrast = 1.08; env.adjustment_saturation = 1.1
	var fl := MeshInstance3D.new(); var pl := PlaneMesh.new(); pl.size = Vector2(44, 44); fl.mesh = pl; var fm := ShaderMaterial.new(); fm.shader = load("res://shaders/studio_floor.gdshader"); fm.set_shader_parameter("noise_tex", load("res://assets/tex/noise.png")); fl.material_override = fm; fl.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(fl); set_meta("floor", fl)
	tubes = StandardMaterial3D.new(); tubes.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; tubes.albedo_color = Color(0.92, 0.96, 1.0); var H := 4.05
	var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; var bx := BoxMesh.new(); bx.size = Vector3(0.07, 0.04, 8.6); mm.mesh = bx; mm.instance_count = 4; var tn := 0
	for tx in [-2.75, 2.75]:
		for ty in [H, -H]: mm.set_instance_transform(tn, Transform3D(Basis(), Vector3(tx, ty, 0))); tn += 1
	var mi := MultiMeshInstance3D.new(); mi.multimesh = mm; mi.material_override = tubes; mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(mi)
	# soft boxes: long clean highlights along the shoulders of the car
	soft = ShaderMaterial.new(); soft.shader = load("res://shaders/softbox.gdshader")
	for b in [[Vector3(6.4, 2.3, 0.0), Vector2(2.7, 9.0), 0.85], [Vector3(-6.4, 2.3, 0.0), Vector2(2.7, 9.0), -0.85], [Vector3(0.0, 4.35, 0.0), Vector2(3.6, 8.6), PI * 0.5], [Vector3(0.0, 2.6, -8.5), Vector2(7.0, 1.6), 0.0], [Vector3(0.0, 2.6, 8.5), Vector2(7.0, 1.6), 0.0]]:
		var qm := QuadMesh.new(); qm.size = b[1]; var bi := MeshInstance3D.new(); bi.mesh = qm; bi.material_override = soft; bi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; bi.layers = 16; add_child(bi); bi.position = b[0]
		var nrm := (Vector3(0, 0.6, 0) - (b[0] as Vector3)).normalized(); var ax := Vector3(1, 0, 0) if absf((b[0] as Vector3).z) > 4.0 else Vector3(0, 0, 1); bi.basis = Basis(ax.cross(nrm).normalized(), ax, nrm) if absf((b[0] as Vector3).z) < 4.0 else Basis(ax, nrm.cross(ax).normalized(), nrm)
	var wall := StandardMaterial3D.new(); wall.albedo_color = Color(0.060, 0.066, 0.080); wall.roughness = 0.55; wall.metallic = 0.4; var acc := StandardMaterial3D.new(); acc.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; acc.albedo_color = Color(1.0, 0.32, 0.12) * 1.6
	for i in 14:
		var a := i * TAU / 14.0; var d := Vector3(sin(a), 0, cos(a)); var w := MeshInstance3D.new(); var b := BoxMesh.new(); b.size = Vector3(5.6, 6.0, 0.3); w.mesh = b; w.material_override = wall; w.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(w); w.position = d * 13.5 + Vector3.UP * 3.0; w.rotation.y = a + 0.06
		var l := MeshInstance3D.new(); var lb := BoxMesh.new(); lb.size = Vector3(0.035, 5.0, 0.035); l.mesh = lb; l.material_override = tubes if i % 3 else acc; l.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(l); l.position = Vector3(sin(a + 0.224), 0, cos(a + 0.224)) * 13.0 + Vector3.UP * 2.7
	for p in [[Vector3(3.4, 3.4, 2.4), 2.6], [Vector3(-3.4, 3.4, -2.4), 2.6], [Vector3(-3.4, 3.2, 3.2), 1.8], [Vector3(3.4, 3.2, -3.6), 2.2]]:
		var o := OmniLight3D.new(); o.position = p[0]; o.light_energy = p[1]; o.omni_range = 9.0; o.light_size = 0.8; o.light_color = Color(0.94, 0.97, 1.0); o.light_specular = 0.0; o.set_meta("e", p[1]); o.light_cull_mask = 1; add_child(o); lights.append(o)
	probe = ReflectionProbe.new(); probe.size = Vector3(26, 9, 26); probe.box_projection = true; probe.interior = true; probe.update_mode = ReflectionProbe.UPDATE_ONCE; probe.cull_mask = 1 | 16; probe.max_distance = 40.0; probe.ambient_mode = ReflectionProbe.AMBIENT_DISABLED; probe.intensity = 1.0; add_child(probe); probe.position = Vector3(0, 1.4, 0)
func show_car(cid: String, o: Dictionary) -> void:
	if cid == id and car: opts = o; repaint(o); return
	id = cid; opts = o
	if car == null: _swap(); lvl = 0.0; return
	busy = true; tgt = 0.0
func repaint(o: Dictionary) -> void:
	opts = o
	for c in [car, mir]: if c: c.set_paint(o.paint, int(o.finish)); c.set_rims(o.rims)
func _swap() -> void:
	for c in [car, mir]: if c: c.queue_free()
	car = CarVisual.new(); car.setup(id, opts); car.set_studio(true); add_child(car); mir = CarVisual.new(); mir.setup(id, opts); mir.set_studio(true); add_child(mir); mir.scale = Vector3(1, -1, 1); if mir.shadow_blob: mir.shadow_blob.visible = false
	car.set_lights(true, 0.0, false, 0); mir.set_lights(true, 0.0, false, 0)
	for c in [car, mir]: for n in c.find_children("*", "VisualInstance3D", true, false): n.layers = 3 if c == car else 2
	for n in car.find_children("*", "VisualInstance3D", true, false): n.layers = 2 | 4
	for l in lights: l.light_cull_mask = 1 | 2 | 4
	tgt = 1.0; busy = false; Snd.ui("whoosh", -10.0, 0.8)
func _process(dt: float) -> void:
	if not visible: return
	lvl = move_toward(lvl, tgt, dt * (4.5 if tgt < lvl else 2.2)); if busy and lvl <= 0.01: _swap()
	var fl := lvl; if tgt > 0.5 and lvl < 0.7: fl = lvl * (0.6 + 0.4 * float(int(lvl * 24.0) % 3 != 1))
	tubes.albedo_color = Color(0.92, 0.96, 1.0) * lerpf(0.06, 2.3, fl); tubes.albedo_color.a = 1.0; env.ambient_light_energy = 0.04 + 0.62 * fl; env.tonemap_exposure = lerpf(0.35, 1.6, fl); soft.set_shader_parameter("lvl", lerpf(0.04, 2.2, fl)); for l in lights: l.light_energy = float(l.get_meta("e")) * fl
	idle += dt; if auto and idle > 2.5: yaw += dt * 0.16 * clampf(idle - 2.5, 0.0, 1.0)
	cyaw = lerp_angle(cyaw, yaw, 1.0 - exp(-dt * 6.0)); cpitch = lerpf(cpitch, pitch, 1.0 - exp(-dt * 6.0)); cdist = lerpf(cdist, dist, 1.0 - exp(-dt * 5.0)); cfocus = cfocus.lerp(focus, 1.0 - exp(-dt * 5.0))
func drag(d: Vector2) -> void: yaw -= d.x * 0.006; pitch = clampf(pitch + d.y * 0.004, 0.02, 0.62); idle = 0.0
func zoom(d: float) -> void: dist = clampf(dist * (1.0 + d * 0.08), 3.4, 8.5); idle = 0.0
func view(nm: String) -> void:
	idle = 0.0
	match nm:
		"wheel": yaw = 1.25; pitch = 0.05; dist = 3.6; focus = Vector3(0.6, 0.5, -1.0)
		"rear": yaw = 0.55; pitch = 0.15; dist = 5.2; focus = Vector3(0, 0.6, 0.6)
		"front": yaw = PI - 0.55; pitch = 0.12; dist = 5.2; focus = Vector3(0, 0.6, -0.5)
		_: yaw = PI - 0.75; pitch = 0.15; dist = 6.4; focus = Vector3(0, 0.44, 0)
func camera(cam: Camera3D) -> void:
	var c := cfocus; var p := c + Vector3(sin(cyaw) * cos(cpitch), sin(cpitch), cos(cyaw) * cos(cpitch)) * cdist; p.y = maxf(p.y, 0.25); cam.global_position = p; cam.look_at(c, Vector3.UP); cam.fov = 40.0; cam.h_offset = side
