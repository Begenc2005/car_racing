class_name Showroom
extends Node3D
## The pit garage behind the menus: concrete hall with evening sun through tall windows. All light but the sun itself is
## baked (hall/bake.py); the car is lit and mirrored through the same shaders as in the city, fed with the light of this room.
const SUN := Vector3(-0.51796, 0.30879, 0.79687); const F := "res://world/hall/"; const EXPO := 0.78
var car: CarVisual; var env := Environment.new(); var mir_env := Environment.new(); var sun := DirectionalLight3D.new(); var lvl := 0.0; var tgt := 1.0; var id := ""; var opts := {}; var mats: Array[ShaderMaterial] = []; var air: MeshInstance3D; var dust: MeshInstance3D
var yaw := PI + 0.77; var pitch := 0.07; var dist := 6.6; var fov := 40.0; var side := 0.0; var up := 0.0; var focus := Vector3(0, 0.62, 0); var c := {}; var auto := false; var idle := 0.0; var busy := false; var t := 0.0; var J := {}; var tex := {}; var vw := ""; var cfocus := Vector3(0, 0.62, 0); var ready_ := false; var mv := Vector2.ZERO
func _ready() -> void: ready_ = ResourceLoader.exists(F + "hall.scn") and FileAccess.file_exists(F + "light.gi"); if ready_: _build()
func _msz(w: int, h: int) -> int:
	var n := 0
	while w > 1 or h > 1: n += maxi((w + 3) / 4, 1) * maxi((h + 3) / 4, 1) * 16; w = maxi(w / 2, 1); h = maxi(h / 2, 1)
	return n + 16
