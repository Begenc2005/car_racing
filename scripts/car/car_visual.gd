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
var blur_mat: ShaderMaterial; var spokes: Array[MeshInstance3D] = []; var blurs: Array[MeshInstance3D] = []; var barrels: Array[MeshInstance3D] = []; var rim_ring := false; var _hot := [false, false, false, false]
var wheel_mi: Array[MeshInstance3D] = []; var heat := []; var _bl := [0.0, 0.0, 0.0, 0.0]; var _brk := [Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO]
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
var shadow_blob: MeshInstance3D; var _sf := 1.0; var air := -1.0; var air_n := Vector3.UP

## the public source tree leaves out three bodies whose licence does not allow loose model files: borrow another one
static var far_d := 45.0
static func body_of(cid: String) -> String: return cid if ResourceLoader.exists(DIR + cid + ".glb") else "nocturne"
static func load_meta(cid: String) -> Dictionary:
	var f := FileAccess.open("res://data/hero/%s.json" % body_of(cid), FileAccess.READ)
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
	cid = body_of(cid)
	rim_ring = cid == "gaplan"     # its own rim ends short of the tyre, so the ring stays in sight at every speed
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
	# dark inner volume: nobody looks through an air intake at the road behind the car, and the car has an underside
	if ResourceLoader.exists("res://assets/cars/plug/%s.obj" % cid): var pg := MeshInstance3D.new(); pg.mesh = load("res://assets/cars/plug/%s.obj" % cid); pg.material_override = _std("plug", Color(0.010, 0.010, 0.011), 0.0, 0.92); pg.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; body.add_child(pg)
	# from a few car lengths on a light body takes over
	if ResourceLoader.exists(DIR + cid + "_far.glb"):
		var mats := {}; var rx := RegEx.create_from_string("\\.\\d+$")
		for nm in ["body", "bodyglass"]:
			if body.has_node(nm):
				var bmi: MeshInstance3D = body.get_node(nm)
				for k in bmi.mesh.get_surface_count(): var bm0 := bmi.mesh.surface_get_material(k); mats[rx.sub(bm0.resource_name if bm0 else "", "")] = bmi.get_active_material(k)
		var fs: Node = (load(DIR + cid + "_far.glb") as PackedScene).instantiate()
		for c in _all(fs):
			if c is MeshInstance3D:
				var mi := MeshInstance3D.new(); mi.mesh = c.mesh; mi.name = String(c.name).get_slice(".", 0); body.add_child(mi); mi.set_meta("far", true)
				for k in mi.mesh.get_surface_count(): var fm0 := mi.mesh.surface_get_material(k); mi.set_surface_override_material(k, mats.get(rx.sub(fm0.resource_name if fm0 else "", "")))
				mi.visibility_range_begin = far_d
				if String(c.name).begins_with("farglass"): mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		for nm in ["body", "bodyglass"]: if body.has_node(nm): (body.get_node(nm) as MeshInstance3D).visibility_range_end = far_d
		fs.free()
	if parts.has("steer"):
		steer_node = Node3D.new(); body.add_child(steer_node)
		var p: Array = meta.steer.pos; steer_node.position = Vector3(p[0], p[2], -p[1])
		var a: Array = meta.steer.axis; steer_axis = Vector3(a[0], a[2], -a[1]).normalized()
		var mi := MeshInstance3D.new(); mi.mesh = parts["steer"].mesh; steer_node.add_child(mi); _apply_materials(mi)
		has_interior = true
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
		var mi := MeshInstance3D.new(); mi.mesh = mm.mesh; side.add_child(mi); _apply_materials(mi); wheel_mi.append(mi)
		var cm = parts.get("cal_f") if front and parts.has("cal_f") else parts.get("cal_r")
		if cm:
			var ci := MeshInstance3D.new(); ci.mesh = cm.mesh; piv.add_child(ci); _apply_materials(ci)
			if k[1] == "R": ci.scale.x = -1.0
			# lettering must stay readable on both sides: it is turned, not mirrored
			var tm0 = parts.get("ctx_f" if front else "ctx_r")
			if tm0: var ti := MeshInstance3D.new(); ti.mesh = tm0.mesh; piv.add_child(ti); _apply_materials(ti); ti.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; var ct: float = meta.cth[0 if front else 1]; if k[1] == "R": ti.basis = Basis(Vector3(0, cos(ct), sin(ct)), PI)
		# the spokes, and the smeared surface that stands in for them at speed
		var sk = parts.get("spk_f" if front else "spk_r"); var bs = parts.get("blr_f" if front else "blr_r"); if sk == null: sk = parts.get("spk_r"); if bs == null: bs = parts.get("blr_r")
		if sk: var si := MeshInstance3D.new(); si.mesh = sk.mesh; side.add_child(si); _apply_materials(si); spokes.append(si)
		if bs:
			if blur_mat == null: blur_mat = ShaderMaterial.new(); blur_mat.shader = load("res://shaders/rim_blur.gdshader")
			var bi := MeshInstance3D.new(); bi.mesh = bs.mesh; bi.material_override = blur_mat; bi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; side.add_child(bi); bi.visible = false; blurs.append(bi)
		var bl = parts.get("brl_f" if front else "brl_r")
		if bl: var li := MeshInstance3D.new(); li.mesh = bl.mesh; side.add_child(li); _apply_materials(li); li.visible = rim_ring; barrels.append(li)
		i += 1
	src.free()
	if meta.has("tailbar"): _tailbar(meta.tailbar)
	if meta.has("tailq"): for q in meta.tailq: _lampq(q, "tail")
	if meta.has("headq"): for q in meta.headq: _lampq(q, "head")
	if meta.has("rplate"):
		var rp: Array = meta.rplate; var a := []; a.resize(Mesh.ARRAY_MAX); var hw: float = rp[2] * 0.5; var hh: float = rp[2] * 0.12; a[Mesh.ARRAY_VERTEX] = PackedVector3Array([Vector3(-hw, rp[0] - hh, rp[1]), Vector3(hw, rp[0] - hh, rp[1]), Vector3(hw, rp[0] + hh, rp[1]), Vector3(-hw, rp[0] + hh, rp[1])]); a[Mesh.ARRAY_NORMAL] = PackedVector3Array([Vector3.BACK, Vector3.BACK, Vector3.BACK, Vector3.BACK]); _plates(a)
	set_paint(opts.get("paint", Color(0.55, 0.02, 0.02)), opts.get("finish", 0))
	set_rims(opts.get("rims", Color(0.62, 0.63, 0.65)))
	set_lights(0.0, 0.0, false)
	_make_shadow()
	for n in find_children("*", "VisualInstance3D", true, false): n.layers = 2
	return self

