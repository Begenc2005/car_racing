class_name World
extends Node3D
## Owns the city, sky, props, static colliders and the player-following reflection probe.
signal loading(p: float)
var city: Node3D; var props: Props; var env: SkyEnv; var water: MeshInstance3D; var traffic: Traffic; var probe: ReflectionProbe; var follow: Node3D; var ready_ok := false; var extra_ways: Array = []
var fronts: Fronts; var life: Life; var screens: Screens; var lamps: LampLights; var grass: Grass; var kn := {}; var _pp := Vector3(1e9, 0, 0); var q := {}; var rain_fx: GPUParticles3D; var parked_body := {}
func load_all() -> void:
	ResourceLoader.load_threaded_request("res://world/city.scn")
	for r in ["arch_alb", "arch_nrm", "arch_orm", "fac_alb", "fac_nrm", "fac_orm", "fac_emi", "rooms"]: ResourceLoader.load_threaded_request("res://world/%s.res" % r)
	var pr := []
	while ResourceLoader.load_threaded_get_status("res://world/city.scn", pr) == ResourceLoader.THREAD_LOAD_IN_PROGRESS: loading.emit(pr[0] * 0.45 if pr.size() else 0.0); await get_tree().process_frame
	city = ResourceLoader.load_threaded_get("res://world/city.scn").instantiate()
	for r in ["arch_alb", "arch_nrm", "arch_orm", "fac_alb", "fac_nrm", "fac_orm", "fac_emi", "rooms"]:
		while ResourceLoader.load_threaded_get_status("res://world/%s.res" % r) == ResourceLoader.THREAD_LOAD_IN_PROGRESS: await get_tree().process_frame
		ResourceLoader.load_threaded_get("res://world/%s.res" % r)
	loading.emit(0.55); await get_tree().process_frame
	WorldMats.apply_city(city); _gi_setup(); add_child(city); loading.emit(0.68); await get_tree().process_frame
	water = MeshInstance3D.new(); var pm := PlaneMesh.new(); pm.size = Vector2(9000, 9000); water.mesh = pm; water.material_override = WorldMats.m.water; water.position.y = 0.3; water.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(water)
	props = Props.new(); add_child(props); props.build(city); loading.emit(0.85); await get_tree().process_frame
	_colliders(); loading.emit(0.92); await get_tree().process_frame
	env = SkyEnv.new(); add_child(env); traffic = Traffic.new(); add_child(traffic)
	probe = ReflectionProbe.new(); probe.size = Vector3(70, 40, 70); probe.max_distance = 260.0; probe.update_mode = ReflectionProbe.UPDATE_ONCE; probe.blend_distance = 12.0; probe.origin_offset = Vector3(0, 1.0, 0); probe.enable_shadows = false; probe.cull_mask = 5; probe.reflection_mask = 2 | 4; probe.mesh_lod_threshold = 6.0; add_child(probe); probe.visible = false
	lamps = LampLights.new(); add_child(lamps); grass = Grass.new(); add_child(grass); grass.visible = false
	life = Life.new(); add_child(life); life.setup(self); screens = Screens.new(); add_child(screens); screens.setup(); var gl := Garlands.new(); add_child(gl); gl.setup()
	ready_ok = true; loading.emit(1.0)

