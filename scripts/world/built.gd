class_name Built
extends Node3D
## What people put into the highlands: villages, farms, the bay bridge, fences, signs, power lines, wind turbines, lamps.
const P := "res://world/land/"
var mat: ShaderMaterial; var mat2: ShaderMaterial; var D: Dictionary; var rotors: Array[MeshInstance3D] = []; var t := 0.0; var near: Array = []; var beacons: Array = []; var land: Land; var _r := []
const RNG := {"near": 260.0, "mid": 620.0, "far": 6000.0}
func setup(l: Land) -> void:
	land = l; D = JSON.parse_string(FileAccess.get_file_as_string("res://data/land_built.json")); mat = WorldMats.sh("land_built", {"ha": Land.blk("h_a", false), "hn": Land.blk("h_n", true), "noise_tex": load("res://assets/tex/noise.png")})
	var hq: bool = int(Game.g("detail")) >= 2; mat2 = WorldMats.sh("land_house", {"va": Land.blk("v_a", not hq), "vn": Land.blk("v_n", not hq), "ua": Land.blk("u_a", false), "un": Land.blk("u_n", false), "noise_tex": load("res://assets/tex/noise.png")}) if FileAccess.file_exists(P + "v_a.blk") else mat
	var s: Node3D = (load(P + "built.scn") as PackedScene).instantiate(); add_child(s)
	for g in s.get_children(): for m: MeshInstance3D in g.get_children(): m.material_override = mat; m.visibility_range_end = RNG[String(g.name)] + 130.0; m.set_meta("vr", RNG[String(g.name)])
	var cells := {}
	for q in D.houses:
		if int(q[0]) >= 10: continue
		var k := Vector3i(int(q[0]), floori(q[1] / 200.0), floori(q[3] / 200.0)); if not cells.has(k): cells[k] = []
		cells[k].append(q)
	var body := StaticBody3D.new(); body.collision_layer = 2; body.collision_mask = 0; body.set_meta("surface", "wall"); add_child(body)
	for k in cells:
		var arr: Array = cells[k]; var c := Vector3((k.y + 0.5) * 200.0, float(arr[0][2]), (k.z + 0.5) * 200.0)
		for lod in 2:
			var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.mesh = load(P + "b_house%d_%d.res" % [k.x, lod]); mm.instance_count = arr.size()
			for i in arr.size(): mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, float(arr[i][4])), Vector3(arr[i][1], arr[i][2], arr[i][3]) - c))
			var mi := MultiMeshInstance3D.new(); mi.multimesh = mm; mi.position = c; mi.material_override = mat; mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; mi.set_meta("lod", lod); mi.set_meta("k", k.x); add_child(mi); near.append(mi)
	var tri := {}
	for q in D.houses:
		if int(q[0]) >= 10:      # the walls themselves are solid, yards stay open
			var hk := int(q[0])
			if not ResourceLoader.exists(P + "b_house%d_0.res" % hk): continue
			if not tri.has(hk): tri[hk] = [(load(P + "b_house%d_1.res" % hk) as Mesh).create_trimesh_shape(), load(P + "b_house%d_0.res" % hk), load(P + "b_house%d_1.res" % hk)]
			var ct := CollisionShape3D.new(); ct.shape = tri[hk][0]; body.add_child(ct); ct.transform = Transform3D(Basis(Vector3.UP, float(q[4])), Vector3(q[1], q[2], q[3]))
			for lod in 2:
				var mi := MeshInstance3D.new(); mi.mesh = tri[hk][1 + lod]; mi.transform = ct.transform; mi.material_override = mat2; mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if lod == 0 else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; mi.set_meta("lod", lod); mi.set_meta("k", hk); add_child(mi); near.append(mi)
			continue
		var z: Array = D.size[int(q[0])]; var cs := CollisionShape3D.new(); var bx := BoxShape3D.new(); bx.size = Vector3(z[0] + 0.2, 9.0, z[1] + 0.2); cs.shape = bx; body.add_child(cs); cs.transform = Transform3D(Basis(Vector3.UP, float(q[4])), Vector3(q[1], q[2] + 2.5, q[3]))
	var cy := CylinderShape3D.new(); cy.radius = 0.11; cy.height = 5.0
	for L in [D.lamps, D.poles]: for q in L: var cs := CollisionShape3D.new(); cs.shape = cy; body.add_child(cs); cs.position = Vector3(q[0], q[1] + 2.3, q[2])
	var lm := MultiMesh.new(); lm.transform_format = MultiMesh.TRANSFORM_3D; lm.mesh = load(P + "b_lamp.res"); lm.instance_count = D.lamps.size(); land.props.data.lamps = []
	for i in D.lamps.size(): var q: Array = D.lamps[i]; var b := Basis(Vector3.UP, float(q[3])); lm.set_instance_transform(i, Transform3D(b, Vector3(q[0], q[1], q[2]))); var h := Vector3(q[0], q[1] + 5.05, q[2]) + b.z * 1.4; land.props.data.lamps.append([h.x, h.y, h.z])
	var li := MultiMeshInstance3D.new(); li.multimesh = lm; li.material_override = mat; li.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(li)
	var nm: Mesh = load(P + "b_nacelle.res"); var rm: Mesh = load(P + "b_rotor.res"); var rng := RandomNumberGenerator.new(); rng.seed = 4
	for q in D.turbines:
		var n := MeshInstance3D.new(); n.mesh = nm; n.material_override = mat; n.position = Vector3(q[0], q[1], q[2]); n.rotation.y = 2.35 + rng.randf_range(-0.15, 0.15); add_child(n); var r := MeshInstance3D.new(); r.mesh = rm; r.material_override = mat; r.position.z = 2.6; n.add_child(r); r.set_meta("w", rng.randf_range(0.95, 1.25)); r.set_meta("a", rng.randf() * TAU); rotors.append(r); beacons.append(Vector3(q[0], q[1] + 2.2, q[2]))
	for n in rotors: n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; n.get_parent().cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for q in D.beacons: beacons.append(Vector3(q[0], q[1], q[2]))
	# red aircraft warning lights
	var bm := MultiMesh.new(); bm.transform_format = MultiMesh.TRANSFORM_3D; var sp := SphereMesh.new(); sp.radius = 0.35; sp.height = 0.7; sp.radial_segments = 8; sp.rings = 4; bm.mesh = sp; bm.instance_count = beacons.size(); for i in beacons.size(): bm.set_instance_transform(i, Transform3D(Basis(), beacons[i]))
	var bi := MultiMeshInstance3D.new(); bi.multimesh = bm; var em := StandardMaterial3D.new(); em.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; em.albedo_color = Color(0.3, 0.02, 0.01); bi.material_override = em; bi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(bi); _r = [em]
