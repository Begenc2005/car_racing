class_name CarVisual
extends Node3D
## Builds a detailed hero car from its processed model and drives wheels, lamps, steering wheel and paint.

const DIR := "res://assets/cars/hero/"
static var _shared := {}
## every car part uses the city's baked light: turn an engine material into our lit car shader
static func lit(m: BaseMaterial3D) -> ShaderMaterial:
	var s := ShaderMaterial.new(); var tr := m.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED; var ds := m.cull_mode == BaseMaterial3D.CULL_DISABLED
	s.shader = load("res://shaders/car_part%s.gdshader" % ("_tds" if tr and ds else ("_t" if tr else ("_ds" if ds else ""))))
	s.set_shader_parameter("col", m.albedo_color); s.set_shader_parameter("metal", m.metallic); s.set_shader_parameter("rough", m.roughness); s.set_shader_parameter("spec", m.metallic_specular); s.set_shader_parameter("vao", 1.0); s.set_shader_parameter("uvs", m.uv1_scale)
	if m.albedo_texture: s.set_shader_parameter("alb", m.albedo_texture)
	if m.roughness_texture: s.set_shader_parameter("orm", m.roughness_texture); s.set_shader_parameter("use_orm", 1.0)
	if m.normal_enabled and m.normal_texture: s.set_shader_parameter("nrm", m.normal_texture); s.set_shader_parameter("nscale", m.normal_scale)
	if m.emission_enabled:
		s.set_shader_parameter("em_col", m.emission if m.emission != Color.BLACK else Color.WHITE); s.set_shader_parameter("em_e", m.emission_energy_multiplier)
		if m.emission_texture: s.set_shader_parameter("em_tex", m.emission_texture)
	return s

var id := ""
var meta := {}
var body: Node3D
var pivots: Array[Node3D] = []      # FL FR RL RR
var spinners: Array[Node3D] = []
var blur_mats: Array[ShaderMaterial] = []
var steer_node: Node3D
var steer_basis := Basis()
var steer_axis := Vector3.UP
var paint_mat: ShaderMaterial
var paint2_mat: ShaderMaterial
var rim_mats: Array[ShaderMaterial] = []
var lamp := {}                      # head/tail/signal/reverse -> Array[Material]
var glass_mats: Array = []
var radii := [0.34, 0.34, 0.34, 0.34]
var wheel_pos: Array[Vector3] = []
var spin := [0.0, 0.0, 0.0, 0.0]
var has_interior := false
var shadow_blob: MeshInstance3D

static func load_meta(cid: String) -> Dictionary:
	var f := FileAccess.open("res://data/hero/%s.json" % cid, FileAccess.READ)
	return JSON.parse_string(f.get_as_text())

static func _std(nm: String, col: Color, metal: float, rough: float, extra := {}) -> ShaderMaterial:
	if _shared.has(nm): return _shared[nm]
	var m := StandardMaterial3D.new()
	m.albedo_color = col; m.metallic = metal; m.roughness = rough
	m.vertex_color_use_as_albedo = false
	for k in extra: m.set(k, extra[k])
	_shared[nm] = lit(m)
	return _shared[nm]