const POLE := {"lamp1": 0.13, "lamp2": 0.17, "lamp3": 0.12, "tl_arm": 0.17, "tl_pole": 0.1, "treeA": 0.24, "treeB": 0.26, "treeC": 0.50, "palm": 0.32, "pine": 0.3, "clocklamp": 0.12}
const SOLID := {"busstop": Vector3(3.8, 2.4, 1.3), "dumpster": Vector3(4.0, 1.4, 1.5)}
const KNOCK := {"bench": 60.0, "hydrant": 45.0, "ubox1": 90.0, "ubox2": 120.0, "bin": 14.0, "planter": 50.0, "cafe": 25.0, "escooter": 40.0, "bikes": 45.0, "meter": 16.0, "phone": 45.0, "parasol": 18.0, "urn": 60.0, "hotdog": 120.0, "icecream": 70.0, "citylight": 80.0, "bollard": 9.0, "keepright": 12.0, "beach": 10.0}
var _rids: Array[RID] = []
func _colliders() -> void:
	var ps := PhysicsServer3D
	var b := ps.body_create(); ps.body_set_mode(b, PhysicsServer3D.BODY_MODE_STATIC); ps.body_set_space(b, get_world_3d().space); ps.body_set_collision_layer(b, 2); ps.body_set_collision_mask(b, 0); _rids.append(b)
	for t in POLE:
		var s := ps.cylinder_shape_create(); ps.shape_set_data(s, {"radius": POLE[t], "height": 5.0}); _rids.append(s)
		for i in props.data.inst.get(t, []): ps.body_add_shape(b, s, Transform3D(Basis(), Vector3(i[0], i[1] + 2.4, i[2])))
	for t in SOLID:
		var s := ps.box_shape_create(); ps.shape_set_data(s, SOLID[t] * 0.5); _rids.append(s)
		for i in props.data.inst.get(t, []): ps.body_add_shape(b, s, Transform3D(Basis(Vector3.UP, i[3]), Vector3(i[0], i[1] + SOLID[t].y * 0.5, i[2])))
	for i in props.parked.size():
		var mi: MeshInstance3D = props.parked[i]; var k := Vector2i(floori(mi.position.x / 40.0), floori(mi.position.z / 40.0))
		if not parked_body.has(k): parked_body[k] = []
		parked_body[k].append(i)
	for t in KNOCK:
		for i in props.data.inst.get(t, []):
			var k := Vector2i(floori(i[0] / 12.0), floori(i[2] / 12.0))
			if not kn.has(k): kn[k] = []
			kn[k].append([t, Vector3(i[0], i[1], i[2]), float(i[3]), false])
func _exit_tree() -> void:
	for r in _rids: PhysicsServer3D.free_rid(r)
## ---- baked light
var sunmap: SunMap; var gi_tex := {}; var gi_tod := ""; var refl: PackedVector3Array; var studio := false
const EYE := {"day": 1.0, "golden": 1.0, "overcast": 0.5, "dusk": 0.4, "night": 0.15}
const GAIN := {"day": 1.95, "golden": 1.70, "overcast": 1.25, "dusk": 1.35, "night": 2.35}
func _gi_setup() -> void:
	var J: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/gi.json"))
	for g in city.get_children():
		if not String(g.name) in ["arch0", "arch1", "glass0", "glass1", "road", "terrain", "fac"]: continue
		for c: MeshInstance3D in g.get_children(): c.set_instance_shader_parameter("gi_off", int(J.off[String(c.name)]))
	gi_h = int(J.h)
	for q in J.refl: refl.append(Vector3(q[0], q[1], q[2]))
	sunmap = SunMap.new(); fronts = Fronts.new(); fronts.name = "FrontRow"; add_child(fronts); fronts.build(J.get("fronts", []))
var gi_h := 0
## the eye gets used to the light: average brightness around every reflection probe, brighter exposure in shaded streets
var refl_lum := PackedFloat32Array(); var eye := 1.0; var eye_ref := 1.0
func _msz(w: int) -> int:
	var n := 0
	while w >= 1: n += maxi((w + 3) / 4, 1) ** 2 * 16; w >>= 1
	return n
## the light of one time of day lies in two files; the pictures are read and unpacked here, on a thread of its own if there is time
func gi_images(t: String) -> Dictionary:
	var F := []
	for q in ["a", "b"]:
		var f := FileAccess.open_compressed("res://world/gi/%s_%s.gi" % [t, q], FileAccess.READ, FileAccess.COMPRESSION_ZSTD); if f == null: push_error("no baked light"); return {}
		F.append(f)
	var rd := func(n: int) -> PackedByteArray:
		var b: PackedByteArray = F[0].get_buffer(mini(n, F[0].get_length() - F[0].get_position()))
		if b.size() < n and F.size() > 1: F.pop_front(); b.append_array(F[0].get_buffer(n - b.size()))
		return b
	var o := {}; o.v = Image.create_from_data(2048, gi_h, false, Image.FORMAT_RGBE9995, rd.call(2048 * gi_h * 4)); o.g = Image.create_from_data(4096, 4096, true, Image.FORMAT_BPTC_RGBFU, rd.call(_msz(4096))); var L: Array[Image] = []
	for i in 6: L.append(Image.create_from_data(1024, 1024, false, Image.FORMAT_BPTC_RGBFU, rd.call(1024 * 1024)))
	o.p = L; var R: Array[Image] = []; var lum := PackedFloat32Array(); lum.resize(refl.size())
	for i in refl.size():
		var im := Image.create_from_data(128, 128, true, Image.FORMAT_BPTC_RGBFU, rd.call(_msz(128))); R.append(im)
		var dt: PackedByteArray = im.get_data(); var sm := Image.create_from_data(4, 4, false, Image.FORMAT_BPTC_RGBFU, dt.slice(dt.size() - 16)); sm.decompress(); lum[i] = maxf(sm.get_pixel(0, 0).get_luminance(), 0.0005)
	o.r = R; o.lum = lum; return o
