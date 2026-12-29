class_name Props
extends Node3D
## Street furniture, trees, signals, cables, lamps and parked cars. Everything is batched per cell with distance fade.
const TREES := ["treeA", "treeB", "treeC", "palm", "pine"]
const CROWN2 := {"treeA": Vector3(7.10, 3.22, 4.22), "treeB": Vector3(7.34, 3.46, 3.96)}; const NEW := {"treeA": "linden", "treeB": "acer"}; const NEWT := {"treeA": "tH", "treeB": "tG"}      # finer trees, not part of the public source
const WOOD := {"treeA": ["maple", 0.72], "treeB": ["birch", 0.76], "pine": ["pine", 0.70]}      # fully modelled trees, every tuft photographed
const CROWN := {"treeA": Vector3(5.3, 3.2, 3.1), "treeB": Vector3(5.9, 3.35, 3.55), "treeC": Vector3(6.5, 4.8, 3.85), "palm": Vector3(9.5, 3.2, 2.5), "pine": Vector3(8.5, 2.3, 4.0)}   # centre height, radius, half height
const BARKT := {"treeA": "tA", "treeB": "tB", "treeC": "tC", "pine": "tF", "palm": "palm"}
const CODE := ["lamp1", "lamp2", "lamp3", "tl_arm", "tl_pole", "grate", "spire", "cable"]
const SCAN := ["bench", "hydrant", "ubox1", "ubox2", "bin", "planter", "cafe"]
const CELL := 220.0
const PALETTE := [Color(0.80, 0.80, 0.79), Color(0.045, 0.045, 0.05), Color(0.30, 0.31, 0.33), Color(0.52, 0.53, 0.55), Color(0.34, 0.02, 0.02), Color(0.03, 0.07, 0.19), Color(0.13, 0.17, 0.20), Color(0.36, 0.31, 0.24), Color(0.05, 0.13, 0.09), Color(0.62, 0.60, 0.54), Color(0.02, 0.17, 0.30), Color(0.48, 0.20, 0.03)]
## lamps of the traffic cars: half distance, height, half width, half height; front then back
const LAMPS := {"sedan10": [0.59, 0.66, 0.13, 0.08, 0.55, 0.84, 0.12, 0.12], "hatch": [0.58, 0.71, 0.19, 0.09, 0.6, 0.86, 0.11, 0.13], "suv": [0.57, 0.775, 0.11, 0.06, 0.62, 1.0, 0.06, 0.17], "compact95": [0.53, 0.63, 0.15, 0.05, 0.57, 1.09, 0.05, 0.14], "sedan80": [0.58, 0.7, 0.17, 0.06, 0.655, 0.675, 0.11, 0.06], "taxi": [0.675, 0.93, 0.16, 0.085, 0.79, 0.82, 0.05, 0.13], "police": [0.57, 0.66, 0.17, 0.07, 0.75, 0.675, 0.11, 0.07], "boxtruck": [0.92, 0.74, 0.1, 0.09, 0.815, 0.65, 0.16, 0.04], "boxpickup": [0.52, 0.85, 0.14, 0.065, 0.75, 0.55, 0.14, 0.045], "pickup": [0.56, 0.84, 0.09, 0.07, 0.71, 0.82, 0.035, 0.12], "sedan83": [0.57, 0.625, 0.14, 0.05, 0.575, 0.625, 0.18, 0.045], "bus": [0.79, 0.84, 0.17, 0.08, 0.85, 1.19, 0.08, 0.13], "suvhd": [0.66, 0.96, 0.12, 0.05, 0.66, 1.03, 0.17, 0.055], "van": [0.72, 1.125, 0.13, 0.06, 0.825, 1.07, 0.06, 0.1], "wagon": [0.59, 0.7, 0.13, 0.065, 0.67, 0.7, 0.06, 0.09], "sedan86": [0.6, 0.675, 0.12, 0.06, 0.57, 0.73, 0.2, 0.05], "ambulance": [0.67, 1.02, 0.12, 0.06, 0.78, 0.95, 0.07, 0.085], "pickup2": [0.52, 0.825, 0.13, 0.07, 0.73, 0.84, 0.05, 0.12]}
static var tmeta := {}
static var tmesh := {}
static var tmat := {}; static var car_lod := 1.0; static var tfar := {}; static var car_far := 60.0
var data := {}
var prop_mat: ShaderMaterial
var parked: Array[MeshInstance3D] = []
var lod_scale := 1.0

