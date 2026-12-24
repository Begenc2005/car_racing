class_name Props
extends Node3D
## Street furniture, trees, signals, cables, lamps and parked cars. Everything is batched per cell with distance fade.
const TREES := ["treeA", "treeB", "treeC", "palm", "pine"]
const CROWN := {"treeA": Vector3(5.2, 2.9, 2.7), "treeB": Vector3(5.8, 2.6, 3.3), "treeC": Vector3(6.0, 3.9, 3.4), "palm": Vector3(8.3, 3.4, 2.2), "pine": Vector3(6.6, 2.6, 6.4)}   # centre height, radius, half height
const CODE := ["lamp1", "lamp2", "lamp3", "tl_arm", "tl_pole", "grate", "spire", "cable"]
const SCAN := ["bench", "hydrant", "ubox1", "ubox2", "bin", "planter", "cafe"]
const CELL := 220.0
const PALETTE := [Color(0.80, 0.80, 0.79), Color(0.045, 0.045, 0.05), Color(0.30, 0.31, 0.33), Color(0.52, 0.53, 0.55), Color(0.34, 0.02, 0.02), Color(0.03, 0.07, 0.19), Color(0.13, 0.17, 0.20), Color(0.36, 0.31, 0.24), Color(0.05, 0.13, 0.09), Color(0.62, 0.60, 0.54), Color(0.02, 0.17, 0.30), Color(0.48, 0.20, 0.03)]
static var tmeta := {}
static var tmesh := {}
static var tmat := {}; static var car_lod := 1.0
var data := {}
var prop_mat: ShaderMaterial
var parked: Array[MeshInstance3D] = []
var lod_scale := 1.0

static func traffic_types() -> Array: return ["sedan10", "hatch", "suv", "compact95", "sedan80", "taxi", "police", "boxtruck", "boxpickup", "pickup", "sedan83", "bus"]
static func load_traffic(id: String) -> void:
	if tmesh.has(id): return
	var meta: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/traffic/%s.json" % id)); tmeta[id] = meta
	var s: Node = load("res://assets/cars/traffic/%s.glb" % id).instantiate(); var mi: MeshInstance3D = s.find_children("*", "MeshInstance3D", true, false)[0]; tmesh[id] = mi.mesh; s.free()
	var m := ShaderMaterial.new(); m.shader = load("res://shaders/traffic.gdshader"); m.set_shader_parameter("a_tex", load("res://assets/cars/traffic/%s_a.png" % id)); m.set_shader_parameter("m_tex", load("res://assets/cars/traffic/%s_m.png" % id)); m.set_shader_parameter("groundmap", load("res://assets/tex/groundmap.png"))
	var wp := PackedVector3Array()
	for k in ["FL", "FR", "RL", "RR"]: var w: Array = meta.wheels[k]; wp.append(Vector3(w[0], w[2], -w[1]))
	m.set_shader_parameter("wheel_pos", wp); m.set_shader_parameter("radius", meta.radius); m.set_shader_parameter("zmm", Vector2(-meta.size[1] * 0.5, meta.size[1] * 0.5)); tmat[id] = m
	var sm := StandardMaterial3D.new(); sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; sm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; sm.albedo_texture = load("res://assets/cars/shadow/t_%s.png" % id); sm.albedo_color = Color(0, 0, 0, 0.9); sm.render_priority = -1; tmat[id + "_s"] = sm
static func make_car(id: String, col: Color, blob := true) -> MeshInstance3D:
	load_traffic(id); var mi := MeshInstance3D.new(); mi.layers = 4; mi.mesh = tmesh[id]; mi.material_override = tmat[id]; mi.set_instance_shader_parameter("tint", col); mi.lod_bias = car_lod
	if blob:
		var b := MeshInstance3D.new(); var pm := PlaneMesh.new(); pm.size = Vector2(tmeta[id].size[0] + 1.4, tmeta[id].size[1] + 1.6); b.mesh = pm; b.material_override = tmat[id + "_s"]; b.position.y = 0.03; b.layers = 4; b.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; b.visibility_range_end = 90.0; mi.add_child(b)
	return mi

