class_name Cockpit
extends Node3D
## The place of the driver: cabin, living instruments, mirrors, wipers and rain on the glass. Only the own car has one, and only while somebody looks out of it.
static func has(cid: String) -> bool: return ResourceLoader.exists("res://assets/cars/cab/%s.scn" % CarVisual.body_of(cid))
static var _tx := {}
var vis: CarVisual; var h: Dictionary; var eye := Vector3.ZERO; var sheet: CabSheet; var vp: SubViewport; var mv: SubViewport; var mc: Camera3D; var mat: ShaderMaterial; var gmat: ShaderMaterial; var wheel: Node3D; var wb: Transform3D; var nee := {}; var wip: Array = []; var wx: Array = []; var on := false; var _f := 0; var wph := 0.0; var wmode := 1; var wsp := 0.0; var _hid: Array = []; var det := 1; var n_rpm := 0.0; var n_spd := 0.0; var wet_g := 0.0; var wst := 0.0; var half := 0; var sw: AudioStreamPlayer
func setup(v: CarVisual, vmax := 300.0) -> bool:
	vis = v; var id := CarVisual.body_of(v.id); if not has(id): return false
	h = JSON.parse_string(FileAccess.get_file_as_string("res://data/cab/%s.json" % id)); h.vmax = vmax; eye = Vector3(h.eye[0], h.eye[1], h.eye[2]); var root: Node3D = (load("res://assets/cars/cab/%s.scn" % id) as PackedScene).instantiate()
	if _tx.is_empty(): _tx.a = Land.blk_file("res://assets/cars/cab/k_a.blk"); _tx.n = Land.blk_file("res://assets/cars/cab/k_n.blk")
	det = int(Game.g("detail")); vp = SubViewport.new(); var W := [1024, 1536, 1536, 2048][det] as int; vp.size = Vector2i(W, W / 2); vp.disable_3d = true; vp.msaa_2d = Viewport.MSAA_4X; vp.render_target_update_mode = SubViewport.UPDATE_DISABLED; add_child(vp); sheet = CabSheet.new(); sheet.h = h; sheet.W = W; sheet.H = W / 2; sheet.size = vp.size; vp.add_child(sheet)
	mv = SubViewport.new(); mv.size = [Vector2i(480, 114), Vector2i(800, 190), Vector2i(1120, 266), Vector2i(1440, 342)][det]; mv.render_target_update_mode = SubViewport.UPDATE_DISABLED; mv.positional_shadow_atlas_size = 0; mv.mesh_lod_threshold = 6.0; add_child(mv); mc = Camera3D.new(); mc.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF; mc.near = 0.3; mc.far = 700.0; mc.fov = 17.0; mc.cull_mask &= ~16; mv.add_child(mc)
	mat = WorldMats.sh("cabin", {"ka": _tx.a, "kn": _tx.n, "sheet": vp.get_texture(), "back": mv.get_texture(), "amb_y": eye.y - 0.25}); gmat = WorldMats.sh("cabin_glass", {"noise_tex": load("res://assets/tex/noise.png")}); mat.set_shader_parameter("glow_p", Vector3(h.wheel[0], h.wheel[1] + 0.16, h.wheel[2] - 0.10)); mat.set_shader_parameter("glow_s", Vector3(0, h.wheel[1] + 0.05, h.wheel[2] - 0.05))
	for c in root.get_children():
		root.remove_child(c); c.owner = null; add_child(c); var m := c as MeshInstance3D; var n := String(c.name)
		if n == "ext":
			var src := {}
			for b in ["body", "bodyglass"]: if v.body.has_node(b): var q: MeshInstance3D = v.body.get_node(b); for k in q.mesh.get_surface_count(): var o := q.mesh.surface_get_material(k); src[o.resource_name if o else ""] = q.get_active_material(k)
			for k in m.mesh.get_surface_count(): m.set_surface_override_material(k, src.get(m.mesh.surface_get_material(k).resource_name))
			m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON; m.layers = 1
		elif n == "glass": m.material_override = gmat; m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		else:
			m.material_override = mat; m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if det > 0 and n in ["static", "wheel"] else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			if n == "wheel": wheel = m; wb = m.transform
			elif n.begins_with("needle_"): nee[n.substr(7)] = [m, m.transform]
			elif n.begins_with("wiper"): wip.append(m)
	root.free(); var i := 0
	for w in h.wipers:
		var L := []
		for x in w.x: L.append(Transform3D(Basis(Vector3(x[0], x[3], x[6]), Vector3(x[1], x[4], x[7]), Vector3(x[2], x[5], x[8])), Vector3(x[9], x[10], x[11])))
		wx.append(L); gmat.set_shader_parameter("w%d" % i, Vector4(w.pivot[0], w.pivot[1], w.r0, w.len)); i += 1
	if wip.size(): _wipe(0.0)
	visible = false; return true