var ready_gi := {}      # time of day -> pictures that were unpacked ahead
func set_gi(t: String) -> void:
	if gi_tod == t: return
	var o: Dictionary = ready_gi.get(t, {}); ready_gi = {}; if o.is_empty(): o = gi_images(t)
	if o.is_empty(): return
	gi_tod = t; gi_tex = {}; gi_tex.v = ImageTexture.create_from_image(o.v); gi_tex.g = ImageTexture.create_from_image(o.g); gi_tex.p = Texture2DArray.new(); gi_tex.p.create_from_images(o.p); gi_tex.r = Texture2DArray.new(); gi_tex.r.create_from_images(o.r); refl_lum = o.lum; var sl := Array(refl_lum); sl.sort(); eye_ref = sl[int(sl.size() * 0.62)]
	bind_gi()
## hand the baked light of the city to all shaders (the garage borrows these slots while the menus are open)
func bind_gi() -> void:
	if gi_tex.is_empty(): return
	var rs := RenderingServer; var t := gi_tod; rs.global_shader_parameter_set("gi_vert", gi_tex.v.get_rid()); rs.global_shader_parameter_set("gi_ground", gi_tex.g.get_rid()); rs.global_shader_parameter_set("gi_probe", gi_tex.p.get_rid()); rs.global_shader_parameter_set("gi_refl", gi_tex.r.get_rid()); rs.global_shader_parameter_set("gi_gain", _gain() * _dim())
## draw the static sun shadow map for a region (track or menu shot)
func shadow_region(box: Rect2) -> void:
	var g := grass.visible; grass.visible = false; await sunmap.capture(self, box, -8.0, 60.0, sun_dir(), 2048 if int(q.get("shadows", 1)) == 0 else (4096 if int(q.get("shadows", 1)) < 3 else 8192)); grass.visible = g
func sun_dir() -> Vector3: return env.sun.global_transform.basis.z
func _process(dt_: float) -> void: var t0_ := Time.get_ticks_usec(); _frame(dt_); Prof.add("world.f", t0_)
func _frame(_dt: float) -> void:
	if studio: return
	var p := follow.global_position if is_instance_valid(follow) else (get_viewport().get_camera_3d().global_position if get_viewport().get_camera_3d() else Vector3.ZERO); var a := 0; var b := 0; var da := 1e12; var db := 1e12
	if screens: screens.tick(p, _dt)
	for i in refl.size():
		var d := refl[i].distance_squared_to(p)
		if d < da: db = da; b = a; da = d; a = i
		elif d < db: db = d; b = i
	if refl_lum.size() > maxi(a, b):
		var lm := lerpf(refl_lum[a], refl_lum[b], 0.5 * smoothstep(0.35, 1.0, sqrt(da / maxf(db, 0.01)))); var tg := clampf(pow(eye_ref / lm, 0.55), 0.90, 1.0 + 1.30 * EYE.get(gi_tod, 1.0)); eye = tg if _dt <= 0.0 or absf(_dt) > 0.5 else lerpf(eye, tg, 1.0 - exp(-_dt * 1.5))
	RenderingServer.global_shader_parameter_set("gi_rp", Vector4(a, b, 0.5 * smoothstep(0.35, 1.0, sqrt(da / maxf(db, 0.01))), 1.0))
	if refl.size(): RenderingServer.global_shader_parameter_set("gi_pa", Vector4(refl[a].x, refl[a].y, refl[a].z, 0.0)); RenderingServer.global_shader_parameter_set("gi_pb", Vector4(refl[b].x, refl[b].y, refl[b].z, 0.0))