## a light strip laid on the tail: rows of x, low y, low z, high y, high z
func _tailbar(L: Array) -> void:
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in L.size() - 1:
		var a: Array = L[i]; var b: Array = L[i + 1]; var q := [Vector3(a[0], a[1], a[2]), Vector3(a[0], a[3], a[4]), Vector3(b[0], b[3], b[4]), Vector3(b[0], b[1], b[2])]; var n: Vector3 = (q[2] - q[0]).cross(q[1] - q[0]).normalized(); if n.z < 0.0: n = -n
		for k in [0, 1, 2, 0, 2, 3]: st.set_normal(n); st.add_vertex(q[k])
	var mi := MeshInstance3D.new(); mi.mesh = st.commit(); mi.material_override = _lampmat("tail", null, Color(0.34, 0.003, 0.0015)); mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; body.add_child(mi)

## a small lamp from four points (rain light, strips on the wing ends)
func _lampq(L: Array, kind: String) -> void:
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var q: Array[Vector3] = []
	for a in L: q.append(Vector3(a[0], a[1], a[2]))
	for k in [0, 1, 2, 0, 2, 3, 0, 2, 1, 0, 3, 2]: st.set_normal(Vector3(0, 0, 1 if kind == "tail" else -1)); st.add_vertex(q[k])
	var mi := MeshInstance3D.new(); mi.mesh = st.commit(); mi.material_override = _lampmat(kind, null, Color(0.34, 0.003, 0.0015) if kind == "tail" else Color(0.85, 0.93, 1.0)); mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; body.add_child(mi)

