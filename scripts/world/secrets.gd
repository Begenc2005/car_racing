class_name Secrets
extends Node3D
## Things that are on no map. Every riddle looks after itself; what has been found stays found.
const ALL := ["hall", "camp", "strip", "liner", "mono", "sat", "mast", "ufo", "ghost", "echo", "lake", "phone"]
const MONEY := 12000
var w: World; var land: Land; var t := 0.0; var rng := RandomNumberGenerator.new(); var main: Node; var D: Dictionary; var night := false; var free := false; var body: StaticBody3D
static func has(k: String) -> bool: return Game.d.get("found", {}).has(k)
static func count() -> int: return Game.d.get("found", {}).size()
func setup(world: World) -> void:
	w = world; rng.seed = 11; add_to_group("secrets"); main = get_tree().get_first_node_in_group("main"); body = StaticBody3D.new(); body.collision_layer = 2; body.collision_mask = 0; body.set_meta("surface", "wall"); add_child(body)
	if w is Canyon: land = w; D = Land.js("_things"); _things(); _mine(); _strip(); _mono(); _sat(); _mast(); _ufo(); _ghost(); _camp()
	elif w is Land: land = w; _lake()
	else: _phone()
func found(k: String) -> void:
	if has(k) or not free: return
	if not Game.d.has("found"): Game.d.found = {}
	Game.d.found[k] = 1; Game.d.money += MONEY; Game.d.xp = int(Game.d.get("xp", 0)) + 900; Game.save(); Snd.play("desert/found.wav", -3.0)
	if main and main.get("hud") and main.hud: main.hud.riddle(k)
	w.extra_ways = _ways()
	if main and main.get("hud") and main.hud: main.hud.more_roads(w.extra_ways)
## hidden roads that are known by now
func _ways() -> Array:
	var o := []; var H: Dictionary = land.info.get("hid", {}) if land else {}
	for k in H: if {"x1a": has("hall"), "x1b": has("hall"), "x2": has("camp"), "x3a": has("strip"), "x3b": has("strip")}.get(k, false): o.append(_line(H[k]))
	return o
static func _line(a: Array) -> PackedVector3Array:
	var p := PackedVector3Array(); for i in range(0, a.size(), 3): p.append(Vector3(a[i], a[i + 1], a[i + 2]))
	return p
func _me() -> Vehicle: return w.follow if is_instance_valid(w.follow) and w.follow is Vehicle else null
func _seen(p: Vector3) -> bool: var c := get_viewport().get_camera_3d(); return c != null and c.is_position_in_frustum(p)
# ---------------------------------------------------------------- small parts
static var _q: QuadMesh
func glint(p: Vector3, c: Color, big := 1.0, parent: Node3D = null) -> MeshInstance3D:
	if _q == null: _q = QuadMesh.new(); _q.size = Vector2(2, 2)
	var m := MeshInstance3D.new(); m.mesh = _q; var s := ShaderMaterial.new(); s.shader = load("res://shaders/glint.gdshader"); m.material_override = s; m.extra_cull_margin = 60.0; m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; (parent if parent else self).add_child(m); m.position = p; m.set_instance_shader_parameter("tint", c); m.set_instance_shader_parameter("big", big); return m
func lamp(p: Vector3, c: Color, e: float, r: float, parent: Node3D = null) -> OmniLight3D:
	var l := OmniLight3D.new(); l.light_color = c; l.light_energy = e; l.omni_range = r; l.omni_attenuation = 1.4; l.shadow_enabled = false; l.light_cull_mask = 1 | 2 | 8; l.distance_fade_enabled = true; l.distance_fade_begin = 90.0; l.distance_fade_length = 30.0; (parent if parent else self).add_child(l); l.position = p; return l
func voice(f: String, p: Vector3, db: float, reach: float, parent: Node3D = null) -> AudioStreamPlayer3D:
	var a := AudioStreamPlayer3D.new(); a.stream = Snd.loop("desert/" + f + ".wav"); a.volume_db = db; a.max_distance = reach; a.unit_size = reach * 0.10; a.bus = "SFX"; a.attenuation_model = AudioStreamPlayer3D.ATTENUATION_INVERSE_DISTANCE; (parent if parent else self).add_child(a); a.position = p; return a
## a looping voice only costs something while somebody can hear it
func _hear(a: AudioStreamPlayer3D, p: Vector3) -> void:
	var n: bool = a.global_position.distance_to(p) < a.max_distance
	if n and not a.playing: a.play(rng.randf() * 3.0)
	elif not n and a.playing: a.stop()
# ---------------------------------------------------------------- what stands around
const SOLID := ["hangar", "airliner", "satcrash", "oldtank", "drums", "cart", "crate", "mast"]; const DUST := {"airliner": 0.22, "hangar": 0.34, "satcrash": 0.42, "oldtank": 0.30, "drums": 0.35, "cart": 0.40, "crate": 0.30, "mast": 0.18, "tent": 0.30}; const REACH := {"airliner": 5200.0, "hangar": 4200.0, "mast": 4200.0, "oldtank": 1800.0, "satcrash": 900.0}
var mats := {}
func _mesh(id: String) -> Mesh:
	var m := Props.decor_mesh(id)
	for i in m.get_surface_count(): var s: ShaderMaterial = m.surface_get_material(i); s.set_shader_parameter("dust", DUST.get(id, 0.0)); s.set_shader_parameter("dust_n", load("res://assets/tex/noise.png"))
	return m