var pb_live := {}; var pb_pool: Array[RigidBody3D] = []
## parked cars near the action get real bodies, so they can be hit and thrown
func _parked_update(p: Vector3) -> void:
	var c := Vector2i(floori(p.x / 40.0), floori(p.z / 40.0)); var want := {}
	for x in range(-1, 2):
		for z in range(-1, 2):
			for i in parked_body.get(c + Vector2i(x, z), []): want[i] = true
	for i in pb_live.keys():
		if not want.has(i) and pb_live[i].freeze: pb_live[i].queue_free(); pb_live.erase(i)
	for i in want:
		if pb_live.has(i) or props.parked[i].has_meta("moved"): continue
		var mi: MeshInstance3D = props.parked[i]; var b := RigidBody3D.new(); b.freeze = true; b.freeze_mode = RigidBody3D.FREEZE_MODE_STATIC; b.collision_layer = 8; b.collision_mask = 1 | 2 | 4 | 8; b.mass = 1350.0; b.set_meta("parked", mi); b.physics_material_override = Traffic.steel(); b.center_of_mass_mode = RigidBody3D.CENTER_OF_MASS_MODE_CUSTOM; b.center_of_mass = Vector3(0, 0.48, 0); b.angular_damp = 0.4
		var ab := mi.mesh.get_aabb(); var cs := CollisionShape3D.new(); var bx := BoxShape3D.new(); bx.size = ab.size * Vector3(0.92, 0.75, 0.98); cs.shape = bx; cs.position = Vector3(0, ab.size.y * 0.52, 0); b.add_child(cs); add_child(b); b.global_transform = mi.global_transform; pb_live[i] = b
func hit_parked(b: RigidBody3D, vel: Vector3) -> void:
	var mi: MeshInstance3D = b.get_meta("parked"); if not b.freeze: return
	b.freeze = false; mi.set_meta("moved", true); mi.reparent(b); Traffic.shove(b, Vector3.ZERO, vel)
func _physics_process(dt_: float) -> void: var t0_ := Time.get_ticks_usec(); _phys(dt_); Prof.add("world.p", t0_)
func _phys(_dt: float) -> void:
	if follow == null or not ready_ok: return
	_parked_update(follow.global_position)
	for i in pb_live: if not pb_live[i].freeze: Traffic.calm(pb_live[i])
	if probe.visible and follow.global_position.distance_squared_to(_pp) > float(q.get("probe_d", 24.0)) ** 2: _pp = follow.global_position; probe.global_position = _pp + Vector3.UP * 1.2
## returns knocked street furniture near a car
func knock(v: Vehicle) -> Array:
	var r := []; var p := v.global_position; var k := Vector2i(floori(p.x / 12.0), floori(p.z / 12.0))
	for x in range(-1, 2):
		for z in range(-1, 2):
			for e in kn.get(k + Vector2i(x, z), []):
				if e[3]: continue
				var l := v.global_transform.affine_inverse() * (e[1] as Vector3)
				if absf(l.x) < 1.35 and absf(l.z) < 2.7 and absf(l.y) < 1.5: e[3] = true; r.append(e)
	return r
func throw_prop(e: Array, vel: Vector3) -> void:
	var nm: String = e[0]; var pos: Vector3 = e[1]; Prof.mark("throw " + nm)
	for c in props.get_children():
		if c is MultiMeshInstance3D and String(c.name).begins_with(nm + "_"):
			var mm: MultiMesh = c.multimesh
			for i in mm.instance_count:
				if (mm.get_instance_transform(i).origin + c.position).distance_squared_to(pos) < 0.05:
					_hide(mm, i)
					if nm == "citylight": _posters(pos)
					elif nm == "hydrant": _geyser(pos)
					_debris(mm.mesh, Transform3D(Basis(Vector3.UP, e[2]), pos), vel, KNOCK[nm]); return
## a sheared hydrant: water shoots up until somebody shuts the main
var _gm: ShaderMaterial; var gey: Array = []
func _geyser(pos: Vector3) -> void:
	if gey.size() > 2: gey[0].queue_free(); gey.pop_front()
	if _gm == null: _gm = ShaderMaterial.new(); _gm.shader = load("res://shaders/spray.gdshader"); _gm.set_shader_parameter("tex", load("res://assets/fx/spray.png")); _gm.set_shader_parameter("dens", 0.55)
	var qm := QuadMesh.new(); qm.size = Vector2(1, 1); qm.material = _gm; var pm := ShaderMaterial.new(); pm.shader = load("res://shaders/geyser_p.gdshader"); var g := GPUParticles3D.new(); g.process_material = pm; g.draw_pass_1 = qm; g.amount = 110; g.lifetime = 1.9; g.local_coords = false; g.visibility_aabb = AABB(Vector3(-5, -1, -5), Vector3(10, 10, 10)); g.fixed_fps = 0; add_child(g); g.global_position = pos + Vector3.UP * 0.1; g.set_instance_shader_parameter("gy", pos.y); gey.append(g)
	if Snd.has("pro/fx/hydrant.wav"): var a := AudioStreamPlayer3D.new(); a.stream = Snd.fxloop("hydrant"); a.unit_size = 7.0; a.max_distance = 90.0; a.bus = "SFX"; g.add_child(a); a.play()
	var tw := g.create_tween(); tw.tween_interval(22.0); tw.tween_method(func(x: float): pm.set_shader_parameter("pw", x), 1.0, 0.0, 6.0); tw.tween_callback(func(): gey.erase(g); g.queue_free())