static func traffic_types() -> Array: return ["sedan10", "hatch", "suv", "compact95", "sedan80", "taxi", "police", "boxtruck", "boxpickup", "pickup", "sedan83", "bus", "suvhd", "van", "wagon", "sedan86", "ambulance", "pickup2"]
static func load_traffic(id: String) -> void:
	if tmesh.has(id): return
	var meta: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/traffic/%s.json" % id)); tmeta[id] = meta
	var s: Node = load("res://assets/cars/traffic/%s.glb" % id).instantiate(); var mi: MeshInstance3D = s.find_children("*", "MeshInstance3D", true, false)[0]; tmesh[id] = mi.mesh; s.free()
	var fp := "res://assets/cars/traffic/%s_far.glb" % id
	if ResourceLoader.exists(fp): s = load(fp).instantiate(); tfar[id] = (s.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D).mesh; s.free()
	var m := ShaderMaterial.new(); m.shader = load("res://shaders/traffic.gdshader"); m.set_shader_parameter("a_tex", load("res://assets/cars/traffic/%s_a.png" % id)); m.set_shader_parameter("m_tex", load("res://assets/cars/traffic/%s_m.png" % id)); m.set_shader_parameter("groundmap", load("res://assets/tex/groundmap.png")); m.set_shader_parameter("plates", load("res://assets/tex/plates_t.png"))
	var wp := PackedVector3Array()
	for k in ["FL", "FR", "RL", "RR"]: var w: Array = meta.wheels[k]; wp.append(Vector3(w[0], w[2], -w[1]))
	m.set_shader_parameter("wheel_pos", wp); m.set_shader_parameter("radius", meta.radius); m.set_shader_parameter("zmm", Vector2(-meta.size[1] * 0.5, meta.size[1] * 0.5)); tmat[id] = m
	var lp: Array = LAMPS[id]; m.set_shader_parameter("lampf", Vector4(lp[0], lp[1], lp[2], lp[3])); m.set_shader_parameter("lampr", Vector4(lp[4], lp[5], lp[6], lp[7]))
	var sm := ShaderMaterial.new(); sm.shader = load("res://shaders/cshadow.gdshader"); sm.set_shader_parameter("occ", load("res://assets/cars/shadow/t_%s.png" % id)); sm.set_shader_parameter("box", Vector3(meta.size[0] * 0.48, meta.size[2], meta.size[1] * 0.49)); sm.render_priority = -1; tmat[id + "_s"] = sm
static func make_car(id: String, col: Color, blob := true) -> MeshInstance3D:
	load_traffic(id); var mi := MeshInstance3D.new(); mi.layers = 4; mi.mesh = tmesh[id]; mi.material_override = tmat[id]; mi.set_instance_shader_parameter("tint", col); mi.set_instance_shader_parameter("pl", randf()); mi.lod_bias = car_lod
	if tfar.has(id): var f := MeshInstance3D.new(); f.layers = 4; f.mesh = tfar[id]; f.material_override = tmat[id]; f.set_instance_shader_parameter("tint", col); f.name = "far"; mi.add_child(f)
	if blob:
		var b := MeshInstance3D.new(); var pm := PlaneMesh.new(); pm.size = Vector2(tmeta[id].size[0] + 1.4, tmeta[id].size[1] + 1.6); b.mesh = pm; b.material_override = tmat[id + "_s"]; b.position.y = 0.005; b.extra_cull_margin = 0.5; b.layers = 4; b.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; b.visibility_range_end = 90.0; mi.add_child(b)
	car_range(mi, 420.0); return mi