func _things() -> void:
	var me := {}; var sh := {}
	for q in D.prop:
		var id: String = q.id
		if not ResourceLoader.exists("res://assets/decor/%s.glb" % id): continue      # licensed models are not part of the public source
		if not me.has(id): me[id] = _mesh(id); sh[id] = me[id].create_trimesh_shape() if id in SOLID else null
		var x := Transform3D((Basis(Vector3.UP, q.a) * Basis(Vector3.RIGHT, q.p) * Basis(Vector3.BACK, q.r)).scaled(Vector3.ONE * float(q.s)), Vector3(q.x, q.y, q.z)); var mi := MeshInstance3D.new(); mi.mesh = me[id]; mi.transform = x; mi.visibility_range_end = REACH.get(id, 420.0); mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON; add_child(mi)
		if sh[id] and int(q.solid): var c := CollisionShape3D.new(); c.shape = sh[id]; body.add_child(c); c.transform = x
	# the sign of the roadhouse: one letter has a loose contact
	var g: Array = D.site.sign; var b := Basis(Vector3.UP, g[3])
	for sd in [1.0, -1.0]: for L in [["MESA", 1.15, 150, Color(1.0, 0.30, 0.12)], ["ROADHOUSE", 0.45, 96, Color(0.35, 0.95, 1.0)]]: var l := Label3D.new(); l.text = L[0]; l.font = load("res://assets/fonts/RussoOne-Regular.ttf"); l.font_size = L[2]; l.pixel_size = 0.0085; l.modulate = L[3]; l.outline_size = 0; l.shaded = false; l.double_sided = false; add_child(l); l.transform = Transform3D(b.rotated(Vector3.UP, 0.0 if sd > 0.0 else PI), Vector3(g[0], g[1] + 6.25 + L[1], g[2]) + b.z * 0.19 * sd); l.visibility_range_end = 900.0; neon.append([l, L[3]])
var neon := []
# ---------------------------------------------------------------- the forgotten mine
var boards: Array = []; var bgone := -1.0; var mouth := Vector3.ZERO; var mdir := Vector3.ZERO; var cryst: ShaderMaterial; var pool: ShaderMaterial; var cave := []; var ctr := Vector3.ZERO; var src := []; var hum: AudioStreamPlayer3D; var puls := 1.0; var sing := 0.0
func _prism(st: SurfaceTool, o: Vector3, ax: Vector3, len: float, r: float) -> void:
	var u := ax.cross(Vector3(0.31, 0.2, 0.93)).normalized(); var v := ax.cross(u); var tip := o + ax * len; var n := 6; var ring := []; for i in n: var a := TAU * i / n; ring.append((u * cos(a) + v * sin(a)) * r * (0.85 + 0.15 * float(i % 2)))
	for i in n:
		var p0: Vector3 = o + ring[i]; var p1: Vector3 = o + ring[(i + 1) % n]; var q0: Vector3 = o + ax * len * 0.78 + ring[i] * 0.86; var q1: Vector3 = o + ax * len * 0.78 + ring[(i + 1) % n] * 0.86
		for f in [[p0, q0, q1, p1], [q0, tip, q1]]:
			var nn: Vector3 = ((f[2] as Vector3) - f[0]).cross((f[1] as Vector3) - f[0]).normalized(); if nn.dot((f[0] as Vector3) - o - ax * len * 0.4) < 0.0: nn = -nn
			for k in ([0, 1, 2, 0, 2, 3] if f.size() == 4 else [0, 1, 2]): st.set_normal(nn); st.set_uv(Vector2(0, clampf((f[k] - o).dot(ax) / len, 0.0, 1.0))); st.add_vertex(f[k])