var hidden := []
func _hide(mm: MultiMesh, i: int) -> void: hidden.append([mm, i, mm.get_instance_transform(i)]); mm.set_instance_transform(i, Transform3D(Basis().scaled(Vector3.ONE * 0.001), Vector3.DOWN * 40.0))
func _posters(pos: Vector3) -> void:
	for c in props.get_children():
		if c is MultiMeshInstance3D and String(c.name).begins_with("ad_"):
			for i in c.multimesh.instance_count: if Vector2(c.multimesh.get_instance_transform(i).origin.x - pos.x, c.multimesh.get_instance_transform(i).origin.z - pos.z).length() < 0.4: _hide(c.multimesh, i)
## a new race finds the streets tidied up
func tidy() -> void:
	for h in hidden: h[0].set_instance_transform(h[1], h[2])
	hidden.clear()
	for g in gey: if is_instance_valid(g): g.queue_free()
	gey.clear()
	for k in kn:
		for e in kn[k]: e[3] = false
func _debris(mesh: Mesh, x: Transform3D, vel: Vector3, m: float) -> void:
	var b := RigidBody3D.new(); b.mass = m; b.collision_layer = 0; b.collision_mask = 1 | 2; var ab := mesh.get_aabb(); var cs := CollisionShape3D.new(); var bx := BoxShape3D.new(); bx.size = ab.size * 0.9; cs.shape = bx; cs.position = ab.get_center(); b.add_child(cs); var mi := MeshInstance3D.new(); mi.mesh = mesh; b.add_child(mi); add_child(b)
	b.global_transform = x.translated(Vector3.UP * 0.1); b.linear_velocity = vel * randf_range(0.7, 1.05) + Vector3.UP * randf_range(2.0, 5.5); b.angular_velocity = Vector3(randf_range(-7, 7), randf_range(-7, 7), randf_range(-7, 7)); get_tree().create_timer(6.0).timeout.connect(b.queue_free)
## light shafts and haze density for the current time of day
func _vfog() -> void:
	var e := env.env; if not e.volumetric_fog_enabled or env.cur == "": return
	var d: Array = {"day": [0.0007, Color(0.95, 0.97, 1.0), 0.55], "golden": [0.0020, Color(1.0, 0.93, 0.84), 0.72], "overcast": [0.0034, Color(0.95, 0.97, 1.0), 0.3], "dusk": [0.0026, Color(0.92, 0.90, 1.0), 0.6], "night": [0.0050, Color(0.90, 0.94, 1.0), 0.45]}[env.cur]
	e.volumetric_fog_density = d[0] * (1.7 if env.rain else 1.0); e.volumetric_fog_albedo = d[1]; e.volumetric_fog_anisotropy = d[2]; e.volumetric_fog_length = 190.0; e.volumetric_fog_detail_spread = 1.6; e.volumetric_fog_ambient_inject = 0.05; e.volumetric_fog_sky_affect = 0.0; e.volumetric_fog_gi_inject = 0.0; env.sun.light_volumetric_fog_energy = 1.6; e.volumetric_fog_temporal_reprojection_enabled = true
func lights_env() -> void:
	var n: float = SkyEnv.P[env.cur].night if env.cur != "" else 0.0; lamps.visible = n > 0.4; lamps.strength = n