## the secret car before it is won: only its outline can be seen
func veil() -> void:
	var m := ShaderMaterial.new(); m.shader = load("res://shaders/secret.gdshader")
	for n in _all(self): if n is GeometryInstance3D and n != shadow_blob: (n as GeometryInstance3D).material_override = m; (n as GeometryInstance3D).material_overlay = null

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
	var P: PackedVector3Array = a[Mesh.ARRAY_VERTEX]; var N: PackedVector3Array = a[Mesh.ARRAY_NORMAL]; var ci := ["kestrel", "vulcan", "sovereign", "nocturne", "falcone", "vesper", "basilisk", "solaris", "meltem", "akhal", "toygar"].find(id); _pn += 1; var k := ci if _pn < 3 else 11 + (_pn % 5)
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
		m = StandardMaterial3D.new(); m.albedo_color = col * (0.22 if kind == "tail" else 0.5)
	m.cull_mode = BaseMaterial3D.CULL_DISABLED if m.transparency == BaseMaterial3D.TRANSPARENCY_DISABLED else m.cull_mode
	m.roughness = 0.12; m.emission_enabled = true; m.emission = col; m.emission_energy_multiplier = 0.0
	if not lamp.has(kind): lamp[kind] = []
	var lm := lit(m); lamp[kind].append(lm)
	if m.albedo_texture == null: lm.set_shader_parameter("led", 96.0 if kind == "tail" else 0.0)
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
		"console":   # displays on the dashboard
			var c := StandardMaterial3D.new(); c.albedo_color = Color(0.01, 0.01, 0.012); c.roughness = 0.16; c.emission_enabled = true; c.emission = Color.WHITE; c.emission_texture = load("res://assets/tex/console.png"); c.emission_energy_multiplier = 0.9; return lit(c)
		"rim_dark": return _std("rim_dark", Color(0.035, 0.035, 0.038), 0.85, 0.32)
		"chrome": return _std("chrome", Color(0.82, 0.83, 0.85), 1.0, 0.07)
		"chrome_dark": return _std("chrome_dark", Color(0.16, 0.165, 0.175), 1.0, 0.2)
		"mirror": return _std("mirror", Color(0.9, 0.9, 0.9), 1.0, 0.02)
		"gloss_black": return _std("gloss_black", Color(0.008, 0.008, 0.009), 0.0, 0.08)
		"matte_black": return _std("matte_black", Color(0.02, 0.02, 0.021), 0.0, 0.62)
		"void": return _std("void", Color(0.004, 0.004, 0.004), 0.0, 0.95)
		"caliper": var cc: Array = CALIPER.get(id, [Color(0.55, 0.015, 0.01), 0.1]); return _std("caliper_" + id, cc[0], cc[1], 0.25)
		"locknut": return _std("locknut", Color(0.50, 0.018, 0.012), 0.85, 0.28)
		"disc": return _discmat()
		"disc_bell": return _std("disc_bell", Color(0.13, 0.13, 0.135), 0.9, 0.40)
		"caltext": return _std("caltext_" + id, Color(0.80, 0.80, 0.80) if CALIPER.get(id, [Color.RED])[0].v < 0.62 or id == "basilisk" else Color(0.02, 0.02, 0.02), 0.0, 0.4)
		"tyre": return _std("tyre", Color(0.016, 0.016, 0.017), 0.0, 0.82)
		"tyre_b": return _std("tyre_b", Color(0.019, 0.0185, 0.018), 0.0, 0.86)
		"plate": return _std("plate", Color(0.75, 0.76, 0.78), 0.0, 0.35)
		"interior": return _std("interior", Color(0.018, 0.018, 0.02), 0.0, 0.7)
		"interior_accent": return _std("interior_accent", Color(0.23, 0.02, 0.015), 0.0, 0.55)
		"glass":
			return _std("glass", Color(0.02, 0.028, 0.03, 0.42), 0.0, 0.02, {"transparency": BaseMaterial3D.TRANSPARENCY_ALPHA, "metallic_specular": 0.9})
		"glass_clear":
			return _std("glass_clear", Color(0.06, 0.065, 0.07, 0.22), 0.0, 0.02, {"transparency": BaseMaterial3D.TRANSPARENCY_ALPHA, "metallic_specular": 0.9})
		"interior_tan": return _std("interior_tan", Color(0.235, 0.115, 0.050), 0.0, 0.58)
		"accent": return _std("accent", Color(0.85, 0.36, 0.01), 0.0, 0.3)
		"lamp_case": return _std("lamp_case", Color(0.10, 0.003, 0.004), 0.0, 0.05, {"metallic_specular": 0.7})
		"glass_red": return _std("glass_red", Color(0.20, 0.002, 0.003, 0.45), 0.0, 0.03, {"transparency": BaseMaterial3D.TRANSPARENCY_ALPHA, "metallic_specular": 0.9})
		"glass_smoke": return _std("glass_smoke", Color(0.012, 0.006, 0.007, 0.80), 0.0, 0.03, {"transparency": BaseMaterial3D.TRANSPARENCY_ALPHA, "metallic_specular": 0.9})
		"glass_dark": return _std("glass_dark", Color(0.006, 0.007, 0.008), 0.0, 0.03, {"metallic_specular": 0.8})
		"lamp_head": return _lampmat("head", im, Color(0.85, 0.93, 1.0))
		"lamp_tail": return _lampmat("tail", im, Color(1.0, 0.009, 0.004))
		"lamp_signal": return _lampmat("signal", im, Color(1.0, 0.38, 0.02))
		"lamp_reverse": return _lampmat("reverse", im, Color(1.0, 1.0, 1.0))
		"tyre_g":
			if not _shared.has("tyre_g"):
				var m := StandardMaterial3D.new(); m.albedo_texture = load("res://assets/cars/tyre/tyre_a.png"); m.normal_enabled = true; m.normal_texture = load("res://assets/cars/tyre/tyre_n.png"); m.normal_scale = 1.0; m.roughness_texture = load("res://assets/cars/tyre/tyre_orm.png"); m.roughness = 1.0; m.metallic = 0.0; m.metallic_specular = 0.28; m.albedo_color = Color(0.55, 0.55, 0.56); _shared["tyre_g"] = lit(m)
			return _shared["tyre_g"]
		"susp_t":   # open suspension: the arms follow the wheels
			if im is StandardMaterial3D and susp_mat == null: var m: StandardMaterial3D = im.duplicate(); susp_mat = lit(m); susp_mat.shader = load("res://shaders/car_susp.gdshader"); susp_mat.set_shader_parameter("trx", Vector2(absf(meta.wheels.FL[0]) * 0.50, absf(meta.wheels.FL[0]) * 0.93))
			return susp_mat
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