func _mine() -> void:
	var m: Array = D.site.mouth; mouth = Vector3(m[0], m[1], m[2]); mdir = Vector3(m[3], 0, m[4]); _boards(); var C: Array = land.info.cave; for c in C: cave.append(c)
	var mid: Array = cave[cave.size() / 2]; ctr = Vector3(mid[0], mid[1], mid[2]); var noise: Texture2D = load("res://assets/tex/noise.png"); cryst = ShaderMaterial.new(); cryst.shader = load("res://shaders/crystal.gdshader"); cryst.set_shader_parameter("noise_tex", noise)
	var kinds: Array[Mesh] = []
	for k in 3:      # three druses, used again and again in other sizes and turns
		var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for i in 9 + k * 3: var a := rng.randf() * TAU; var tl := rng.randf_range(0.0, 0.95) * (0.3 + 0.7 * float(i) / 9.0); var ax := Vector3(cos(a) * sin(tl), cos(tl), sin(a) * sin(tl)).normalized(); _prism(st, Vector3(cos(a), 0, sin(a)) * rng.randf_range(0.0, 0.42) - ax * 0.15, ax, rng.randf_range(0.45, 1.0) * (1.9 if i < 3 else 1.0), rng.randf_range(0.07, 0.15) * (1.5 if i < 3 else 1.0))
		kinds.append(st.commit())
	var pick := [[], [], []]; var hue := [Color(0.16, 1.0, 0.42), Color(0.10, 0.85, 1.0), Color(0.55, 0.30, 1.0), Color(0.55, 1.0, 0.16)]
	for i in range(3, cave.size() - 3):
		var c: Array = cave[i]; var b: float = c[5]; if b < 0.25: continue
		var r := Vector3(c[3], 0, c[4]); var o := Vector3(c[0], c[1], c[2]); var wd: float = float(c[6]) + 1.25 + b * 21.0; var hh := 5.0 + b * 14.0
		for sd in [-1.0, 1.0]:
			for q in 3:
				var an := rng.randf_range(0.03, 1.25) if q > 0 else rng.randf_range(0.0, 0.16); var x: float = cos(an) * wd * 0.955; var y := 0.25 + sin(an) * (hh - 0.3) * 0.955; if q == 0: x = rng.randf_range(float(c[6]) + 3.0, wd * 0.92); y = -0.35
				var p: Vector3 = o + r * x * float(sd) + Vector3.UP * y; var n: Vector3 = (o + Vector3.UP * 2.5 - p).normalized() if q > 0 else Vector3(rng.randf_range(-0.3, 0.3), 1, rng.randf_range(-0.3, 0.3)).normalized(); if q == 0 and sd > 0.0: continue
				var s := rng.randf_range(0.8, 2.6) * (0.5 + b); var z := Basis(Quaternion(Vector3.UP, n)) * Basis(Vector3.UP, rng.randf() * TAU); var hc: Color = hue[clampi(int(noise_at(p) * 4.0), 0, 3)]; pick[rng.randi() % 3].append([Transform3D(z.scaled(Vector3.ONE * s), p), hc]); if s > 1.9 or q == 0: src.append([p + n * s * 0.9, hc, 0.55 * s])
	# beams as long as a lorry, grown across the hall in half a million years
	var gs_ := SurfaceTool.new(); gs_.begin(Mesh.PRIMITIVE_TRIANGLES); _prism(gs_, Vector3.ZERO, Vector3.UP, 1.0, 0.075); kinds.append(gs_.commit()); pick.append([])
	for i in range(12, cave.size() - 12, 4):
		var c: Array = cave[i]; var b: float = c[5]; var sd := -1.0 if (i / 4) % 2 == 0 else 1.0; var r := Vector3(c[3], 0, c[4]); var f := Vector3(r.z, 0, -r.x); var wd: float = float(c[6]) + 1.25 + b * 21.0; var o := Vector3(c[0], c[1], c[2]); var L := rng.randf_range(9.0, 15.0); var p0: Vector3 = o + r * sd * wd * rng.randf_range(0.72, 0.93) + Vector3.UP * (-1.0 if rng.randf() < 0.6 else 9.0); var ax: Vector3 = (-r * sd * rng.randf_range(0.15, 0.55) + Vector3.UP * (1.0 if p0.y < o.y + 2.0 else -0.35) + f * rng.randf_range(-0.7, 0.7)).normalized()
		if absf((p0 + ax * L - o).dot(r)) < float(c[6]) + 1.5 and (p0 + ax * L).y < o.y + 6.0: continue      # the way stays free
		pick[3].append([Transform3D(Basis(Quaternion(Vector3.UP, ax)).scaled(Vector3.ONE * L), p0), Color(0.62, 1.0, 0.86)]); src.append([p0 + ax * L * 0.45, Color(0.45, 1.0, 0.78), 1.5])
	var back := ShaderMaterial.new(); back.shader = load("res://shaders/crystal_m.gdshader"); back.set_shader_parameter("noise_tex", noise); cmir = back; 
	for k in 4:
		for side in 2:      # the second set hangs upside down below the water: that is the reflection
			var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_custom_data = true; mm.mesh = kinds[k]; mm.instance_count = pick[k].size()
			for i in pick[k].size():
				var x: Transform3D = pick[k][i][0]
				if side == 1: var y := _level(x.origin); x = Transform3D(Basis(Vector3(1, 0, 0), Vector3(0, -1, 0), Vector3(0, 0, 1)) * x.basis, Vector3(x.origin.x, 2.0 * y - x.origin.y, x.origin.z))
				mm.set_instance_transform(i, x); mm.set_instance_custom_data(i, pick[k][i][1])
			var mi := MultiMeshInstance3D.new(); mi.multimesh = mm; mi.material_override = cryst if side == 0 else back; mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; mi.visibility_range_end = 420.0; add_child(mi)
	# the lake fills the deep side
	var V := PackedVector3Array(); var N := PackedVector3Array(); var I := PackedInt32Array()
	for i in cave.size():
		var c: Array = cave[i]; var b: float = c[5]; var wd: float = float(c[6]) + 1.25 + b * 21.0; var h0: float = float(c[6]) + 0.9; var r := Vector3(c[3], 0, c[4]); var o := Vector3(c[0], c[1] - 1.15, c[2])
		for u in [0.16, 1.12]: V.append(o + r * lerpf(h0, wd, u)); N.append(Vector3.UP)
		if i > 0 and b > 0.3: var k := i * 2; I.append_array([k - 2, k - 1, k, k - 1, k + 1, k])
	var A := []; A.resize(Mesh.ARRAY_MAX); A[Mesh.ARRAY_VERTEX] = V; A[Mesh.ARRAY_NORMAL] = N; A[Mesh.ARRAY_INDEX] = I; var pm := ArrayMesh.new(); pm.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, A); pool = ShaderMaterial.new(); pool.shader = load("res://shaders/cave_pool.gdshader"); pool.set_shader_parameter("wave_tex", load("res://assets/tex/water_n.png")); var pi := MeshInstance3D.new(); pi.mesh = pm; pi.material_override = pool; pi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; pi.visibility_range_end = 420.0; add_child(pi)
	for i in [12, 24, 35, 46, 58]: var c: Array = cave[i]; lamp(Vector3(c[0], c[1] + 4.0, c[2]), Color(0.30, 1.0, 0.72), 2.2, 24.0)
	hum = voice("crystal", ctr + Vector3.UP * 4.0, -4.0, 190.0)
	# old lamps on the timber, left burning by somebody
	var wd_: Array = land.info.wood; var lm: Mesh = _mesh("minelamp") if ResourceLoader.exists("res://assets/decor/minelamp.glb") else null
	for i in range(1, wd_.size(), 4):
		var p := Vector3(wd_[i][0], float(wd_[i][1]) + 3.55, wd_[i][2]); src.append([p, Color(1.0, 0.62, 0.26), 0.62, 1]); var gl := glint(p, Color(1.0, 0.60, 0.25, 0.8), 0.55); gl.visibility_range_end = 260.0; flick.append([gl, rng.randf() * 10.0]); lamp(p - Vector3.UP * 0.4, Color(1.0, 0.66, 0.34), 1.3, 9.0)
		if lm: var mi := MeshInstance3D.new(); mi.mesh = lm; mi.position = p - Vector3.UP * 0.2; mi.visibility_range_end = 60.0; mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(mi)