## the light version of a traffic car takes over in the distance
static func car_range(mi: MeshInstance3D, r: float) -> void:
	var f: MeshInstance3D = mi.get_node_or_null("far")
	if f: mi.visibility_range_end = minf(car_far, r); f.visibility_range_begin = car_far; f.visibility_range_end = r; f.visible = r > car_far
	else: mi.visibility_range_end = r
static func car_par(mi: MeshInstance3D, k: String, v: Variant) -> void:
	mi.set_instance_shader_parameter(k, v); var f: MeshInstance3D = mi.get_node_or_null("far"); if f: f.set_instance_shader_parameter(k, v)

## newer furniture, harbour and sky objects: one mesh, two maps each.  id: [view range, reacts to the waves]
const DECOR := {"busstop": [230.0, 0], "citylight": [150.0, 0], "phone": [80.0, 0], "escooter": [70.0, 0], "hotdog": [170.0, 0], "icecream": [140.0, 0], "parasol": [120.0, 0], "meter": [70.0, 0], "dumpster": [140.0, 0], "bikes": [85.0, 0], "urn": [110.0, 0], "clocklamp": [170.0, 0], "bollard": [75.0, 0], "keepright": [110.0, 0], "beach": [130.0, 0], "pier": [900.0, 0], "speedboat": [420.0, 1], "zefiro": [420.0, 1], "capecod": [420.0, 1], "fish1": [600.0, 1], "fish2": [420.0, 1], "sail1": [1400.0, 1], "sail2": [1400.0, 1], "yacht": [1800.0, 1], "lighthouse": [4000.0, 0]}
const DRAFT := {"yacht": -2.1, "speedboat": -0.75, "zefiro": -0.85, "capecod": -0.95, "fish1": -1.7, "fish2": -1.5, "sail1": -2.3, "sail2": -1.9}   # hull below the water line
static func decor_mat(id: String, bob := 0.0) -> ShaderMaterial:
	var m := ShaderMaterial.new(); m.shader = load("res://shaders/decor.gdshader"); m.set_shader_parameter("a_tex", load("res://assets/decor/%s_a.png" % id)); m.set_shader_parameter("s_tex", load("res://assets/decor/%s_s.png" % id)); m.set_shader_parameter("bob", bob); return m
static func decor_mesh(id: String, bob := 0.0) -> Mesh:
	var s: Node = load("res://assets/decor/%s.glb" % id).instantiate(); var me: Mesh = (s.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D).mesh; s.free()
	for i in me.get_surface_count(): me.surface_set_material(i, decor_mat(id, bob))
	return me