func build(city: Node3D) -> void:
	data = JSON.parse_string(FileAccess.get_file_as_string("res://data/instances.json"))
	var gm: Texture2D = load("res://assets/tex/groundmap.png")
	prop_mat = ShaderMaterial.new(); prop_mat.shader = load("res://shaders/prop.gdshader"); prop_mat.set_shader_parameter("groundmap", gm); prop_mat.set_shader_parameter("screen_tex", load("res://assets/tex/gantry.png")); prop_mat.set_shader_parameter("screen_tex", load("res://assets/tex/gantry.png"))
	var fol := ShaderMaterial.new(); fol.shader = load("res://shaders/foliage.gdshader"); fol.set_shader_parameter("tex", load("res://assets/tex/leaves.png")); fol.set_shader_parameter("ntex", load("res://assets/tex/leaves_d.png")); fol.set_shader_parameter("bark", load("res://assets/tex/bark.jpg")); fol.set_shader_parameter("groundmap", gm)
	var ff := fol.duplicate(); ff.set_shader_parameter("tex", load("res://assets/tex/trees_far.png")); ff.set_shader_parameter("ntex", load("res://assets/tex/trees_far_d.png"))
	ff.set_shader_parameter("near_cut", 115.0)
	for t in TREES:
		var fa := fol.duplicate(); var fb := ff.duplicate(); fa.set_shader_parameter("crown", CROWN[t]); fb.set_shader_parameter("crown", CROWN[t]); if t == "palm" or t == "pine": fa.set_shader_parameter("mip_bias", -0.3)
		_forest(t, data.inst.get(t, []), [load("res://world/props/%s_0.res" % t), load("res://world/props/%s_1.res" % t), load("res://world/props/%s_2.res" % t)], [fa, fa, fb])
	for t in CODE:
		if t == "cable": _cables(data.inst.get(t, [])); continue
		_batch(t, data.inst.get(t, []), load("res://world/props/%s_0.res" % t), load("res://world/props/%s_1.res" % t), prop_mat, 60.0, {"grate": 70.0, "spire": 3000.0, "lamp1": 420.0, "lamp2": 700.0, "tl_arm": 330.0}.get(t, 260.0), t != "grate")
	for t in SCAN:
		var s: Node = load("res://assets/props/%s.glb" % t).instantiate(); var mi: MeshInstance3D = s.find_children("*", "MeshInstance3D", true, false)[0]; var mesh := mi.mesh
		for i in mesh.get_surface_count():
			var o = mesh.surface_get_material(i)
			if o is StandardMaterial3D:
				var m := ShaderMaterial.new(); m.shader = load("res://shaders/scan_prop.gdshader"); m.set_shader_parameter("alb", o.albedo_texture); m.set_shader_parameter("nrm", o.normal_texture); m.set_shader_parameter("orm", o.roughness_texture); m.set_shader_parameter("groundmap", gm); mesh.surface_set_material(i, m)
		s.free(); _batch(t, data.inst.get(t, []), mesh, null, null, 85.0, 85.0, false)
	for w in data.water:
		var pts := PackedVector2Array(); for p in w[0]: pts.append(Vector2(p[0], p[1]))
		var idx := Geometry2D.triangulate_polygon(pts); var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); st.set_normal(Vector3.UP)
		for i in range(0, idx.size(), 3):
			var tri := [idx[i], idx[i + 1], idx[i + 2]]; var a := pts[tri[0]]; var b := pts[tri[1]]; var c := pts[tri[2]]
			if (b - a).cross(c - a) < 0: tri.reverse()
			for k in tri: st.add_vertex(Vector3(pts[k].x, w[1], pts[k].y))
		var mi := MeshInstance3D.new(); mi.mesh = st.commit(); mi.material_override = WorldMats.m.water; mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(mi)
	for c in data.cars:
		var mi := make_car(c[0], PALETTE[int(c[6])]); mi.position = Vector3(c[1], c[2], c[3]); mi.rotation = Vector3(asin(clampf(-c[5] * 0.5 * 0.0, -0.2, 0.2)), c[4], 0); mi.visibility_range_end = 210.0; mi.rotate_object_local(Vector3.RIGHT, atan(c[5])); add_child(mi); parked.append(mi)