var flick := []; var cmir: ShaderMaterial
## height of the water beside this point of the road
func _level(p: Vector3) -> float:
	var b := 1e9; var y := 0.0
	for c in cave: var d := Vector2(c[0] - p.x, c[2] - p.z).length_squared(); if d < b: b = d; y = float(c[1]) - 1.15
	return y
static func noise_at(p: Vector3) -> float: return 0.5 + 0.5 * sin(p.x * 0.13 + sin(p.z * 0.09) * 1.7 + p.y * 0.21)
func _boards() -> void:
	for b in boards: if is_instance_valid(b): b.queue_free()
	boards.clear(); bgone = -1.0; var s := Vector3(-mdir.z, 0, mdir.x); var wm := StandardMaterial3D.new(); wm.albedo_color = Color(0.25, 0.17, 0.11); wm.roughness = 0.95
	for q in [[0.75, 0.05], [1.55, -0.07], [2.35, 0.04], [3.15, -0.03], [1.9, 0.52], [1.95, -0.50]]:
		var mi := MeshInstance3D.new(); var bx := BoxMesh.new(); bx.size = Vector3(8.6 if absf(q[1]) < 0.3 else 7.2, 0.26, 0.055); mi.mesh = bx; mi.material_override = wm; mi.transform = Transform3D(Basis(s, Vector3.UP, s.cross(Vector3.UP)).rotated(mdir, q[1]), mouth + mdir * (1.6 + 0.06 * boards.size()) + Vector3.UP * float(q[0])); add_child(mi); boards.append(mi)
	var l := Label3D.new(); l.text = "DANGER\nKEEP OUT"; l.font = load("res://assets/fonts/RussoOne-Regular.ttf"); l.font_size = 64; l.pixel_size = 0.006; l.modulate = Color(0.55, 0.06, 0.03); l.outline_size = 0; l.double_sided = true; l.shaded = true; boards[1].add_child(l); l.position = Vector3(0.4, 0.3, 0.05); l.rotation.y = 0.0
func _smash(v: Vehicle) -> void:
	bgone = t; Snd.play("desert/planks.wav", 2.0 if v == _me() else clampf(-2.0 - v.global_position.distance_to(_me().global_position if _me() else v.global_position) * 0.06, -40.0, 0.0)); var vel := v.linear_velocity
	if main and main.get("cam") and v == _me(): main.cam.punch(0.9)
	for b: MeshInstance3D in boards:
		for h in 2:
			var r := RigidBody3D.new(); r.collision_layer = 0; r.collision_mask = 1; r.mass = 6.0; var mi := MeshInstance3D.new(); var bx := BoxMesh.new(); var L: float = (b.mesh as BoxMesh).size.x * 0.5; bx.size = Vector3(L * rng.randf_range(0.7, 1.0), 0.26, 0.055); mi.mesh = bx; mi.material_override = b.material_override; r.add_child(mi); var cs := CollisionShape3D.new(); var sh := BoxShape3D.new(); sh.size = bx.size; cs.shape = sh; r.add_child(cs); add_child(r); r.global_transform = b.global_transform.translated_local(Vector3(L * (h - 0.5), 0, 0)); r.linear_velocity = vel * rng.randf_range(0.5, 1.05) + Vector3(rng.randf_range(-3, 3), rng.randf_range(1, 6), rng.randf_range(-3, 3)); r.angular_velocity = Vector3(rng.randf_range(-9, 9), rng.randf_range(-9, 9), rng.randf_range(-9, 9)); get_tree().create_timer(14.0).timeout.connect(r.queue_free)
		b.queue_free()
	boards.clear()