func _decor() -> void:
	var D: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/decor.json")); if D.has("beach"): D.beach.append_array(JSON.parse_string(FileAccess.get_file_as_string("res://data/wild.json")).beach)
	for id in DECOR:
		if not D.has(id): continue
		data.inst[id] = D[id]; var o: Array = DECOR[id]; var me := decor_mesh(id, float(o[1])); var cs := 64.0 if o[0] < 300.0 else 400.0; var cells := {}
		for q in D[id]:
			var k := Vector2i(floori(q[0] / cs), floori(q[2] / cs))
			if not cells.has(k): cells[k] = []
			cells[k].append(q)
		for k in cells:
			var arr: Array = cells[k]; var c := Vector3((k.x + 0.5) * cs, arr[0][1], (k.y + 0.5) * cs); var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.mesh = me; mm.instance_count = arr.size()
			for i in arr.size(): var q: Array = arr[i]; mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, q[3]).scaled(Vector3.ONE * q[4]), Vector3(q[0], q[1] + DRAFT.get(id, 0.0), q[2]) - c))
			var mi := MultiMeshInstance3D.new(); mi.multimesh = mm; mi.name = "%s_%d_%d_d" % [id, k.x, k.y]; mi.position = c; mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; mi.set_meta("dr", o[0]); mi.visibility_range_end = o[0] + cs * 0.6; add_child(mi)
	# blue "keep right" discs on the island beacons
	if D.has("keepright"):
		var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for sd in [1.0, -1.0]:
			for i in 24:
				var a0 := i * TAU / 24.0; var a1 := (i + 1) * TAU / 24.0
				for v in [Vector2.ZERO, Vector2.from_angle(a1), Vector2.from_angle(a0)]: st.set_normal(Vector3(0, 0, sd)); st.set_uv(Vector2(v.x, -v.y) * 0.5 + Vector2(0.5, 0.5)); st.add_vertex(Vector3(v.x * 0.225 * sd, 1.482 + v.y * 0.225, 0.166 * sd))
		st.generate_tangents(); var km := MultiMesh.new(); km.transform_format = MultiMesh.TRANSFORM_3D; km.mesh = st.commit(); km.instance_count = D.keepright.size()
		for i in D.keepright.size(): var q: Array = D.keepright[i]; km.set_instance_transform(i, Transform3D(Basis(Vector3.UP, q[3]).scaled(Vector3.ONE * q[4]), Vector3(q[0], q[1], q[2])))
		var kmat := ShaderMaterial.new(); kmat.shader = load("res://shaders/decor.gdshader"); kmat.set_shader_parameter("a_tex", load("res://assets/decor/keepface.png")); kmat.set_shader_parameter("s_tex", load("res://assets/decor/flat_s.png")); var ki := MultiMeshInstance3D.new(); ki.multimesh = km; ki.name = "keepface"; ki.material_override = kmat; ki.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(ki)
	# posters behind glass, lit from inside after dark
	var qm := QuadMesh.new(); qm.size = Vector2.ONE; var L := [[], [], []]; var n := 0
	for id in ["busstop", "citylight"]:
		for q in D.get(id, []):
			var x := Transform3D(Basis(Vector3.UP, q[3]), Vector3(q[0], q[1], q[2]))
			for a in ([[Vector3(1.945, 1.27, 0.0), PI * 0.5, Vector2(1.10, 1.62)], [Vector3(1.855, 1.27, 0.0), -PI * 0.5, Vector2(1.10, 1.62)]] if id == "busstop" else [[Vector3(-0.041, 1.30, 0.157), 0.0, Vector2(0.84, 1.28)], [Vector3(-0.041, 1.30, -0.157), PI, Vector2(0.84, 1.28)]]):
				L[n % 3].append(x * Transform3D(Basis(Vector3.UP, a[1]).scaled_local(Vector3(a[2].x, a[2].y, 1.0)), a[0])); n += 1
	for i in 3:
		var m := ShaderMaterial.new(); m.shader = load("res://shaders/decor.gdshader"); m.set_shader_parameter("a_tex", load("res://assets/decor/ad%d.png" % i)); m.set_shader_parameter("glow", 0.9); var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.mesh = qm; mm.instance_count = L[i].size()
		for j in L[i].size(): mm.set_instance_transform(j, L[i][j])
		var mi := MultiMeshInstance3D.new(); mi.multimesh = mm; mi.name = "ad_%d" % i; mi.material_override = m; mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(mi)

## what hangs and stands inside the mountain: fans, trays, signals, emergency stations
func _tunnel() -> void:
	prop_mat.set_shader_parameter("tun_tex", load("res://assets/tex/tunnel.png")); var P: Array = JSON.parse_string(FileAccess.get_file_as_string("res://data/tunnel.json"))
	for i in P.size():
		var mi := MeshInstance3D.new(); mi.mesh = load("res://world/props/tunkit%d_0.res" % i); mi.material_override = prop_mat; mi.position = Vector3(P[i][0], P[i][1], P[i][2]); mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; mi.visibility_range_end = 330.0; mi.name = "tunkit%d" % i; add_child(mi)