func setup(cid: String, opts := {}) -> CarVisual:
	id = cid
	meta = load_meta(cid)
	var ps: PackedScene = load(DIR + cid + ".glb")
	var src := ps.instantiate()
	var parts := {}
	for c in _all(src):
		if c is MeshInstance3D: parts[String(c.name).split("_0")[0].split(".")[0]] = c
	body = Node3D.new(); body.name = "Body"; add_child(body)
	for nm in ["body", "bodyglass"]:
		if parts.has(nm):
			var mi := MeshInstance3D.new(); mi.mesh = parts[nm].mesh; mi.name = nm; body.add_child(mi)
			_apply_materials(mi)
			if nm == "bodyglass": mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if parts.has("steer"):
		steer_node = Node3D.new(); body.add_child(steer_node)
		var p: Array = meta.steer.pos; steer_node.position = Vector3(p[0], p[2], -p[1])
		var a: Array = meta.steer.axis; steer_axis = Vector3(a[0], a[2], -a[1]).normalized()
		var mi := MeshInstance3D.new(); mi.mesh = parts["steer"].mesh; steer_node.add_child(mi); _apply_materials(mi)
		has_interior = true
	var rim_tex: Texture2D = load("res://assets/cars/rims/%s_rim.png" % cid)
	var i := 0
	for k in ["FL", "FR", "RL", "RR"]:
		var w: Array = meta.wheels[k]
		var front: bool = k[0] == "F"
		var r: float = meta.rf if front else meta.rr
		var pos := Vector3(w[0], w[2], -w[1])
		wheel_pos.append(pos); radii[i] = r
		var piv := Node3D.new(); piv.name = "Wheel" + k; piv.position = pos; add_child(piv); pivots.append(piv)
		var sp := Node3D.new(); piv.add_child(sp); spinners.append(sp)
		var mm: MeshInstance3D = parts.get("wheel_f") if front and parts.has("wheel_f") else parts.get("wheel_r")
		var side := Node3D.new(); sp.add_child(side)
		if k[1] == "R": side.rotation.y = PI
		var mi := MeshInstance3D.new(); mi.mesh = mm.mesh; side.add_child(mi); _apply_materials(mi)
		var cm = parts.get("cal_f") if front and parts.has("cal_f") else parts.get("cal_r")
		if cm:
			var ci := MeshInstance3D.new(); ci.mesh = cm.mesh; piv.add_child(ci); _apply_materials(ci)
			if k[1] == "R": ci.scale.x = -1.0
		# blurred rim disc
		var ww: float = meta.wf if front else meta.wr
		var q := QuadMesh.new(); q.size = Vector2(r * 2.0, r * 2.0)
		var bm := ShaderMaterial.new(); bm.shader = load("res://shaders/rim_blur.gdshader"); bm.set_shader_parameter("tex", rim_tex)
		var bi := MeshInstance3D.new(); bi.mesh = q; bi.material_override = bm; bi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		piv.add_child(bi); bi.visible = false
		var sgn := -1.0 if k[1] == "L" else 1.0
		bi.position.x = sgn * (ww * 0.5 + 0.004); bi.rotation.y = sgn * PI * 0.5
		blur_mats.append(bm); bm.set_meta("node", bi)
		i += 1
	src.free(); _kit()
	set_paint(opts.get("paint", Color(0.55, 0.02, 0.02)), opts.get("finish", 0))
	set_rims(opts.get("rims", Color(0.62, 0.63, 0.65)))
	set_lights(false, 0.0, false, 0)
	_make_shadow()
	for n in find_children("*", "VisualInstance3D", true, false): n.layers = 2
	return self

func _all(n: Node) -> Array:
	var r := [n]
	for c in n.get_children(): r.append_array(_all(c))
	return r

func _apply_materials(mi: MeshInstance3D) -> void:
	var rx := RegEx.create_from_string("\\.\\d+$")
	for s in mi.mesh.get_surface_count():
		var im: Material = mi.mesh.surface_get_material(s)
		var nm: String = rx.sub(im.resource_name if im else "", "")
		var m: Material = _canon(nm, im)
		if m: mi.set_surface_override_material(s, m)
		if nm == "plate" and mi.get_parent() == body: _plates(mi.mesh.surface_get_arrays(s))
static var _pmat: ShaderMaterial; static var _pn := 0
## lettering on the number plates: one quad laid over each blank plate of the model
func _plates(a: Array) -> void:
	if _pmat == null: var sm := StandardMaterial3D.new(); sm.albedo_texture = load("res://assets/tex/plates.png"); sm.roughness = 0.4; sm.metallic_specular = 0.5; _pmat = lit(sm)
	var P: PackedVector3Array = a[Mesh.ARRAY_VERTEX]; var N: PackedVector3Array = a[Mesh.ARRAY_NORMAL]; var ci := CarLibrary.ORDER.find(id); _pn += 1; var k := ci if _pn < 3 else 8 + (_pn % 8)
	for sg in [-1.0, 1.0]:
		var lo := Vector3(1e9, 1e9, 1e9); var hi := -lo; var nn := Vector3.ZERO; var n := 0
		for i in P.size(): if P[i].z * sg > 0.0: lo = lo.min(P[i]); hi = hi.max(P[i]); n += 1; if N[i].z * sg > 0.55: nn += N[i]
		if n < 3 or nn.length() < 0.5: continue
		nn = nn.normalized(); var w := hi.x - lo.x; var h := (hi.y - lo.y) / maxf(absf(nn.z), 0.5); if w < 0.15 or w > 0.9: continue
		h = minf(h, w * 0.42); var c := (lo + hi) * 0.5; c.z = hi.z if sg > 0.0 else lo.z; c -= Vector3(0, 0, 1) * sg * absf(nn.y / maxf(absf(nn.z), 0.3)) * (hi.y - lo.y) * 0.5; var rt := Vector3.UP.cross(nn).normalized(); var up := nn.cross(rt); var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var u0 := (k % 2) * 0.5; var v0 := (k / 2) * 0.125; var ah := minf(h, w * 0.25) if h < w * 0.32 else h
		for q in [[-1, -1], [-1, 1], [1, 1], [-1, -1], [1, 1], [1, -1]]: st.set_normal(nn); st.set_tangent(Plane(rt, 1.0)); st.set_uv(Vector2(u0 + 0.25 + 0.248 * q[0], v0 + 0.0625 - 0.0615 * q[1])); st.add_vertex(c + nn * 0.004 + rt * w * 0.485 * q[0] + up * ah * 0.485 * q[1])
		var pm := MeshInstance3D.new(); pm.mesh = st.commit(); pm.material_override = _pmat; pm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; pm.visibility_range_end = 60.0; body.add_child(pm)