# ---------------------------------------------------------------- the airstrip
var rl: MultiMeshInstance3D; var rw := PackedVector3Array(); var rk := PackedFloat32Array(); var ron := 0.0; var rsmat: ShaderMaterial
func _strip() -> void:
	rw = _line(land.info.hid.x3b); var P := []
	for i in range(1, rw.size() - 1, 4): var d := (rw[i + 1] - rw[i - 1]).normalized(); var s := Vector3(-d.z, 0, d.x); for sd in [-1.0, 1.0]: P.append(rw[i] + s * 11.6 * sd + Vector3.UP * 0.35)
	for p in P: var g := glint(p, Color(1.0, 0.82, 0.55, 0.0), 0.75); g.visible = false; rlights.append(g)
var rlights := []
# ---------------------------------------------------------------- the steel pillar
var mono: MeshInstance3D; var mm_: ShaderMaterial; var mhum: AudioStreamPlayer3D; var still := 0.0; var moon := 0.0
func _mono() -> void:
	var s: Array = D.site.mono; var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var H := 3.4; var P := []
	for i in 3: var a := TAU * i / 3.0; P.append(Vector3(cos(a), 0, sin(a)) * 0.42)
	for i in 3:
		var a: Vector3 = P[i]; var b: Vector3 = P[(i + 1) % 3]; var n := (b - a).cross(Vector3.UP).normalized(); if n.dot(a + b) < 0.0: n = -n
		for v in [a - Vector3.UP, b - Vector3.UP, b + Vector3.UP * H, a - Vector3.UP, b + Vector3.UP * H, a + Vector3.UP * H]: st.set_normal(n); st.add_vertex(v)
	for v in [P[0], P[1], P[2]]: st.set_normal(Vector3.UP); st.add_vertex(v + Vector3.UP * H)
	mono = MeshInstance3D.new(); mono.mesh = st.commit(); mm_ = ShaderMaterial.new(); mm_.shader = load("res://shaders/mono.gdshader"); mm_.set_shader_parameter("noise_tex", load("res://assets/tex/noise.png")); mm_.set_shader_parameter("alb", land.tex.alb); mono.material_override = mm_; add_child(mono); mono.position = Vector3(s[0], s[1], s[2]); mono.rotation.y = s[3]; mono.visibility_range_end = 700.0
	var c := CollisionShape3D.new(); var cy := CylinderShape3D.new(); cy.radius = 0.36; cy.height = 4.0; c.shape = cy; body.add_child(c); c.position = mono.position + Vector3.UP * 1.6; mhum = voice("hum", mono.position + Vector3.UP * 1.5, 2.0, 120.0)
func _gravity(g: float) -> void: PhysicsServer3D.area_set_param(get_world_3d().space, PhysicsServer3D.AREA_PARAM_GRAVITY, g)
# ---------------------------------------------------------------- the satellite, the mast
var sat := Vector3.ZERO; var sled: MeshInstance3D; var nb := 0.0; var mastp := Vector3.ZERO; var morse: AudioStreamPlayer3D; var mled: Array = []
func _sat() -> void: var s: Array = D.site.sat; sat = Vector3(s[0], s[1] + 2.4, s[2]); sled = glint(sat + Vector3.UP * 1.6, Color(1.0, 0.10, 0.05, 0.0), 0.7)
func _mast() -> void: var s: Array = D.site.mast; mastp = Vector3(s[0], s[1], s[2]); morse = voice("morse", mastp + Vector3.UP * 6.0, -6.0, 150.0); for h in [46.2, 30.0]: mled.append(glint(mastp + Vector3.UP * h, Color(1.0, 0.10, 0.04, 1.0), 1.6))
# ---------------------------------------------------------------- lights over the river
var uf: Node3D; var ug: Array = []; var uhum: AudioStreamPlayer3D; var us := 0; var ut := 0.0; var uv := Vector3.ZERO; var uc := Vector3(2200, 0, 620); var useen := 0.0; var beam: MeshInstance3D
func _ufo() -> void:
	uf = Node3D.new(); add_child(uf); uf.visible = false
	if ResourceLoader.exists("res://assets/decor/ufo.glb"): var mi := MeshInstance3D.new(); mi.mesh = _mesh("ufo"); mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; uf.add_child(mi)
	for i in 9: var a := TAU * i / 9.0; ug.append(glint(Vector3(cos(a) * 7.4, 2.4, sin(a) * 7.4), Color(1.0, 0.55, 0.20, 0.9), 1.3, uf))
	ug.append(glint(Vector3(0, 0.6, 0), Color(0.55, 0.9, 1.0, 1.0), 4.5, uf)); uhum = voice("ufo", Vector3.ZERO, 4.0, 700.0, uf)