## trees: full mesh close by, light mesh further out, crossed photographs in the distance
var forest: Array = [[], [], []]
const TCELL := [64.0, 96.0, 200.0]
func _forest(nm: String, L: Array, ms: Array, mats: Array) -> void:
	var cells := {}
	for q in L:
		var k := Vector2i(floori(q[0] / 64.0), floori(q[2] / 64.0))
		if not cells.has(k): cells[k] = []
		cells[k].append(q)
	var cen := {}
	for k in cells: var y := 0.0; for q in cells[k]: y += q[1]; cen[k] = Vector3((k.x + 0.5) * 64.0, y / cells[k].size(), (k.y + 0.5) * 64.0)
	for lod in 2:
		for k in cells:
			var arr: Array = cells[k]; var o: Vector3 = cen[k]; var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.mesh = ms[lod]; mm.instance_count = arr.size()
			for i in arr.size(): var q: Array = arr[i]; mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, q[3]).scaled(Vector3.ONE * q[4]), Vector3(q[0], q[1], q[2]) - o))
			var mi := MultiMeshInstance3D.new(); mi.multimesh = mm; mi.position = o; mi.name = "%s_%d_%d_%d" % [nm, k.x, k.y, lod]; mi.material_override = mats[lod]; mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; mi.custom_aabb = AABB(Vector3(-36, -9, -36), Vector3(72, 30, 72)); mi.set_meta("sh", lod); mi.set_meta("sun", lod == 1); add_child(mi); forest[lod].append(mi)
	# every distant tree of a kind in one draw; the shader folds away those that the nearer levels already show
	var fm := MultiMesh.new(); fm.transform_format = MultiMesh.TRANSFORM_3D; fm.use_custom_data = true; fm.mesh = ms[2]; fm.instance_count = L.size(); var n := 0
	for k in cells:
		var o: Vector3 = cen[k] + Vector3(0, 6, 0)
		for q in cells[k]: fm.set_instance_transform(n, Transform3D(Basis(Vector3.UP, q[3]).scaled(Vector3.ONE * q[4]), Vector3(q[0], q[1], q[2]))); fm.set_instance_custom_data(n, Color(o.x, o.y, o.z, 1.0)); n += 1
	var fi := MultiMeshInstance3D.new(); fi.multimesh = fm; fi.name = nm + "_far_0_2"; fi.material_override = mats[2]; fi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; fi.set_meta("sun", false); add_child(fi); forest[2].append(fi)
func tree_ranges(d: int) -> void:
	var r: Array = [[52.0, 115.0], [70.0, 170.0], [110.0, 260.0], [190.0, 460.0]][d]
	for mi in forest[0]: mi.visibility_range_end = r[0]
	for mi in forest[1]: mi.visibility_range_begin = r[0]; mi.visibility_range_end = r[1]
	for mi in forest[2]: (mi.material_override as ShaderMaterial).set_shader_parameter("near_cut", r[1] - 3.0)
func _batch(nm: String, L: Array, m0: Mesh, m1: Mesh, mat: Material, d0: float, d1: float, shadow: bool) -> void:
	var cells := {}
	for q in L:
		var k := Vector2i(floori(q[0] / CELL), floori(q[2] / CELL))
		if not cells.has(k): cells[k] = []
		cells[k].append(q)
	for k in cells:
		var arr: Array = cells[k]
		for lod in (2 if m1 else 1):
			var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_custom_data = nm.begins_with("tl_"); mm.mesh = m0 if lod == 0 else m1; mm.instance_count = arr.size()
			for i in arr.size():
				var q: Array = arr[i]; mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, q[3]).scaled(Vector3.ONE * q[4]), Vector3(q[0], q[1], q[2])))
				if mm.use_custom_data: mm.set_instance_custom_data(i, Color(q[5], 0, 0, 0))
			var mi := MultiMeshInstance3D.new(); mi.multimesh = mm; mi.name = "%s_%d_%d_%d" % [nm, k.x, k.y, lod]
			if mat: mi.material_override = mat
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			if shadow: mi.set_meta("sh", lod)
			if m1:
				if lod == 0: mi.visibility_range_end = d0 + CELL * 0.6
				else: mi.visibility_range_begin = d0 + CELL * 0.6; mi.visibility_range_end = d1 + CELL * 0.7
			else: mi.visibility_range_end = d1 + CELL * 0.6
			add_child(mi)

func _cables(L: Array) -> void:
	var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.mesh = load("res://world/props/cable_0.res"); mm.instance_count = L.size()
	for i in L.size():
		var a := Vector3(L[i][0], L[i][1], L[i][2]); var b := Vector3(L[i][3], L[i][4], L[i][5]); var y := b - a; var x := y.cross(Vector3.FORWARD).normalized(); mm.set_instance_transform(i, Transform3D(Basis(x, y, x.cross(y).normalized()), a))
	var mi := MultiMeshInstance3D.new(); mi.multimesh = mm; mi.material_override = prop_mat; mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(mi)