## brake rotors: carbon-ceramic on the fast cars, drilled steel on the others
const CERAMIC := ["yildirim", "samum", "solaris", "akhal", "basilisk", "vesper", "falcone", "nocturne"]
const CALIPER := {"kestrel": [Color(0.55, 0.015, 0.01), 0.1], "vulcan": [Color(0.80, 0.42, 0.01), 0.0], "sovereign": [Color(0.30, 0.30, 0.31), 0.85], "toygar": [Color(0.42, 0.25, 0.07), 0.9], "meltem": [Color(0.60, 0.03, 0.01), 0.1], "nocturne": [Color(0.03, 0.42, 0.30), 0.35], "falcone": [Color(0.014, 0.014, 0.015), 0.0],
	"vesper": [Color(0.014, 0.014, 0.015), 0.0], "basilisk": [Color(0.78, 0.17, 0.01), 0.1], "solaris": [Color(0.014, 0.014, 0.015), 0.0], "akhal": [Color(0.50, 0.32, 0.10), 0.9], "samum": [Color(0.02, 0.10, 0.42), 0.6], "alabay": [Color(0.42, 0.25, 0.07), 0.9], "gaplan": [Color(0.62, 0.05, 0.012), 0.2], "jeren": [Color(0.42, 0.02, 0.012), 0.2], "yildirim": [Color(0.02, 0.02, 0.02), 0.3]}