func _lampmat(kind: String, im: Material, col: Color) -> Material:
	var m: StandardMaterial3D
	if im is StandardMaterial3D and im.albedo_texture:
		m = im.duplicate(); m.emission_texture = im.albedo_texture; m.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; m.albedo_color.a = 0.9; m.metallic_specular = 0.6
	else:
		m = StandardMaterial3D.new(); m.albedo_color = col * 0.5
	m.roughness = 0.12; m.emission_enabled = true; m.emission = col; m.emission_energy_multiplier = 0.0
	if not lamp.has(kind): lamp[kind] = []
	var lm := lit(m); lamp[kind].append(lm)
	return lm

func _canon(nm: String, im: Material) -> Material:
	match nm:
		"paint":
			if not paint_mat: paint_mat = _paintmat()
			return paint_mat
		"paint2":
			if not paint2_mat:
				paint2_mat = _paintmat(); paint2_mat.set_shader_parameter("base_color", Color(0.018, 0.019, 0.021)); paint2_mat.set_shader_parameter("edge_color", Color(0.01, 0.01, 0.011)); paint2_mat.set_shader_parameter("metallic", 0.6); paint2_mat.set_shader_parameter("flakes", 0.9)
			return paint2_mat
		"rim":
			var m := StandardMaterial3D.new(); m.metallic = 1.0; m.roughness = 0.24; m.albedo_color = Color(0.6, 0.6, 0.62); var rm := lit(m); rim_mats.append(rm); return rm
		"rim_dark": return _std("rim_dark", Color(0.035, 0.035, 0.038), 0.85, 0.32)
		"chrome" when id == "kestrel": return _std("chrome_dark", Color(0.16, 0.165, 0.175), 1.0, 0.2)
		"chrome": return _std("chrome", Color(0.82, 0.83, 0.85), 1.0, 0.07)
		"chrome_dark": return _std("chrome_dark", Color(0.16, 0.165, 0.175), 1.0, 0.2)
		"mirror": return _std("mirror", Color(0.9, 0.9, 0.9), 1.0, 0.02)
		"gloss_black": return _std("gloss_black", Color(0.008, 0.008, 0.009), 0.0, 0.08)
		"matte_black": return _std("matte_black", Color(0.02, 0.02, 0.021), 0.0, 0.62)
		"void": return _std("void", Color(0.004, 0.004, 0.004), 0.0, 0.95)
		"caliper": return _std("caliper", Color(0.55, 0.015, 0.01), 0.1, 0.25)
		"disc": return _std("disc", Color(0.42, 0.42, 0.43), 1.0, 0.38)
		"tyre": return _std("tyre", Color(0.016, 0.016, 0.017), 0.0, 0.82)
		"plate": return _std("plate", Color(0.75, 0.76, 0.78), 0.0, 0.35)
		"interior": return _std("interior", Color(0.018, 0.018, 0.02), 0.0, 0.7)
		"interior_accent": return _std("interior_accent", Color(0.23, 0.02, 0.015), 0.0, 0.55)
		"glass":
			return _std("glass", Color(0.02, 0.028, 0.03, 0.42), 0.0, 0.02, {"transparency": BaseMaterial3D.TRANSPARENCY_ALPHA, "metallic_specular": 0.9})
		"glass_clear":
			return _std("glass_clear", Color(0.06, 0.065, 0.07, 0.22), 0.0, 0.02, {"transparency": BaseMaterial3D.TRANSPARENCY_ALPHA, "metallic_specular": 0.9})
		"glass_dark": return _std("glass_dark", Color(0.006, 0.007, 0.008), 0.0, 0.03, {"metallic_specular": 0.8})
		"lamp_head": return _lampmat("head", im, Color(0.85, 0.93, 1.0))
		"lamp_tail": return _lampmat("tail", im, Color(1.0, 0.02, 0.01))
		"lamp_signal": return _lampmat("signal", im, Color(1.0, 0.38, 0.02))
		"lamp_reverse": return _lampmat("reverse", im, Color(1.0, 1.0, 1.0))
		"tyretread", "tyreside", "tyre_t":
			if im is StandardMaterial3D:
				if not _shared.has(id + nm):
					var m: StandardMaterial3D = im.duplicate(); m.albedo_color = Color(0.022, 0.022, 0.023) if not m.albedo_texture else Color(1, 1, 1); m.roughness = 0.8; m.metallic = 0.0; m.emission_enabled = false; _shared[id + nm] = lit(m)
				return _shared[id + nm]
		"dash":
			if im is StandardMaterial3D:
				var m: StandardMaterial3D = im.duplicate(); m.emission_energy_multiplier = 0.8; return lit(m)
	if im is StandardMaterial3D:
		var key := id + nm
		if not _shared.has(key):
			var m: StandardMaterial3D = im.duplicate(); m.emission_enabled = false; _shared[key] = lit(m)
		return _shared[key]
	return null