func quality(d: int) -> void:
	var a: float = [60.0, 85.0, 140.0, 240.0][d]; var k: float = [0.75, 1.0, 1.35, 1.8][d]
	for mi in near:
		if int(mi.get_meta("k")) >= 10:
			var e: float = [60.0, 85.0, 125.0, 190.0][d] * (1.5 if int(mi.get_meta("k")) == 17 else 1.0)
			if int(mi.get_meta("lod")) == 0: mi.visibility_range_end = e
			else: mi.visibility_range_begin = e; mi.visibility_range_end = 3200.0 * k
		elif int(mi.get_meta("lod")) == 0: mi.visibility_range_end = a + 110.0
		else: mi.visibility_range_begin = a + 110.0; mi.visibility_range_end = 2600.0 * k
	for g in get_child(0).get_children(): for m: MeshInstance3D in g.get_children(): m.visibility_range_end = float(m.get_meta("vr")) * k + 130.0
func tick(dt: float, night: float) -> void:
	t += dt
	for r in rotors: r.rotation.z = -t * float(r.get_meta("w")) - float(r.get_meta("a"))
	var on := 1.0 if fmod(t, 1.6) < 0.8 else 0.0; (_r[0] as StandardMaterial3D).albedo_color = Color(0.28, 0.02, 0.012).lerp(Color(9.0, 0.25, 0.12), on * clampf(night + 0.12, 0.0, 1.0))