func _fly(dt: float, p: Vector3, me: Vehicle) -> void:
	if not night or not free:
		if uf.visible: uf.visible = false; uhum.stop(); us = 0
		return
	ut += dt
	match us:
		0:      # gone: comes back after a while, somewhere over the river
			if ut > 25.0: us = 1; ut = 0.0; uc = Vector3(rng.randf_range(1500, 2900), 0, rng.randf_range(-500, 1500)); uf.visible = true; useen = 0.0; uf.position = Vector3(uc.x, 900.0, uc.z)
		1:
			var a := ut * 0.07; var g := Vector3(uc.x + cos(a) * 240.0, 0, uc.z + sin(a) * 240.0); g.y = maxf(land.height(g.x, g.z), 60.0) + 95.0 + sin(ut * 0.8) * 5.0; uv = uv.lerp((g - uf.position).limit_length(70.0), 1.0 - exp(-dt * 1.6)); uf.position += uv * dt; uf.rotation.y += dt * 0.8; var d := uf.position.distance_to(p); _hear(uhum, p)
			if d < 1100.0 and _seen(uf.position): useen += dt; if useen > 2.2: found("ufo")
			if d < 190.0 or (useen > 2.2 and me.speed > 30.0 and d < 420.0) or ut > 260.0: us = 2; ut = 0.0; Snd.play("desert/ufo_go.wav", clampf(-d * 0.02, -24.0, 0.0)); uhum.stop(); uv = Vector3(rng.randf_range(-1, 1), 1.3, rng.randf_range(-1, 1)).normalized()
		2: uf.position += uv * (40.0 + ut * ut * 2600.0) * dt; uf.rotation.y += dt * 9.0; if ut > 1.6: us = 0; ut = -45.0; uf.visible = false
	for i in 9: ug[i].set_instance_shader_parameter("tint", Color(1.0, 0.55, 0.20, 0.35 + 0.9 * pow(maxf(cos(ut * 4.0 - i * TAU / 9.0), 0.0), 3.0)))
# ---------------------------------------------------------------- two lamps on the old trail
var trail := PackedVector3Array(); var gl := []; var gi := -1.0; var ga := 0.0; var gw := 0.0; var gd := 1.0; var gs := 0.0; var gsee := 0.0; var glast := -1
func _ghost() -> void: trail = _line(land.info.trail); for i in 2: gl.append(glint(Vector3.ZERO, Color(1.0, 0.90, 0.70, 0.0), 1.5)); gl[i].visible = false
func _haunt(dt: float, p: Vector3, me: Vehicle) -> void:
	var bi := -1; var b := 900.0
	if night and free: for i in range(maxi(glast - 40, 0) if glast >= 0 else 0, mini(glast + 40, trail.size()) if glast >= 0 else trail.size()): var q := trail[i].distance_squared_to(p); if q < b: b = q; bi = i
	if bi < 0: glast = -1 if gi < 0.0 else glast; gw = maxf(gw - dt * 0.5, 0.0)
	else:
		if glast >= 0 and bi != glast: gd = 1.0 if bi > glast else -1.0
		glast = bi; var want := clampf(bi - gd * (16.0 if me.speed > 4.0 else 8.0), 2.0, trail.size() - 3.0); if gi < 0.0: gi = want; ga = 0.0
		gi = move_toward(gi, want, dt * (maxf(me.speed, 6.0) / 12.0) * 1.15); ga += dt; gs = gs + dt if me.speed < 2.5 else 0.0; gw = move_toward(gw, 1.0 if ga > 14.0 and gs < 9.0 and absf(gi - bi) > 5.0 else 0.0, dt * 0.45)
	if gi < 0.0: return
	var i := clampi(int(gi), 1, trail.size() - 3); var c := trail[i].lerp(trail[i + 1], gi - i) + Vector3.UP * 0.75; var f := (trail[i + 1] - trail[i]).normalized() * gd; var s := Vector3(-f.z, 0, f.x)
	for k in 2: gl[k].visible = gw > 0.01; gl[k].global_position = c + s * (0.62 if k == 0 else -0.62); gl[k].set_instance_shader_parameter("tint", Color(1.0, 0.90, 0.70, gw * (0.9 + 0.1 * sin(t * 23.0 + k))))
	# noticed: a look over the shoulder is enough, the mirror takes a little longer
	if gw > 0.5 and c.distance_to(p) < 260.0: gsee += dt if _seen(c) else (dt * 0.22 if me.global_basis.z.normalized().dot((c - p).normalized()) > 0.94 else 0.0)
	if gsee > 1.0: found("ghost")
	if gw <= 0.0 and bi < 0: gi = -1.0
# ---------------------------------------------------------------- camp on the beach
var fire: MeshInstance3D; var fl: OmniLight3D; var fsnd: AudioStreamPlayer3D
func _camp() -> void:
	var s: Array = D.site.fire; fire = MeshInstance3D.new(); var q := QuadMesh.new(); q.size = Vector2(1, 1); fire.mesh = q; fire.extra_cull_margin = 3.0; var m := ShaderMaterial.new(); m.shader = load("res://shaders/campfire.gdshader"); m.set_shader_parameter("noise_tex", load("res://assets/tex/noise.png")); fire.material_override = m; add_child(fire); fire.position = Vector3(s[0], s[1] + 0.08, s[2]); fl = lamp(fire.position + Vector3.UP * 0.8, Color(1.0, 0.52, 0.20), 2.0, 11.0); fsnd = voice("fire", fire.position, 0.0, 55.0); glint(fire.position + Vector3.UP * 0.5, Color(1.0, 0.45, 0.14, 0.55), 1.1)