## under rain clouds the sun throws no shadow worth a second drawing of all cars (the shade under them is baked)
func _shadow() -> void: env.sun.shadow_enabled = int(q.get("shadows", 1)) > (1 if env.rain else 0); env.env.ssr_enabled = int(q.get("ssr", 0)) > 0 and not env.rain      # in the rain the cars have their own mirror (road_mirror.gd)
## weather between dry and rain, in steps too small to see: water on the road 0..1, rain in the air 0..1, light that the clouds let through 0..1
var dazzle := 1.0; var storm_sun := 1.0; var veil_a := 1.0; var veil_b := 1.0; var _hr := 0.0      # clouds of the passing day, clouds of a thunderstorm
func set_veil(a: float, b: float) -> void:
	if absf(a - veil_a) + absf(b - veil_b) < 0.004 and not (a * b > 0.999 and veil_a * veil_b < 0.999): return
	veil_a = a; veil_b = b; (env.env.sky.sky_material as ShaderMaterial).set_shader_parameter("veil", a * b); _haze(_hr); RenderingServer.global_shader_parameter_set("gi_gain", _gain() * _dim())
func _gain() -> float: return GAIN[env.cur]
func _dim() -> float: return lerpf(lerpf(0.46, 1.0, clampf((veil_b - 0.34) / 0.66, 0.0, 1.0)), 1.0, float(SkyEnv.P[env.cur].night) * 0.7)
func weather(lvl: float, r: float, sun_k: float) -> void:
	sun_k *= storm_sun
	var was := env.rain; env.lvl = lvl; env.rain = r > 0.35; var p: Dictionary = SkyEnv.P[env.cur]; var R := RenderingServer; env.sun.light_energy = _sun_e() * (lerpf(1.0, 0.35, r) if p.e > 0.3 else 1.0) * sun_k; R.global_shader_parameter_set("sun_color", p.sun * env.sun.light_energy); R.global_shader_parameter_set("wetness", lvl); R.global_shader_parameter_set("rain_amount", r); _hr = r; _haze(r)
	if was != env.rain: _shadow(); _vfog()
