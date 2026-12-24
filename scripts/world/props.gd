class_name Props
extends Node3D
## Street furniture, trees, signals, cables, lamps and parked cars. Everything is batched per cell with distance fade.
const TREES := ["treeA", "treeB", "treeC", "palm", "pine"]
const CODE := ["lamp1", "lamp2", "lamp3", "tl_arm", "tl_pole", "grate", "spire", "cable"]
const SCAN := ["bench", "hydrant", "ubox1", "ubox2", "bin", "planter", "cafe"]
const CELL := 220.0
const PALETTE := [Color(0.80, 0.80, 0.79), Color(0.045, 0.045, 0.05), Color(0.30, 0.31, 0.33), Color(0.52, 0.53, 0.55), Color(0.34, 0.02, 0.02), Color(0.03, 0.07, 0.19), Color(0.13, 0.17, 0.20), Color(0.36, 0.31, 0.24), Color(0.05, 0.13, 0.09), Color(0.62, 0.60, 0.54), Color(0.02, 0.17, 0.30), Color(0.48, 0.20, 0.03)]
static var tmeta := {}
static var tmesh := {}
static var tmat := {}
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
	load_traffic(id); var mi := MeshInstance3D.new(); mi.mesh = tmesh[id]; mi.material_override = tmat[id]; mi.set_instance_shader_parameter("tint", col)
	if blob:
		var b := MeshInstance3D.new(); var pm := PlaneMesh.new(); pm.size = Vector2(tmeta[id].size[0] + 1.4, tmeta[id].size[1] + 1.6); b.mesh = pm; b.material_override = tmat[id + "_s"]; b.position.y = 0.03; b.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; b.visibility_range_end = 90.0; mi.add_child(b)
	return mi

func build(city: Node3D) -> void:
	data = JSON.parse_string(FileAccess.get_file_as_string("res://data/instances.json"))
	var gm: Texture2D = load("res://assets/tex/groundmap.png")
	prop_mat = ShaderMaterial.new(); prop_mat.shader = load("res://shaders/prop.gdshader"); prop_mat.set_shader_parameter("groundmap", gm); prop_mat.set_shader_parameter("screen_tex", load("res://assets/tex/gantry.png")); prop_mat.set_shader_parameter("screen_tex", load("res://assets/tex/gantry.png"))
	var fol := ShaderMaterial.new(); fol.shader = load("res://shaders/foliage.gdshader"); fol.set_shader_parameter("tex", load("res://assets/tex/leaves.png")); fol.set_shader_parameter("bark", load("res://assets/tex/bark.jpg")); fol.set_shader_parameter("groundmap", gm)
	for t in TREES: _batch(t, data.inst.get(t, []), load("res://world/props/%s_0.res" % t), load("res://world/props/%s_1.res" % t), fol, 75.0, 1600.0, true)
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
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadow and lod == (1 if m1 else 0) else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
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