## on: the cabin is drawn instead of the closed body
func show_cab(b: bool) -> void:
	if b == on: return
	on = b; visible = b; vp.render_target_update_mode = SubViewport.UPDATE_ONCE if b else SubViewport.UPDATE_DISABLED; mv.render_target_update_mode = SubViewport.UPDATE_ONCE if b else SubViewport.UPDATE_DISABLED
	if b:
		for c in vis.body.get_children():
			if c is Node3D and c != self and c.visible and (c == vis.steer_node or not h.open and (String(c.name) in ["body", "bodyglass"] or c.has_meta("far"))): c.visible = false; _hid.append(c)
	else:
		for n in _hid: if is_instance_valid(n): n.visible = true
		_hid.clear()
func _wipe(f: float) -> void:      # 0 at rest, 1 at the far end
	for i in wip.size(): var L: Array = wx[i]; var p := clampf(f, 0.0, 1.0) * (L.size() - 1); var k := mini(int(p), L.size() - 2); wip[i].transform = (L[k] as Transform3D).interpolate_with(L[k + 1], p - k)
static func _turn(t: Transform3D, a: float) -> Transform3D: return t * Transform3D(Basis(Vector3(0, 0, 1), a), Vector3.ZERO)
const A0 := 2.356; const A1 := 7.069
func _needle(n: String, f: float, a0 := A0, a1 := A1) -> void: if nee.has(n): nee[n][0].transform = _turn(nee[n][1], -(lerpf(a0, a1, clampf(f, -0.02, 1.03)) + PI * 0.5))
func cycle_wipers() -> String: wmode = (wmode + 1) % 4; return ["off", "auto", "slow", "fast"][wmode]
## v may be null: then the cabin only shows itself (tests, showroom)
func tick(dt: float, v: Vehicle, cam: Camera3D, night: float, rain: float, expo := 1.0) -> void:
	if not on: return
	_f += 1; var s := sheet.s; s.time += dt
	if v:
		s.v = v.speed * 3.6; s.rpm = v.rpm; s.red = float(v.spec.red); s.gear = v.gear if not v.rev else -1; s.ev = float(v.spec.idle) == 0.0; s.nitro = v.nitro; s.boost = v.boost; s.odo = v.odo; s.hand = v.in_hand; s.abs = v.abs_active; s.esc = v.esc_active or v.tcs_active; s.dmg = v.dmg_eng; s.temp = 84.0 + 14.0 * v.eng_load + 30.0 * v.dmg_eng; s.pwr = absf(v.eng_load); s.sig = v.sig; s.haz = v.hazard; s.blink = fmod(s.time, 0.72) < 0.36; s.low = v.lamps == 2 or (v.lamps == 0 and night > 0.3); s.high = v.high; s.mph = int(Game.s.units) != 0
		wheel.transform = _turn(wb, -v.steer * 7.0)
	else: wheel.transform = _turn(wb, 0.0)
	n_rpm = lerpf(n_rpm, s.rpm, 1.0 - exp(-dt * 22.0)) if dt > 0.0 else s.rpm; n_spd = lerpf(n_spd, absf(s.v), 1.0 - exp(-dt * 14.0)) if dt > 0.0 else absf(s.v)
	_needle("rpm", n_rpm / ((ceilf(s.red / 1000.0) + 1.0) * 1000.0) if not s.ev else s.pwr); _needle("spd", n_spd * (0.621371 if s.mph else 1.0) / float(h.get("sp_max", 320.0))); var b0 := deg_to_rad(150); var b1 := deg_to_rad(390); _needle("fuel", 0.72, b0, b1); _needle("temp", clampf((s.temp - 50.0) / 80.0, 0.0, 1.0), b0, b1); _needle("boost", 0.33 + s.boost * 0.5, b0, b1); _needle("oil", 0.25 + 0.5 * clampf(s.rpm / 6000.0, 0.0, 1.0), b0, b1); _needle("afr", 0.68, b0, b1)
	# wipers: by themselves the faster the harder it rains
	var want := 0.0
	if wmode == 1: want = clampf(rain * 1.2, 0.0, 1.25) if rain > 0.02 else 0.0
	elif wmode == 2: want = 0.55
	elif wmode == 3: want = 1.25
	if want > 0.0 or wph > 0.0: wph += dt * (maxf(want, 0.6)); if wph >= 1.0: wph = fmod(wph, 1.0) if want > 0.0 else 0.0
	var hf := 0 if wph <= 0.0 else (1 if wph < 0.5 else 2)
	if hf != half and hf > 0 and wip.size() and v:
		if sw == null and Snd.has("pro/amb/wiper.ogg"): sw = AudioStreamPlayer.new(); sw.stream = load("res://assets/audio/pro/amb/wiper.ogg"); sw.bus = "SFX"; add_child(sw)
		if sw: sw.volume_db = -15.0 + (3.0 if rain < 0.05 else 0.0); sw.pitch_scale = clampf(0.72 + 0.34 * maxf(want, 0.6), 0.8, 1.25) * randf_range(0.97, 1.03); sw.play()
	half = hf
	var fw := 0.5 - 0.5 * cos(wph * TAU)
	if wip.size(): _wipe(fw)
	var dir := 1.0 if wph < 0.5 else -1.0; wet_g = lerpf(wet_g, 1.0 if rain > 0.02 else 0.0, 1.0 - exp(-dt * 0.5)) if dt > 0.0 else (1.0 if rain > 0.02 else 0.0)
	gmat.set_shader_parameter("wiping", 1.0 if want > 0.0 or wph > 0.0 else 0.0); gmat.set_shader_parameter("drops", wet_g * clampf(0.35 + rain, 0.0, 1.0)); gmat.set_shader_parameter("speed", absf(v.speed) if v else 0.0)
	for i in h.wipers.size(): gmat.set_shader_parameter("s%d" % i, Vector4(h.wipers[i].a0, h.wipers[i].a1, fw, dir))
	var lum := lerpf(2.6, 0.24, smoothstep(0.0, 0.8, night)) / maxf(expo, 0.05); mat.set_shader_parameter("lum", lum); if cam: mat.set_shader_parameter("cam_x", ((global_transform.affine_inverse() * cam.global_position).x - eye.x) * 1.6)
	var gl := sheet.ac * 0.0035 * night / maxf(expo, 0.05); mat.set_shader_parameter("glow", Vector3(0.010, 0.011, 0.012) * night * 0.12 / maxf(expo, 0.05)); mat.set_shader_parameter("amb", Vector3(gl.r, gl.g, gl.b) * 0.6)
	if _f % (2 if det > 1 else 3) == 1: sheet.queue_redraw(); vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	if cam and (_f < 3 or _f % [4, 3, 2, 1][det] == 0):
		var g := global_transform; mc.global_transform = Transform3D(g.basis.orthonormalized().rotated(g.basis.y.normalized(), PI), g * Vector3(0, eye.y + 0.10, float(vis.meta.size[1]) * 0.5 - 0.35)); mc.attributes = cam.attributes; mv.render_target_update_mode = SubViewport.UPDATE_ONCE
