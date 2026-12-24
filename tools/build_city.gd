extends SceneTree
# Turns the generated city buffers into engine meshes, collision shapes and a packed scene.
var f: FileAccess
func own(n: Node, r: Node) -> void:
	for c in n.get_children():
		c.owner = r; own(c, r)
func _init() -> void:
	var man: Array = JSON.parse_string(FileAccess.get_file_as_string("res://build_src/city.json"))
	f = FileAccess.open("res://build_src/city.bin", FileAccess.READ)
	var root := Node3D.new(); root.name = "City"
	var groups := {}
	var cols := {}
	for e in man:
		f.seek(int(e.off)); var nv := int(e.nv)
		if e.kind in ["COLW", "COLG", "COLB"]:
			cols[e.kind] = f.get_buffer(nv * 12).to_vector3_array(); continue
		var a := []; a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX] = f.get_buffer(nv * 12).to_vector3_array()
		a[Mesh.ARRAY_NORMAL] = f.get_buffer(nv * 12).to_vector3_array()
		a[Mesh.ARRAY_TEX_UV] = f.get_buffer(nv * 8).to_vector2_array()
		a[Mesh.ARRAY_TEX_UV2] = f.get_buffer(nv * 8).to_vector2_array()
		a[Mesh.ARRAY_COLOR] = f.get_buffer(nv * 16).to_color_array()
		a[Mesh.ARRAY_INDEX] = f.get_buffer(int(e.ni) * 4).to_int32_array()
		if e.kind == "shadow":
			var s := []; s.resize(Mesh.ARRAY_MAX); s[Mesh.ARRAY_VERTEX] = a[Mesh.ARRAY_VERTEX]; s[Mesh.ARRAY_INDEX] = a[Mesh.ARRAY_INDEX]
			var fc := PackedVector3Array(); fc.resize(a[Mesh.ARRAY_INDEX].size()); var k := 0
			for i in a[Mesh.ARRAY_INDEX]: fc[k] = a[Mesh.ARRAY_VERTEX][i]; k += 1
			if not cols.has("BLD"): cols["BLD"] = {}
			cols["BLD"][Vector2i(int(e.cx), int(e.cz))] = fc
			a = s
		if e.kind == "road":
			var fc := PackedVector3Array(); fc.resize(a[Mesh.ARRAY_INDEX].size()); var k := 0
			for i in a[Mesh.ARRAY_INDEX]: fc[k] = a[Mesh.ARRAY_VERTEX][i]; k += 1
			if not cols.has("ROAD"): cols["ROAD"] = PackedVector3Array()
			cols["ROAD"].append_array(fc)
		var m := ArrayMesh.new()
		if e.kind == "terrain":
			var im := ImporterMesh.new(); im.add_surface(Mesh.PRIMITIVE_TRIANGLES, a); im.generate_lods(25.0, 60.0, []); m = im.get_mesh()
		else:
			m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, Mesh.ARRAY_FLAG_COMPRESS_ATTRIBUTES if e.kind != "shadow" else 0)
		if not groups.has(e.kind):
			var g := Node3D.new(); g.name = e.kind; root.add_child(g); groups[e.kind] = g
		var mi := MeshInstance3D.new(); mi.mesh = m; mi.name = "%s_%d_%d" % [e.kind, e.cx, e.cz]; groups[e.kind].add_child(mi)
	# collisions
	var body := func(nm: String, faces: PackedVector3Array, layer: int, surf: String) -> void:
		var b := StaticBody3D.new(); b.name = nm; b.collision_layer = layer; b.collision_mask = 0; b.set_meta("surface", surf); root.add_child(b)
		var sh := ConcavePolygonShape3D.new(); sh.backface_collision = nm == "ColBarrier"; sh.set_faces(faces); var cs := CollisionShape3D.new(); cs.shape = sh; b.add_child(cs)
	body.call("ColRoad", cols["ROAD"], 1, "road"); body.call("ColWalk", cols["COLW"], 1, "walk"); body.call("ColGround", cols["COLG"], 1 | 16, "grass"); body.call("ColBarrier", cols["COLB"], 2, "wall")
	for k in cols["BLD"]: body.call("ColBld_%d_%d" % [k.x, k.y], cols["BLD"][k], 2, "wall")
	own(root, root)
	var ps := PackedScene.new(); print("pack ", ps.pack(root)); print("save ", ResourceSaver.save(ps, "res://world/city.scn", ResourceSaver.FLAG_COMPRESS))
	quit()