func _paintmat() -> ShaderMaterial:
	var m := ShaderMaterial.new(); m.shader = load("res://shaders/car_paint.gdshader")
	m.set_shader_parameter("flake_tex", load("res://assets/tex/flakes.png")); m.set_shader_parameter("noise_tex", load("res://assets/tex/noise.png"))
	var tp := "res://assets/cars/trim/%s.png" % id
	if ResourceLoader.exists(tp): m.set_shader_parameter("trim", load(tp)); m.set_shader_parameter("trim_on", 1.0)
	if ROOF.has(id): m.set_shader_parameter("roof_y", ROOF[id])
	return m
const ROOF := {"kestrel": 1.262}   # everything above this height on the roof is gloss black
## bolt-on parts: roof wing, diffuser fins, side blades, splitter
func _kit() -> void:
	if id != "kestrel": return
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); const CX := 0.019; const HW := 0.512
	# roof wing: a cambered section swept across the car, drooping slightly at the ends
	var sec := [Vector2(1.66, 1.316), Vector2(1.80, 1.330), Vector2(1.95, 1.336), Vector2(2.045, 1.346), Vector2(2.06, 1.340), Vector2(2.05, 1.324), Vector2(1.95, 1.302), Vector2(1.80, 1.292), Vector2(1.66, 1.296)]; var xs := [-1.0, -0.9, -0.72, -0.4, 0.0, 0.4, 0.72, 0.9, 1.0]
	for i in xs.size() - 1:
		for k in sec.size():
			var a: Vector2 = sec[k]; var b: Vector2 = sec[(k + 1) % sec.size()]; var q := []
			for p in [[xs[i], a], [xs[i + 1], a], [xs[i + 1], b], [xs[i], b]]: var u: float = absf(p[0]); q.append(Vector3(CX + p[0] * HW, p[1].y - 0.034 * u * u * u, p[1].x - 0.09 * u * u))
			_quad(st, q[3], q[2], q[1], q[0])
	for sx in [-1.0, 1.0]: _prism(st, [Vector2(1.70, 1.265), Vector2(1.95, 1.296), Vector2(1.965, 1.25), Vector2(1.955, 1.12), Vector2(1.93, 1.09), Vector2(1.84, 1.18)], CX + sx * (HW - 0.012), CX + sx * (HW + 0.004))
	st.generate_normals(); var mi := MeshInstance3D.new(); mi.name = "kit"; mi.mesh = st.commit(); mi.material_override = _std("gloss_black", Color(0.008, 0.008, 0.009), 0.0, 0.08); body.add_child(mi)
	st = SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for x in [-0.30, -0.15, 0.0, 0.15, 0.30]: _prism(st, [Vector2(1.78, 0.205), Vector2(2.115, 0.31), Vector2(2.135, 0.300), Vector2(2.115, 0.185), Vector2(1.78, 0.140)], CX + x - 0.007, CX + x + 0.007)
	for sx in [-1.0, 1.0]: _prism(st, [Vector2(-0.92, 0.135), Vector2(0.88, 0.135), Vector2(0.94, 0.118), Vector2(-0.94, 0.112)], CX + sx * 0.80, CX + sx * 0.885); _prism(st, [Vector2(0.76, 0.13), Vector2(0.94, 0.205), Vector2(0.952, 0.195), Vector2(0.94, 0.118)], CX + sx * 0.873, CX + sx * 0.885)
	# splitter follows the round nose
	for i in 12:
		var q := []
		for e in [0, 1]: var u: float = (i + e) / 6.0 - 1.0; var x: float = CX + u * 0.76; var zf := -2.185 + 0.40 * pow(absf(u), 2.6); q.append([Vector3(x, 0.133, zf), Vector3(x, 0.140, -1.72), Vector3(x, 0.117, zf), Vector3(x, 0.120, -1.72)])
		_quad(st, q[0][0], q[1][0], q[1][1], q[0][1]); _quad(st, q[0][3], q[1][3], q[1][2], q[0][2]); _quad(st, q[0][2], q[1][2], q[1][0], q[0][0])
	st.generate_normals(); var m2 := MeshInstance3D.new(); m2.name = "kit2"; m2.mesh = st.commit(); m2.material_override = _std("matte_black", Color(0.02, 0.02, 0.021), 0.0, 0.62); body.add_child(m2)