func _discmat() -> ShaderMaterial:
	var c := CERAMIC.has(id); var k := "disc_c" if c else "disc_s"
	if not _shared.has(k): var m := ShaderMaterial.new(); m.shader = load("res://shaders/rotor.gdshader"); m.set_shader_parameter("ceramic", 1.0 if c else 0.0); _shared[k] = m
	return _shared[k]

func _paintmat() -> ShaderMaterial:
	var m := ShaderMaterial.new(); m.shader = load("res://shaders/car_paint.gdshader")
	m.set_shader_parameter("flake_tex", load("res://assets/tex/flakes.png")); m.set_shader_parameter("noise_tex", load("res://assets/tex/noise.png"))
	var tp := "res://assets/cars/trim/%s.png" % id
	if ResourceLoader.exists(tp): m.set_shader_parameter("trim", load(tp)); m.set_shader_parameter("trim_on", 1.0)
	if ROOF.has(id): m.set_shader_parameter("roof_y", ROOF[id])
	if ResourceLoader.exists("res://assets/cars/skin/%s_a.png" % id): m.set_shader_parameter("skin_on", 1.0); for q in ["a", "n", "r"]: m.set_shader_parameter("skin_" + q, load("res://assets/cars/skin/%s_%s.png" % [id, q]))
	return m
const ROOF := {"alabay": 2.16}
## the garage has its own light rig, the road uses the baked city light
func set_studio(on: bool) -> void:
	for m in [paint_mat, paint2_mat]: if m: m.shader = load("res://shaders/car_paint_studio.gdshader" if on else "res://shaders/car_paint.gdshader")
## finish: 0 metallic, 1 gloss, 2 matte, 3 pearl/chameleon, 4 satin chrome
var susp_mat: ShaderMaterial; var mud := 0.0; var _mudw := -1.0
## dust and mud build up on loose ground, rain washes them off
func set_mud(v: float, col := Color(0.44, 0.36, 0.27)) -> void:
	mud = clampf(v, 0.0, 1.0)
	if paint_mat and absf(mud - _mudw) > 0.012: _mudw = mud; paint_mat.set_shader_parameter("dirt", mud); paint_mat.set_shader_parameter("mud_col", col)
func set_paint(c: Color, finish := 0) -> void:
	if not paint_mat: return
	var e := c.darkened(0.55); var me := 0.55; var ro := 0.36; var co := 1.0; var fl := 0.7
	match finish:
		1: me = 0.0; ro = 0.42; fl = 0.0; e = c.darkened(0.25)
		2: me = 0.25; ro = 0.62; co = 0.0; fl = 0.0; e = c.lightened(0.05)
		3: me = 0.75; ro = 0.28; fl = 1.0; e = Color.from_hsv(fmod(c.h + 0.16, 1.0), min(c.s * 1.1, 1.0), c.v * 0.7)
		4: me = 1.0; ro = 0.18; co = 0.4; fl = 0.0; e = c.lightened(0.2)
		5: me = 0.60; ro = 0.22; fl = 0.4; e = c.darkened(0.35)
	paint_mat.set_shader_parameter("base_color", c); paint_mat.set_shader_parameter("edge_color", e)
	paint_mat.set_shader_parameter("metallic", me); paint_mat.set_shader_parameter("roughness", ro)
	paint_mat.set_shader_parameter("coat", co); paint_mat.set_shader_parameter("flakes", fl); paint_mat.set_shader_parameter("crystal", 1.0 if finish == 5 else 0.0)