## only what a race puts on the road (used by the highlands, which have no street furniture of their own)
func setup_mat() -> void:
	data = {"inst": {}, "lamps": [], "cars": [], "water": []}; prop_mat = ShaderMaterial.new(); prop_mat.shader = load("res://shaders/prop.gdshader"); prop_mat.set_shader_parameter("groundmap", load("res://assets/tex/groundmap.png")); prop_mat.set_shader_parameter("screen_tex", load("res://assets/tex/gantry.png"))
func build(city: Node3D) -> void:
	data = JSON.parse_string(FileAccess.get_file_as_string("res://data/instances.json")); _decor()
	var gm: Texture2D = load("res://assets/tex/groundmap.png")
	prop_mat = ShaderMaterial.new(); prop_mat.shader = load("res://shaders/prop.gdshader"); prop_mat.set_shader_parameter("groundmap", gm); prop_mat.set_shader_parameter("screen_tex", load("res://assets/tex/gantry.png")); prop_mat.set_shader_parameter("screen_tex", load("res://assets/tex/gantry.png"))
	var fol := ShaderMaterial.new(); fol.shader = load("res://shaders/foliage.gdshader"); fol.set_shader_parameter("tex", load("res://assets/tex/tC.png")); fol.set_shader_parameter("ntex", load("res://assets/tex/tC_d.png")); fol.set_shader_parameter("bark", load("res://assets/tex/tC_bark.jpg")); fol.set_shader_parameter("groundmap", gm)
	var fine := ResourceLoader.exists("res://world/props/linden_0.res"); var real := fine and ResourceLoader.exists("res://assets/tex/trees_far3.png"); var wj: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/wood.json")) if real else {}; var fn := "res://assets/tex/trees_far%s" % ("3" if real else "2" if fine else "")
	var ff := fol.duplicate(); ff.set_shader_parameter("tex", load(fn + ".png")); ff.set_shader_parameter("ntex", load(fn + "_d.png"))
	ff.set_shader_parameter("near_cut", 115.0)
	var wild: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/wild.json")); data.inst.palm.append_array(wild.palm); data.inst.treeC.append_array(wild.bush); _tufts(wild.tuft)
	for t in TREES:
		var nw: bool = fine and NEW.has(t); var fa := fol.duplicate(); var fb := ff.duplicate(); var cr: Vector3 = CROWN2[t] if nw else CROWN[t]; fa.set_shader_parameter("crown", cr); fb.set_shader_parameter("crown", cr); var tn: String = NEWT[t] if nw else BARKT[t]; var mn: String = NEW[t] if nw else t
		fa.set_shader_parameter("tex", load("res://assets/tex/%s.png" % tn)); fa.set_shader_parameter("ntex", load("res://assets/tex/%s_d.png" % tn)); fa.set_shader_parameter("bark", load("res://assets/tex/%s_bark.jpg" % tn)); fa.set_shader_parameter("mip_bias", -0.55 if t == "palm" else -0.4); fa.set_shader_parameter("bark_tri", 1.0 if t in ["treeA", "treeB"] else 0.0)
		var vy: float = 0.35 if t == "palm" else 0.6; fa.set_shader_parameter("vary", vy); fb.set_shader_parameter("vary", vy); var st: float = 0.78 if t in ["treeA", "treeB"] else 0.92; fa.set_shader_parameter("sat", st); fb.set_shader_parameter("sat", st); if t in ["treeA", "treeB"]: fa.set_shader_parameter("tint", Color(1.0, 0.95, 0.82)); fb.set_shader_parameter("tint", Color(1.0, 0.95, 0.82))
		if real and WOOD.has(t):
			var wn: String = WOOD[t][0]; var tn3: Array = Flora.TONE[wn]; var c3: Color = tn3[0]; var wm := ShaderMaterial.new(); wm.shader = load("res://shaders/wood.gdshader"); var cw := Vector3(wj.crown[wn][0], wj.crown[wn][1], wj.crown[wn][2]); wm.set_shader_parameter("tex", load("res://assets/tex/w_%s.png" % wn)); wm.set_shader_parameter("ntex", load("res://assets/tex/w_%s_d.png" % wn)); wm.set_shader_parameter("bark", load("res://assets/tex/w_%s_bark.jpg" % wn)); wm.set_shader_parameter("noise_tex", load("res://assets/tex/noise.png")); wm.set_shader_parameter("tint", Vector3(c3.r, c3.g, c3.b)); wm.set_shader_parameter("sat", c3.a); wm.set_shader_parameter("bscale", tn3[2]); wm.set_shader_parameter("thin", tn3[3]); wm.set_shader_parameter("top", cw.x + cw.z)
			fb.set_shader_parameter("crown", cw); fb.set_shader_parameter("sat", c3.a); fb.set_shader_parameter("tint", Color(1, 1, 1)); var a2: Array = (load("res://world/props/%s_2.res" % mn) as Mesh).surface_get_arrays(0); var V2: PackedVector3Array = a2[Mesh.ARRAY_VERTEX]; var W2: PackedVector2Array = a2[Mesh.ARRAY_TEX_UV2]; var ym := 0.01
			for v in V2: ym = maxf(ym, v.y)
			for i in V2.size(): V2[i].y *= float(wj.far[wn][1]) / ym; W2[i].x = signf(W2[i].x) * float(wj.far[wn][0])
			a2[Mesh.ARRAY_VERTEX] = V2; a2[Mesh.ARRAY_TEX_UV2] = W2; var fm2 := ArrayMesh.new(); fm2.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a2); var L3: Array = data.inst.get(t, [])
			for q in L3: if q.size() > 4: q[4] = float(q[4]) * float(WOOD[t][1])
			_forest(t, L3, [load("res://world/land/w_%s_0.res" % wn), load("res://world/land/w_%s_1.res" % wn), fm2], [wm, wm, fb])
			if wild.far.has(t):
				for q in wild.far[t]: if q.size() > 4: q[4] = float(q[4]) * float(WOOD[t][1])
				_woods(t, wild.far[t], fm2, fb)
			continue
		_forest(t, data.inst.get(t, []), [load("res://world/props/%s_0.res" % mn), load("res://world/props/%s_1.res" % mn), load("res://world/props/%s_2.res" % mn)], [fa, fa, fb])
		if wild.far.has(t): _woods(t, wild.far[t], load("res://world/props/%s_2.res" % mn), fb)
	for t in CODE:
		if t == "cable": _cables(data.inst.get(t, [])); continue
		_batch(t, data.inst.get(t, []), load("res://world/props/%s_0.res" % t), load("res://world/props/%s_1.res" % t), prop_mat, 60.0, {"grate": 70.0, "spire": 3000.0, "lamp1": 420.0, "lamp2": 700.0, "tl_arm": 330.0}.get(t, 260.0), t != "grate")
	_tunnel()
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
		var mi := make_car(c[0], PALETTE[int(c[6])]); mi.position = Vector3(c[1], c[2], c[3]); mi.rotation = Vector3(asin(clampf(-c[5] * 0.5 * 0.0, -0.2, 0.2)), c[4], 0); car_range(mi, 210.0); mi.rotate_object_local(Vector3.RIGHT, atan(c[5])); add_child(mi); parked.append(mi)