static func _quad(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3) -> void:
	for p in [a, b, c, a, c, d]: st.set_color(Color(0.85, 0.85, 0.85)); st.set_uv(Vector2.ZERO); st.set_smooth_group(-1); st.add_vertex(p)
## polygon in the car's length / height plane, extruded from x0 to x1
static func _prism(st: SurfaceTool, P: Array, x0: float, x1: float) -> void:
	if x0 > x1: var t := x0; x0 = x1; x1 = t
	var n := P.size(); var ar := 0.0
	for i in n: var a: Vector2 = P[i]; var b: Vector2 = P[(i + 1) % n]; ar += a.x * b.y - b.x * a.y
	if ar < 0.0: P = P.duplicate(); P.reverse()
	for i in n: var a: Vector2 = P[i]; var b: Vector2 = P[(i + 1) % n]; _quad(st, Vector3(x0, a.y, a.x), Vector3(x0, b.y, b.x), Vector3(x1, b.y, b.x), Vector3(x1, a.y, a.x))
	for i in range(1, n - 1):
		var a: Vector2 = P[0]; var b: Vector2 = P[i]; var c: Vector2 = P[i + 1]
		for q in [[x0, a], [x0, c], [x0, b], [x1, a], [x1, b], [x1, c]]: st.set_color(Color(0.85, 0.85, 0.85)); st.set_uv(Vector2.ZERO); st.set_smooth_group(-1); st.add_vertex(Vector3(q[0], q[1].y, q[1].x))

## the garage has its own light rig, the road uses the baked city light
func set_studio(on: bool) -> void:
	for m in [paint_mat, paint2_mat]: if m: m.shader = load("res://shaders/car_paint_studio.gdshader" if on else "res://shaders/car_paint.gdshader")
## finish: 0 metallic, 1 gloss, 2 matte, 3 pearl/chameleon, 4 satin chrome
func set_paint(c: Color, finish := 0) -> void:
	if not paint_mat: return
	var e := c.darkened(0.55); var me := 0.55; var ro := 0.36; var co := 1.0; var fl := 0.7
	match finish:
		1: me = 0.0; ro = 0.42; fl = 0.0; e = c.darkened(0.25)
		2: me = 0.25; ro = 0.62; co = 0.0; fl = 0.0; e = c.lightened(0.05)
		3: me = 0.75; ro = 0.28; fl = 1.0; e = Color.from_hsv(fmod(c.h + 0.16, 1.0), min(c.s * 1.1, 1.0), c.v * 0.7)
		4: me = 1.0; ro = 0.18; co = 0.4; fl = 0.0; e = c.lightened(0.2)
	paint_mat.set_shader_parameter("base_color", c); paint_mat.set_shader_parameter("edge_color", e)
	paint_mat.set_shader_parameter("metallic", me); paint_mat.set_shader_parameter("roughness", ro)
	paint_mat.set_shader_parameter("coat", co); paint_mat.set_shader_parameter("flakes", fl)