func set_rims(c: Color) -> void:
	for m in rim_mats: m.set_shader_parameter("col", c)
	if blur_mat: blur_mat.set_shader_parameter("col", c)

func set_lights(head: float, brake: float, reverse: bool, sig := 0.0, running := true, hi := 0.0) -> void:
	for m in lamp.get("head", []): m.set_shader_parameter("em_e", lerpf(1.6 if running else 0.0, 5.0 + 4.0 * hi, head))
	for m in lamp.get("tail", []): m.set_shader_parameter("em_e", lerpf(lerpf(1.0 if running else 0.0, 2.2, head), 8.5, brake))
	for m in lamp.get("reverse", []): m.set_shader_parameter("em_e", 4.0 if reverse else 0.0)
	for m in lamp.get("signal", []): m.set_shader_parameter("em_e", 6.0 * sig)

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
## a hard blow cracks the windscreen (or the rear window); the next one makes the cracks run further
var _crack := Vector4.ZERO
func crack(front: bool, s: float) -> void:
	if not body.has_node("bodyglass"): return
	var w: Array = meta.get("ws" if front else "rw", meta.get("ws", []))
	if w.is_empty(): return
	if _crack.w < 0.01: _crack = Vector4(randf_range(-0.40, 0.40), w[0], w[1], 0.0)
	_crack.w = minf(_crack.w + clampf((s - 9.0) * 0.035, 0.12, 0.55), 0.95); (body.get_node("bodyglass") as MeshInstance3D).set_instance_shader_parameter("crack", _crack)
func repair() -> void:
	if _crack.w > 0.0 and body.has_node("bodyglass"): _crack = Vector4.ZERO; (body.get_node("bodyglass") as MeshInstance3D).set_instance_shader_parameter("crack", _crack)
	if _dn == 0: return
	_dn = 0; _dent.fill(Vector4.ZERO)
	for m in [paint_mat, paint2_mat]: if m: m.set_shader_parameter("dents", _dent)
## weight transfer you can see: the body rolls, dives and squats on its springs
var _ln := Vector2.ZERO; var _lv := Vector2.ZERO
func lean(dt: float, lat: float, lon: float) -> void:
	var tg := Vector2(clampf(lon, -1.6, 1.4) * 0.024, clampf(lat, -2.2, 2.2) * 0.026); var h := minf(dt, 0.033)
	_lv += ((tg - _ln) * 150.0 - _lv * 15.0) * h; _ln += _lv * h; body.rotation.x = _ln.x; body.rotation.z = _ln.y