## woods on the hills: never seen from close by, so every tree is a single picture that turns towards the viewer
func _woods(nm: String, L: Array, src: Mesh, mat: Material) -> void:
	var a := src.surface_get_arrays(0); var V: PackedVector3Array = a[Mesh.ARRAY_VERTEX]; var U2: PackedVector2Array = a[Mesh.ARRAY_TEX_UV2]; var I: PackedInt32Array = a[Mesh.ARRAY_INDEX]; var J := PackedInt32Array(); var mp := {}; var keep := []
	for i in range(0, I.size(), 3):
		if U2[I[i]].y > 0.5: continue
		for k in 3:
			var v := I[i + k]
			if not mp.has(v): mp[v] = keep.size(); keep.append(v)
			J.append(mp[v])
	var b := []; b.resize(Mesh.ARRAY_MAX); b[Mesh.ARRAY_INDEX] = J
	for q in [Mesh.ARRAY_VERTEX, Mesh.ARRAY_NORMAL, Mesh.ARRAY_TEX_UV, Mesh.ARRAY_TEX_UV2, Mesh.ARRAY_COLOR]:
		if a[q] == null: continue
		var o = a[q].duplicate(); o.resize(keep.size())
		for i in keep.size(): o[i] = a[q][keep[i]]
		b[q] = o
	var me := ArrayMesh.new(); me.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, b); var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_custom_data = true; mm.mesh = me; mm.instance_count = L.size()
	for i in L.size(): var q: Array = L[i]; mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, q[3]).scaled(Vector3.ONE * q[4]), Vector3(q[0], q[1], q[2]))); mm.set_instance_custom_data(i, Color(1e5, 0, 0, 1))
	var mi := MultiMeshInstance3D.new(); mi.multimesh = mm; mi.name = nm + "_woods_0_2"; mi.material_override = mat; mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; mi.set_meta("sun", false); add_child(mi)