# ---------------------------------------------------------------- far away from the canyon
var sunk := Vector3.ZERO; var sg := []; var ph: AudioStreamPlayer3D; var pht := 0.0; var phn := 0.0
func _lake() -> void:      # two lamps burn under the water of the lake, some nights
	sunk = Vector3(-640, Land.LAKE - 2.6, 40); for k in 2: sg.append(glint(sunk + Vector3(0.66 * (k * 2 - 1), 0, 0), Color(0.75, 1.0, 0.70, 0.0), 2.6))
func _phone() -> void: ph = AudioStreamPlayer3D.new(); ph.stream = Snd.st("desert/ring.wav"); ph.max_distance = 130.0; ph.unit_size = 9.0; ph.bus = "SFX"; add_child(ph)
# ---------------------------------------------------------------- the horn: walls answer, and once somebody else does
var ech := []
func horn(p: Vector3) -> void:
	if ctr != Vector3.ZERO and p.distance_to(ctr) < 120.0: sing = 1.0; return
	if not (w is Canyon): return
	var n := 0; var far := 0.0
	for k in 10:
		var a := TAU * k / 10.0; var d := Vector3(cos(a), 0.0, sin(a)); var s := 50.0
		while s < 1500.0:
			var q := p + d * s; if land.height(q.x, q.z) > p.y + 32.0: break
			s += 18.0
		if s < 1480.0 and s > 110.0: n += 1; far = maxf(far, s); ech.append([t + s * 2.0 / 343.0, "desert/horn_far.wav", -6.0 - s * 0.014, rng.randf_range(0.97, 1.01)])
	ech.sort_custom(func(a, b): return a[0] < b[0]); while ech.size() > 6: ech.pop_back()
	if (n >= 4 and far > 420.0 and p.y < 330.0) if not has("echo") else rng.randf() < 0.15: ech.append([t + 7.5, "desert/horn_reply.wav", -9.0, 1.0, 1])
# ---------------------------------------------------------------- every frame
var _g12 := 0.0
func _process(dt: float) -> void:
	dt = clampf(dt, 0.0, 0.1); t += dt; var me := _me(); if me == null or not w.ready_ok or w.env == null or w.env.cur == "": return
	night = float(SkyEnv.P[w.env.cur].night) > 0.45; free = main != null and main.get("race") and is_instance_valid(main.race) and main.race.cfg.mode == "free"; var p := me.global_position
	for i in range(ech.size() - 1, -1, -1): if t >= float(ech[i][0]): Snd.play(ech[i][1], ech[i][2], ech[i][3]); if ech[i].size() > 4: get_tree().create_timer(3.0).timeout.connect(found.bind("echo"));
	ech = ech.filter(func(e): return t < float(e[0]))
	if w is Canyon: _desert(dt, p, me)
	elif land: _highland(p)
	else: _city(dt, p, me)