func _build() -> void:
	J = JSON.parse_string(FileAccess.get_file_as_string("res://data/hall.json")); var f := FileAccess.open_compressed(F + "light.gi", FileAccess.READ, FileAccess.COMPRESSION_ZSTD); var im := {}
	for q in [["floor", J.floor, J.floor], ["arch", J.arch, J.arch], ["refl", J.refl, J.refl], ["sky", J.sky[0], J.sky[1]]]: var w := int(q[1]); var h := int(q[2]); im[q[0]] = Image.create_from_data(w, h, true, Image.FORMAT_BPTC_RGBFU, f.get_buffer(_msz(w, h)))
	for k in ["floor", "arch", "sky"]: tex[k] = ImageTexture.create_from_image(im[k])
	tex.refl = Texture2DArray.new(); tex.refl.create_from_images([im.refl]); var P: Array[Image] = []
	for a in J.amb: var i := Image.create_empty(4, 4, false, Image.FORMAT_RGBAF); i.fill(Color(a[0], a[1], a[2])); P.append(i)
	tex.probe = Texture2DArray.new(); tex.probe.create_from_images(P); var g := Image.create_empty(4, 4, false, Image.FORMAT_RGBAF); g.fill(Color(J.ground[0], J.ground[1], J.ground[2])); g.generate_mipmaps(); tex.ground = ImageTexture.create_from_image(g)
	var ho: Node3D = load(F + "hall.scn").instantiate(); add_child(ho); var no: Texture2D = load("res://assets/tex/noise.png")
	for m: MeshInstance3D in ho.get_children():
		var s := ShaderMaterial.new(); var n := String(m.name); m.layers = 1 | RoadMirror.PROPS; m.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
		match n:
			"floor": s.shader = load("res://shaders/hall_floor.gdshader"); _maps(s, "floor"); s.set_shader_parameter("lm", tex.floor); s.set_shader_parameter("tint", Vector3(1.75, 1.78, 1.84)); m.layers = 1; m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			"arch_conc": s.shader = load("res://shaders/hall_arch.gdshader"); _maps(s, "conc"); s.set_shader_parameter("lm", tex.arch); s.set_shader_parameter("tint", Vector3(0.90, 0.90, 0.90)); s.set_shader_parameter("sat", 0.55); s.set_shader_parameter("tile", 1.0 / 4.2)
			"arch_roof": s.shader = load("res://shaders/hall_arch.gdshader"); _maps(s, "roof"); s.set_shader_parameter("lm", tex.arch); s.set_shader_parameter("tint", Vector3(1.0, 1.05, 1.1)); s.set_shader_parameter("sat", 0.05); s.set_shader_parameter("tile", 0.5)
			"glass": s.shader = load("res://shaders/hall_glass.gdshader"); m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; m.layers = 1
			"gear": s.shader = load("res://shaders/hall_gear.gdshader")
			"ph": s.shader = load("res://shaders/hall_props.gdshader"); for q in ["a", "n", "r"]: s.set_shader_parameter(q + "_tex", load("res://assets/hall/gear_%s.png" % q))
		s.set_shader_parameter("noise_tex", no); m.material_override = s; mats.append(s)
	air = MeshInstance3D.new(); var bx := BoxMesh.new(); bx.size = Vector3(20.2, 7.5, 20.8); air.mesh = bx; air.position = Vector3(-0.75, 3.75, -0.5); air.material_override = _mat("hall_air", no); air.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(air)
	var V := PackedVector3Array(); var U := PackedVector2Array(); var T := PackedVector2Array(); var I := PackedInt32Array()
	for k in 420:
		var o := V.size()
		for q in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]: V.append(Vector3(q.x, q.y, 0)); U.append(q); T.append(Vector2(k + 1, 0))
		I.append_array([o, o + 1, o + 2, o, o + 2, o + 3])
	var A := []; A.resize(Mesh.ARRAY_MAX); A[Mesh.ARRAY_VERTEX] = V; A[Mesh.ARRAY_TEX_UV] = U; A[Mesh.ARRAY_TEX_UV2] = T; A[Mesh.ARRAY_INDEX] = I; var dm := ArrayMesh.new(); dm.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, A); dm.custom_aabb = AABB(Vector3.ONE * -50, Vector3.ONE * 100); dust = MeshInstance3D.new(); dust.mesh = dm; dust.material_override = _mat("hall_dust", no); dust.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(dust)
	sun.light_color = Color(1.0, 0.66, 0.36).linear_to_srgb(); sun.light_energy = 4.456; sun.light_angular_distance = 0.5; sun.shadow_enabled = true; sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL; sun.directional_shadow_max_distance = 26.0; sun.shadow_bias = 0.03; sun.shadow_normal_bias = 0.8; sun.directional_shadow_fade_start = 1.0; sun.shadow_blur = 1.2; add_child(sun); sun.look_at_from_position(SUN * 20.0, Vector3.ZERO, Vector3.UP)
	var sky := Sky.new(); var pm := ShaderMaterial.new(); pm.shader = load("res://shaders/hall_sky.gdshader"); pm.set_shader_parameter("pano", tex.sky); sky.sky_material = pm; sky.radiance_size = Sky.RADIANCE_SIZE_32; sky.process_mode = Sky.PROCESS_MODE_QUALITY
	for e: Environment in [env, mir_env]: e.background_mode = Environment.BG_SKY; e.sky = sky; e.ambient_light_source = Environment.AMBIENT_SOURCE_DISABLED; e.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	mir_env.tonemap_mode = Environment.TONE_MAPPER_LINEAR; env.tonemap_mode = Environment.TONE_MAPPER_AGX; env.tonemap_exposure = 1.0; env.tonemap_agx_contrast = 1.45; env.glow_enabled = true; env.glow_intensity = 0.55; env.glow_bloom = 0.03; env.glow_hdr_threshold = 1.3; env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SOFTLIGHT; env.adjustment_enabled = true; env.adjustment_contrast = 1.04; env.adjustment_saturation = 1.06
	visibility_changed.connect(func(): sun.visible = visible); view("main", true)
func _mat(n: String, no: Texture2D) -> ShaderMaterial: var s := ShaderMaterial.new(); s.shader = load("res://shaders/%s.gdshader" % n); s.set_shader_parameter("noise_tex", no); mats.append(s); return s
func _maps(s: ShaderMaterial, n: String) -> void: for q in [["alb", "a"], ["nrm", "n"], ["rgh", "r"]]: s.set_shader_parameter(q[0], load("res://assets/hall/%s_%s.jpg" % [n, q[1]]))
## the light of this room takes the place of the city's in all car shaders; World.bind_gi() puts the city back
func bind() -> void:
	var r := RenderingServer; r.global_shader_parameter_set("gi_refl", tex.refl.get_rid()); r.global_shader_parameter_set("gi_probe", tex.probe.get_rid()); r.global_shader_parameter_set("gi_ground", tex.ground.get_rid()); r.global_shader_parameter_set("gi_gain", 1.0); r.global_shader_parameter_set("gi_rp", Vector4(0, 0, 0, 1)); r.global_shader_parameter_set("scr_w", Vector4.ZERO); r.global_shader_parameter_set("sun_par", Vector4.ZERO)
	r.global_shader_parameter_set("land_on", 0.0); r.global_shader_parameter_set("air_r", Vector4.ZERO); r.global_shader_parameter_set("cloud_p", Vector4(0, 0, 0.0002, 0))
	r.global_shader_parameter_set("wetness", 0.0); r.global_shader_parameter_set("rain_amount", 0.0); r.global_shader_parameter_set("night", 0.0); r.global_shader_parameter_set("haze_p", Vector4.ZERO); r.global_shader_parameter_set("sun_dir", SUN); r.global_shader_parameter_set("head_p", Vector4.ZERO)