func _sun_e() -> float: return SkyEnv.P[env.cur].e
func _haze(r: float) -> void: var p: Dictionary = SkyEnv.P[env.cur]; RenderingServer.global_shader_parameter_set("haze_p", Vector4(p.fd * lerpf(1.0, 1.35, r), p.sky_e * veil_b, 0.0045 if p.night < 0.5 else 0.007, {"dusk": 0.62, "golden": 1.15}.get(env.cur, 0.0)))
func set_time(t: String, wet: bool, damp := false) -> void: env.apply(t, wet, damp); _shadow(); set_gi(t); screens.set_time(t, wet); _vfog(); lights_env(); traffic.dark = LampGlow.dark(float(SkyEnv.P[t].night), 1.0 if wet else 0.0)
## ---- quality
func apply_quality(s: Dictionary) -> void:
	q = s; var e := env.env; var sun := env.sun
	var d: float = s.get("lod", 230.0)
	for g in ["arch", "glass"]:
		for n in city.get_node(g + "1").get_children(): n.visibility_range_begin = d
		for n in city.get_node(g + "0").get_children(): n.visibility_range_end = d
	for n in city.get_node("rail").get_children(): n.visibility_range_end = d
	for n in city.get_node("sign").get_children(): n.visibility_range_end = d * 2.2
	for n in city.get_node("decal").get_children(): n.visibility_range_end = d * 0.8
	_shadow(); var m := [DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS, DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS, DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS, DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS]; sun.directional_shadow_mode = m[s.shadows]; sun.directional_shadow_max_distance = [50.0, 60.0, 110.0, 160.0][s.shadows]
	if s.shadows <= 1: sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	else: sun.directional_shadow_split_1 = 0.045; sun.directional_shadow_split_2 = 0.13; sun.directional_shadow_split_3 = 0.36
	sun.light_angular_distance = 0.4 if s.shadows > 1 else 0.0; sun.shadow_blur = 1.0 if s.shadows > 1 else 0.9      # the few samples of the lower settings leave dots in a shadow that softens with distance
	RenderingServer.directional_shadow_atlas_set_size([1024, 2048, 4096, 8192][s.shadows], true); RenderingServer.directional_soft_shadow_filter_set_quality([RenderingServer.SHADOW_QUALITY_HARD, RenderingServer.SHADOW_QUALITY_SOFT_VERY_LOW, RenderingServer.SHADOW_QUALITY_SOFT_LOW, RenderingServer.SHADOW_QUALITY_SOFT_HIGH][s.shadows])
	e.ssao_enabled = s.ssao > 0; e.ssao_radius = 1.6; e.ssao_intensity = 2.0; e.ssao_light_affect = 0.15
	if s.ssao > 0: RenderingServer.environment_set_ssao_quality([RenderingServer.ENV_SSAO_QUALITY_VERY_LOW, RenderingServer.ENV_SSAO_QUALITY_LOW, RenderingServer.ENV_SSAO_QUALITY_HIGH][s.ssao - 1], s.ssao < 2, 0.5, 2, 60.0, 180.0)
	e.ssil_enabled = s.gi > 0; e.sdfgi_enabled = s.gi > 1
	if s.gi > 1: e.sdfgi_cascades = 4; e.sdfgi_min_cell_size = 0.4; e.sdfgi_use_occlusion = true
	_shadow(); e.ssr_max_steps = [16, 32, 64][maxi(s.ssr - 1, 0)]; e.ssr_fade_in = 0.1; e.ssr_fade_out = 2.0; e.ssr_depth_tolerance = 0.4
	e.volumetric_fog_enabled = s.vfog > 0; _vfog()
	RenderingServer.environment_set_volumetric_fog_volume_size(160 if s.vfog > 1 else 112, 128 if s.vfog > 1 else 80); RenderingServer.environment_set_volumetric_fog_filter_active(true)
	RenderingServer.environment_set_ssr_half_size(s.ssr < 3); RenderingServer.environment_set_ssil_quality(RenderingServer.ENV_SSIL_QUALITY_HIGH if s.gi > 0 and s.ssao > 2 else RenderingServer.ENV_SSIL_QUALITY_MEDIUM, false, 0.5, 4, 50.0, 300.0); RenderingServer.environment_glow_set_use_bicubic_upscale(s.detail > 1)
	RenderingServer.positional_soft_shadow_filter_set_quality([RenderingServer.SHADOW_QUALITY_HARD, RenderingServer.SHADOW_QUALITY_SOFT_LOW, RenderingServer.SHADOW_QUALITY_SOFT_MEDIUM, RenderingServer.SHADOW_QUALITY_SOFT_HIGH][s.shadows])
	lamps.setup(props.data.lamps, [0, 0, 10, 26][s.get("lights", 0)], [0, 0, 0, 5][s.get("lights", 0)]); lights_env()
	var gc: int = [4200, 9000, 30000, 74000][s.get("grass", 0)]; grass.visible = gc > 0
	if gc > 0 and (grass.multimesh == null or grass.multimesh.instance_count != gc): grass.setup(gc, [20.0, 40.0, 74.0, 120.0][s.get("grass", 0)])
	e.glow_enabled = s.glow > 0
	fronts.textures(1 if s.detail == 0 else 0); fronts.ranges([[0.0, 74.0, 165.0, 320.0, 1500.0], [0.0, 95.0, 200.0, 400.0, 1600.0], [42.0, 80.0, 190.0, 480.0, 1800.0], [80.0, 150.0, 320.0, 800.0, 2200.0]][s.detail], int(s.shadows) >= 2)
	for n in city.get_node("shadow").get_children(): n.visible = s.shadows >= 2
	for c in props.get_children():
		if c is MultiMeshInstance3D and c.has_meta("sh"): c.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if s.shadows >= 2 and int(c.get_meta("sh")) == 0 else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	props.tree_ranges(s.detail)
	probe.visible = s.probe > 0; _pp = Vector3(1e9, 0, 0)
	Props.car_lod = [0.6, 0.7, 1.0, 1.6][s.detail]; Props.car_far = [30.0, 42.0, 75.0, 150.0][s.detail]; CarVisual.far_d = [12.5, 18.0, 40.0, 90.0][s.detail]
	for mi in props.parked: Props.car_range(mi, [95.0, 150.0, 260.0, 520.0][s.detail]); mi.lod_bias = Props.car_lod
	for c in traffic.cars: c.mi.lod_bias = Props.car_lod; Props.car_range(c.mi, 420.0)
	var tm: float = [0.35, 0.6, 1.2, 2.6][s.detail]
	for c in props.get_children():
		if c is MultiMeshInstance3D and c.name.get_slice("_", 0) in Props.SCAN: c.visibility_range_end = 85.0 * tm + 132.0
		elif c.has_meta("dr"): var dr: float = c.get_meta("dr"); c.visibility_range_end = dr * (clampf(tm, 0.55, 1.8) if dr < 300.0 else 1.0) + (38.0 if dr < 300.0 else 240.0)