## Per frame visual update. omega in rad/s, comp = suspension offset in metres (up positive)
func paint_now() -> Color: var c = paint_mat.get_shader_parameter("base_color") if paint_mat else null; return c if c is Color else Color.WHITE
func animate(dt: float, steer: float, omega: Array, comp: Array, camber := 0.0) -> void:
	for i in 4:
		var p := pivots[i]
		p.position.y = wheel_pos[i].y + comp[i]
		p.rotation = Vector3(0.0, steer if i < 2 else 0.0, (camber if i % 2 == 0 else -camber))
		spin[i] = fposmod(spin[i] - omega[i] * dt, TAU)
		var hot := i < blurs.size() and absf(omega[i]) > 44.0
		if not hot: spinners[i].rotation.x = spin[i]
		if hot or _hot[i]:      # at speed the shader turns the wheel, the node stands still
			var sp: float = fposmod(spin[i] - spinners[i].rotation.x, TAU) * (1.0 if i % 2 == 0 else -1.0) if hot else 0.0; wheel_mi[i].set_instance_shader_parameter("spin", sp)
			if barrels.size() > i: barrels[i].set_instance_shader_parameter("spin", sp)
			_hot[i] = hot
		if i < blurs.size():
			var b: float = smoothstep(14.0, 46.0, absf(omega[i])); blurs[i].visible = b > 0.02; if spokes.size() > i: spokes[i].visible = b < 0.985
			if barrels.size() > i: barrels[i].visible = rim_ring or b >= 0.985
			if b > 0.02 and absf(b - _bl[i]) > 0.004: _bl[i] = b; blurs[i].set_instance_shader_parameter("amount", b)
		var bk := Vector2(clampf((heat[i] - 330.0) / 480.0, 0.0, 1.0) if heat.size() == 4 else 0.0, smoothstep(12.0, 40.0, absf(omega[i])))
		if bk.distance_squared_to(_brk[i]) > 1e-4: _brk[i] = bk; wheel_mi[i].set_instance_shader_parameter("brk", bk)
	if susp_mat: susp_mat.set_shader_parameter("trv", Vector4(comp[0], comp[1], comp[2], comp[3]))
	if shadow_blob: lay_shadow(comp)
	if steer_node: steer_node.basis = Basis(steer_axis, -steer * 6.0 * signf(steer_axis.z if absf(steer_axis.z) > 0.1 else 1.0))

## the contact shadow lies on the road under the four wheels, however far the springs are pressed in
func lay_shadow(c: Array) -> void:
	var w := wheel_pos; var zf := (w[0].z + w[1].z) * 0.5; var zr := (w[2].z + w[3].z) * 0.5; var hf: float = (c[0] + c[1]) * 0.5; var hr: float = (c[2] + c[3]) * 0.5
	var bx: float = ((c[1] - c[0]) / (w[1].x - w[0].x) + (c[3] - c[2]) / (w[3].x - w[2].x)) * 0.5; var bz := (hr - hf) / (zr - zf)
	shadow_blob.transform = Transform3D(Vector3(1, bx, 0), Vector3(0, 1, 0), Vector3(0, bz, 1), Vector3(0, hf - bz * zf, 0))
	var f := clampf((maxf(hf, hr) + 0.128) / 0.06, 0.0, 1.0)
	if air >= 0.0:
		var z := global_basis.z; z = (z - air_n * z.dot(air_n)).normalized(); f = exp(-air * 0.85) if air < 8.0 else 0.0; shadow_blob.transform = global_transform.affine_inverse() * Transform3D(Basis(air_n.cross(z), air_n, z).scaled(Vector3.ONE * (1.0 + 0.12 * air)), global_position + Vector3.DOWN * air)
	if absf(f - _sf) > 0.01: _sf = f; shadow_blob.set_instance_shader_parameter("fade", f); shadow_blob.visible = f > 0.01

func _make_shadow() -> void:
	var tex_path := "res://assets/cars/shadow/%s.png" % id
	if not ResourceLoader.exists(tex_path): return
	shadow_blob = MeshInstance3D.new()
	var pm := PlaneMesh.new(); pm.size = Vector2(3.6, 6.8); pm.subdivide_depth = 9; shadow_blob.mesh = pm
	var m := ShaderMaterial.new(); m.shader = load("res://shaders/cshadow.gdshader"); m.set_shader_parameter("occ", load(tex_path)); m.set_shader_parameter("box", Vector3(meta.size[0] * 0.47, meta.size[2], meta.size[1] * 0.49)); m.render_priority = -1
	shadow_blob.material_override = m; shadow_blob.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; shadow_blob.extra_cull_margin = 0.5
	add_child(shadow_blob)