func quality(p: int) -> void: if air: air.material_override.set_shader_parameter("steps", [9, 14, 22, 32, 14][p]); sun.shadow_blur = 1.2 if p > 0 else 0.8
var veil := false
func show_car(cid: String, o: Dictionary) -> void:
	if cid == id and car and veil == Game.hidden(cid): opts = o; if not veil: repaint(o)
	if cid == id and car and veil == Game.hidden(cid): return
	id = cid; opts = o
	if car == null: _swap(); lvl = 1.0; return
	busy = true; tgt = 0.0
func repaint(o: Dictionary) -> void: opts = o; if car: car.set_paint(o.paint, int(o.finish)); car.set_rims(o.rims)
func _swap() -> void:
	if car: car.queue_free()
	car = CarVisual.new(); car.setup(id, opts); add_child(car); if Game.hidden(id): car.veil()
	car.animate(0.0, -0.30, [0.0, 0.0, 0.0, 0.0], [0.0, 0.0, 0.0, 0.0]); car.set_lights(true, 0.0, false, 0); veil = Game.hidden(id); tgt = 1.0; busy = false; Snd.ui("whoosh", -10.0, 0.8)
func _process(dt: float) -> void:
	if not visible or not ready_: return
	t += dt; lvl = move_toward(lvl, tgt, dt * (6.0 if tgt < lvl else 2.6)); if busy and lvl <= 0.01: _swap()
	env.tonemap_exposure = EXPO * smoothstep(0.0, 1.0, lvl); idle += dt; if auto and idle > 3.0: yaw += dt * 0.10 * clampf(idle - 3.0, 0.0, 1.0)
	var k := 1.0 - exp(-dt * 4.5); for q in [["dist", dist], ["pitch", pitch], ["fov", fov], ["side", side], ["up", up]]: c[q[0]] = lerpf(float(c.get(q[0], q[1])), q[1], k)
	var vr := get_viewport().get_visible_rect().size; var mp := (get_viewport().get_mouse_position() / vr - Vector2(0.5, 0.5)).clampf(-0.5, 0.5) if not Kit.still else Vector2.ZERO; mv = mv.lerp(mp, 1.0 - exp(-dt * 2.5))      # the view leans a little after the mouse
	c.yaw = lerp_angle(float(c.get("yaw", yaw)), yaw, k); cfocus = cfocus.lerp(focus, k)
func drag(d: Vector2) -> void: yaw -= d.x * 0.006; pitch = clampf(pitch + d.y * 0.004, 0.015, 0.50); idle = 0.0
func zoom(d: float) -> void: dist = clampf(dist * (1.0 + d * 0.08), 3.6, 8.0); idle = 0.0
func view(nm: String, now := false) -> void:
	idle = 0.0; vw = nm; auto = false; side = 0.0; up = 0.0; fov = 40.0; focus = Vector3(0, 0.62, 0)
	match nm:
		"wheel": yaw = PI + 1.25; pitch = 0.04; dist = 4.0; focus = Vector3(-0.6, 0.5, -1.0); side = -0.5
		"rear": yaw = -0.62; pitch = 0.10; dist = 5.6; side = -0.6
		"front": yaw = PI + 0.5; pitch = 0.08; dist = 5.4; side = -0.6
		"main": yaw = PI + 0.77; pitch = 0.075; dist = 6.7; fov = 42.0; side = -0.72; up = 0.42      # the poster view: car to the right of the menu, windows behind it
		"side": yaw = PI + 1.15; pitch = 0.10; dist = 7.2; side = -1.0; up = 0.3
		_: yaw = PI + 0.86; pitch = 0.10; dist = 7.0; side = -0.75; up = -0.15; auto = true
	if now: c = {}; cfocus = focus
func camera(cam: Camera3D) -> void:
	if not c.has("dist"): _process(0.0); if not c.has("dist"): return
	var y: float = c.yaw + sin(t * 0.21) * 0.022 - mv.x * 0.085; var p: float = c.pitch + sin(t * 0.17 + 1.0) * 0.006 + mv.y * 0.030; var f := cfocus + Vector3.UP * float(c.up); var o := f + Vector3(sin(y) * cos(p), sin(p), cos(y) * cos(p)) * float(c.dist); o = o.clamp(Vector3(-10.4, 0.22, -10.4), Vector3(8.0, 6.0, 9.3)); cam.global_position = o; cam.look_at(f, Vector3.UP); cam.fov = c.fov; cam.h_offset = c.side