## marram grass on the dunes
func _tufts(L: Array) -> void:
	var me := Grass.blade_mesh(15, 0.42, 0.30, 0.95, 0.012); var m := ShaderMaterial.new(); m.shader = load("res://shaders/tuft.gdshader"); var cells := {}
	for q in L:
		var k := Vector2i(floori(q[0] / 40.0), floori(q[2] / 40.0))
		if not cells.has(k): cells[k] = []
		cells[k].append(q)
	for k in cells:
		var arr: Array = cells[k]; var c := Vector3((k.x + 0.5) * 40.0, arr[0][1], (k.y + 0.5) * 40.0); var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.mesh = me; mm.instance_count = arr.size()
		for i in arr.size(): var q: Array = arr[i]; mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, q[3]).scaled(Vector3.ONE * q[4]), Vector3(q[0], q[1], q[2]) - c))
		var mi := MultiMeshInstance3D.new(); mi.multimesh = mm; mi.name = "tuft_%d_%d" % [k.x, k.y]; mi.position = c; mi.material_override = m; mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; mi.visibility_range_end = 95.0; add_child(mi)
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
	var r: Array = [[34.0, 100.0], [58.0, 155.0], [105.0, 250.0], [190.0, 460.0]][d]
	for mi in forest[0]: mi.visibility_range_end = r[0]
	for mi in forest[1]: mi.visibility_range_begin = r[0]; mi.visibility_range_end = r[1]
	for mi in forest[2]: (mi.material_override as ShaderMaterial).set_shader_parameter("near_cut", r[1] - 3.0)
const MIRRORED := ["tl_arm", "tl_pole", "lamp1", "lamp2", "lamp3", "chevron", "gantry", "nitro", "ramp"]   # seen upside down in wet streets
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
			if nm in MIRRORED: mi.layers |= RoadMirror.PROPS
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			if shadow: mi.set_meta("sh", lod)
			if m1:
				if lod == 0: mi.visibility_range_end = d0 + CELL * 0.6
				else: mi.visibility_range_begin = d0 + CELL * 0.6; mi.visibility_range_end = d1 + CELL * 0.7
			else: mi.visibility_range_end = d1 + CELL * 0.6
			add_child(mi)

func _cables(L: Array) -> void:
	var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_custom_data = true; mm.mesh = load("res://world/props/cable_0.res"); mm.instance_count = L.size()
	for i in L.size():
		var a := Vector3(L[i][0], L[i][1], L[i][2]); var b := Vector3(L[i][3], L[i][4], L[i][5]); var y := b - a; var x := y.cross(Vector3.FORWARD).normalized(); mm.set_instance_transform(i, Transform3D(Basis(x, y, x.cross(y).normalized()), a)); mm.set_instance_custom_data(i, Color(0, 0, 7, 0))
	var mi := MultiMeshInstance3D.new(); mi.multimesh = mm; mi.material_override = prop_mat; mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(mi)
