class_name CarVisual
extends Node3D
## Builds a detailed hero car from its processed model and drives wheels, lamps, steering wheel and paint.

const DIR := "res://assets/cars/hero/"
static var _shared := {}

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
var rim_mats: Array[StandardMaterial3D] = []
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

static func _std(nm: String, col: Color, metal: float, rough: float, extra := {}) -> StandardMaterial3D:
	if _shared.has(nm): return _shared[nm]
	var m := StandardMaterial3D.new()
	m.albedo_color = col; m.metallic = metal; m.roughness = rough
	m.vertex_color_use_as_albedo = false
	for k in extra: m.set(k, extra[k])
	_shared[nm] = m
	return m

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
	src.free()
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

func _lampmat(kind: String, im: Material, col: Color) -> Material:
	var m: StandardMaterial3D
	if im is StandardMaterial3D and im.albedo_texture:
		m = im.duplicate(); m.emission_texture = im.albedo_texture; m.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; m.albedo_color.a = 0.9; m.metallic_specular = 0.6
	else:
		m = StandardMaterial3D.new(); m.albedo_color = col * 0.5
	m.roughness = 0.12; m.emission_enabled = true; m.emission = col; m.emission_energy_multiplier = 0.0
	if not lamp.has(kind): lamp[kind] = []
	lamp[kind].append(m)
	return m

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
			var m := StandardMaterial3D.new(); m.metallic = 1.0; m.roughness = 0.24; m.albedo_color = Color(0.6, 0.6, 0.62); rim_mats.append(m); return m
		"rim_dark": return _std("rim_dark", Color(0.035, 0.035, 0.038), 0.85, 0.32)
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
					var m: StandardMaterial3D = im.duplicate(); m.albedo_color = Color(0.022, 0.022, 0.023) if not m.albedo_texture else Color(1, 1, 1); m.roughness = 0.8; m.metallic = 0.0; m.emission_enabled = false; _shared[id + nm] = m
				return _shared[id + nm]
		"dash":
			if im is StandardMaterial3D:
				var m: StandardMaterial3D = im.duplicate(); m.emission_energy_multiplier = 0.8; return m
	if im is StandardMaterial3D:
		var key := id + nm
		if not _shared.has(key):
			var m: StandardMaterial3D = im.duplicate(); m.emission_enabled = false; _shared[key] = m
		return _shared[key]
	return null

func _paintmat() -> ShaderMaterial:
	var m := ShaderMaterial.new(); m.shader = load("res://shaders/car_paint.gdshader")
	m.set_shader_parameter("flake_tex", load("res://assets/tex/flakes.png")); m.set_shader_parameter("noise_tex", load("res://assets/tex/noise.png"))
	return m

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
	for m in rim_mats: m.albedo_color = c

func set_lights(head: bool, brake: float, reverse: bool, signal_dir: int, running := true) -> void:
	for m in lamp.get("head", []): m.emission_energy_multiplier = 9.0 if head else (1.6 if running else 0.0)
	for m in lamp.get("tail", []): m.emission_energy_multiplier = lerpf(1.3 if (head or running) else 0.0, 7.5, brake)
	for m in lamp.get("reverse", []): m.emission_energy_multiplier = 4.0 if reverse else 0.0
	for m in lamp.get("signal", []): m.emission_energy_multiplier = 5.0 if signal_dir != 0 else 0.0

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