func _desert(dt: float, p: Vector3, me: Vehicle) -> void:
	# mine
	if bgone < 0.0:
		var R: Array = main.race.racers if main and main.get("race") and is_instance_valid(main.race) and main.race.racers.size() else [me]
		for v in R: if is_instance_valid(v): var q: Vector3 = v.global_position - mouth; if absf(q.dot(mdir) - 1.6) < 2.6 and q.length() < 9.0 and v.speed > 1.5: _smash(v); break
	elif t - bgone > 90.0 and p.distance_to(mouth) > 400.0: _boards()
	var dc := p.distance_to(ctr); if dc < 62.0: found("hall")
	if dc < 1000.0:
		sing = maxf(sing - dt * 0.35, 0.0); var rev: float = clampf(float(me.get("rpm")) / 8000.0, 0.0, 1.0) if me.get("rpm") != null else 0.0; puls = lerpf(puls, 0.62 + rev * 0.55 * smoothstep(110.0, 40.0, dc) + sing * 1.5, 1.0 - exp(-dt * 7.0)); cryst.set_shader_parameter("pulse", puls); cmir.set_shader_parameter("pulse", puls); pool.set_shader_parameter("pulse", puls); land.rock.set_shader_parameter("pulse", 1.0); land.timber.set_shader_parameter("pulse", 1.0)
		_g12 -= dt
		if _g12 <= 0.0:
			_g12 = 0.12; var c := get_viewport().get_camera_3d(); var o := c.global_position - c.global_basis.z * 6.0 if c else p; src.sort_custom(func(a, b): return o.distance_squared_to(a[0]) < o.distance_squared_to(b[0])); var G := []; var H := []
			for i in mini(12, src.size()): var s: Array = src[i]; var fk := 1.0 if s.size() < 4 else 0.82 + 0.18 * sin(t * 11.0 + s[0].x); var edge := smoothstep(0.0, 9.0, o.distance_to(src[mini(12, src.size() - 1)][0]) - o.distance_to(s[0])); G.append(Vector4(s[0].x, s[0].y, s[0].z, float(s[2]) * fk * edge * (puls if s.size() < 4 else 1.0))); H.append(Vector3(s[1].r, s[1].g, s[1].b))
			for m in [land.rock, land.timber, land.rmat, pool]: m.set_shader_parameter("glow", G); m.set_shader_parameter("glow_c", H); m.set_shader_parameter("glows", G.size())
		for f in flick: f[0].set_instance_shader_parameter("tint", Color(1.0, 0.60, 0.25, 0.55 + 0.25 * sin(t * 9.0 + f[1]) * sin(t * 3.7 + f[1] * 2.0)))
	_hear(hum, p)
	# airstrip
	var bi := -1; var b := 1e9; for i in rw.size(): var q := rw[i].distance_squared_to(p); if q < b: b = q; bi = i
	var on := b < 400.0; if on: found("strip")
	ron = move_toward(ron, 1.0 if on and night and me.speed > 12.0 else 0.0, dt * (0.9 if on else 0.12))
	for i in rlights.size(): var g: MeshInstance3D = rlights[i]; var k := clampf(ron * 30.0 - absf(float(i / 2) * 4.0 - bi) * 0.28, 0.0, 1.0) if ron > 0.0 else 0.0; g.visible = k > 0.01; if g.visible: g.set_instance_shader_parameter("tint", Color(1.0, 0.82, 0.55, k) if i > 3 and i < rlights.size() - 4 else Color(1.0, 0.15, 0.08, k))
	var L: Array = D.prop.filter(func(z): return z.id == "airliner"); if L.size() and Vector2(L[0].x - p.x, L[0].z - p.z).length() < 46.0: found("liner")
	# pillar
	var dm := p.distance_to(mono.position); _hear(mhum, p); still = still + dt if dm < 13.0 and me.speed < 1.0 else 0.0; mm_.set_shader_parameter("awake", clampf(still / 5.0, 0.0, 1.0) + clampf(moon, 0.0, 1.0)); if dm < 16.0: found("mono")
	if still > 5.0 and moon <= 0.0 and free: moon = 50.0; still = 0.0; _gravity(3.1); Snd.play("desert/ufo_go.wav", -8.0, 0.45)
	if moon > 0.0: moon -= dt; if moon <= 0.0 or not free: moon = 0.0; _gravity(9.81)
	# satellite: the closer, the faster
	var ds := p.distance_to(sat); if ds < 620.0 and free: nb -= dt; if nb <= 0.0: nb = clampf(ds * 0.0032, 0.14, 2.0); Snd.play("desert/beep.wav", clampf(-4.0 - ds * 0.03, -24.0, -6.0), 1.0 + clampf(1.0 - ds / 620.0, 0.0, 1.0) * 0.25); sled.set_instance_shader_parameter("tint", Color(1.0, 0.10, 0.05, 1.3)); get_tree().create_timer(0.07).timeout.connect(func(): sled.set_instance_shader_parameter("tint", Color(1.0, 0.10, 0.05, 0.0)))
	if ds < 15.0: found("sat")
	_hear(morse, p); if p.distance_to(mastp) < 32.0: found("mast")
	var bl := 1.0 if fmod(t, 2.2) < 1.0 else 0.0; for g in mled: g.set_instance_shader_parameter("tint", Color(1.0, 0.10, 0.04, bl * (1.0 if night else 0.25)))
	if p.distance_to(fire.position) < 26.0: found("camp")
	_hear(fsnd, p); fl.light_energy = 1.7 + 0.5 * sin(t * 13.0) * sin(t * 7.3); fl.visible = night
	for q in neon: var k: float = (1.0 if night else 0.55) * (0.15 if q[0].text == "MESA" and fmod(t * 0.37, 1.0) < 0.05 + 0.03 * sin(t * 31.0) else 1.0); q[0].modulate = Color(q[1].r, q[1].g, q[1].b) * (k * (3.0 if night else 1.0)); q[0].modulate.a = 1.0
	_fly(dt, p, me); _haunt(dt, p, me)
func _highland(p: Vector3) -> void:
	var k := clampf(sin(t * 0.13) * 2.0 + 0.6, 0.0, 1.0) if night else 0.0; for g in sg: g.set_instance_shader_parameter("tint", Color(0.75, 1.0, 0.70, 0.55 * k))
	if k > 0.4 and p.distance_to(sunk) < 420.0 and _seen(sunk): found("lake")
func _city(dt: float, p: Vector3, me: Vehicle) -> void:
	if not night or not free: return
	phn -= dt
	if phn <= 0.0 and not ph.playing:
		phn = 5.4; var b := 1e9; var at := Vector3.ZERO; for q in w.props.data.inst.get("phone", []): var c := Vector3(q[0], float(q[1]) + 1.5, q[2]); var d := c.distance_squared_to(p); if d < b: b = d; at = c
		if b < 90.0 * 90.0 and (b < 400.0 or rng.randf() < 0.5): ph.global_position = at; ph.play()
	pht = pht + dt if ph.playing and ph.global_position.distance_to(p) < 9.0 and me.speed < 1.0 else maxf(pht - dt * 0.2, 0.0)
	if pht > 4.0: pht = 0.0; ph.stop(); phn = 200.0; found("phone"); Snd.play("desert/morse.wav", -14.0)
func _exit_tree() -> void: if moon > 0.0: _gravity(9.81)