func set_rims(c: Color) -> void:
	for m in rim_mats: m.set_shader_parameter("col", c)

func set_lights(head: bool, brake: float, reverse: bool, signal_dir: int, running := true) -> void:
	for m in lamp.get("head", []): m.set_shader_parameter("em_e", 5.0 if head else (1.6 if running else 0.0))
	for m in lamp.get("tail", []): m.set_shader_parameter("em_e", lerpf(1.3 if (head or running) else 0.0, 7.5, brake))
	for m in lamp.get("reverse", []): m.set_shader_parameter("em_e", 4.0 if reverse else 0.0)
	for m in lamp.get("signal", []): m.set_shader_parameter("em_e", 5.0 if signal_dir != 0 else 0.0)

## coarser automatic detail for cars that are not the hero of the picture
func set_lod(b: float) -> void: for m in find_children("*", "MeshInstance3D", true, false): m.lod_bias = b
## crash damage: the paint shell keeps up to six dents, new ones deepen or replace old ones
var _dent := PackedVector4Array(); var _dn := 0
func dent(p: Vector3, depth: float) -> void:
	if paint_mat == null: return
	if _dent.is_empty(): _dent.resize(6)
	var k := -1
	for i in 6: if _dent[i].w > 0.0 and Vector3(_dent[i].x, _dent[i].y, _dent[i].z).distance_to(p) < 0.45: k = i
	if k < 0: k = _dn % 6; _dn += 1; _dent[k] = Vector4(p.x, p.y, p.z, depth)
	else: _dent[k].w = minf(_dent[k].w + depth * 0.4, 0.11)
	for m in [paint_mat, paint2_mat]: if m: m.set_shader_parameter("dents", _dent)
func repair() -> void:
	if _dn == 0: return
	_dn = 0; _dent.fill(Vector4.ZERO)
	for m in [paint_mat, paint2_mat]: if m: m.set_shader_parameter("dents", _dent)
## weight transfer you can see: the body rolls, dives and squats on its springs
var _ln := Vector2.ZERO; var _lv := Vector2.ZERO
func lean(dt: float, lat: float, lon: float) -> void:
	var tg := Vector2(clampf(lon, -1.6, 1.4) * 0.024, clampf(lat, -2.2, 2.2) * 0.026); var h := minf(dt, 0.033)
	_lv += ((tg - _ln) * 150.0 - _lv * 15.0) * h; _ln += _lv * h; body.rotation.x = _ln.x; body.rotation.z = _ln.y
## Per frame visual update. omega in rad/s, comp = suspension offset in metres (up positive)
func animate(dt: float, steer: float, omega: Array, comp: Array, camber := 0.0) -> void:
	for i in 4:
		var p := pivots[i]
		p.position.y = wheel_pos[i].y + comp[i]
		p.rotation = Vector3(0.0, steer if i < 2 else 0.0, (camber if i % 2 == 0 else -camber))
		spin[i] = fposmod(spin[i] - omega[i] * dt, TAU)
		spinners[i].rotation.x = spin[i]
		var b: float = smoothstep(22.0, 60.0, absf(omega[i]))
		var bi: MeshInstance3D = blur_mats[i].get_meta("node")
		bi.visible = b > 0.02
		if bi.visible: blur_mats[i].set_shader_parameter("amount", b)
	if steer_node: steer_node.basis = Basis(steer_axis, -steer * 6.0 * signf(steer_axis.z if absf(steer_axis.z) > 0.1 else 1.0))

func _make_shadow() -> void:
	var tex_path := "res://assets/cars/shadow/%s.png" % id
	if not ResourceLoader.exists(tex_path): return
	shadow_blob = MeshInstance3D.new()
	var pm := PlaneMesh.new(); pm.size = Vector2(3.6, 6.8); shadow_blob.mesh = pm
	var m := StandardMaterial3D.new(); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_texture = load(tex_path); m.albedo_color = Color(0, 0, 0, 0.92); m.disable_receive_shadows = true; m.disable_fog = true; m.render_priority = -1
	shadow_blob.material_override = m; shadow_blob.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; shadow_blob.position.y = 0.02
	add_child(shadow_blob)
