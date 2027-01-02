class_name RockSkin
extends Node3D
## The walls beside the canyon roads: real beds, joints and blocks, 64 m at a time. The block that comes from the disk goes to the graphics card as it is.
class C: 
	var i := 0; var st := 0; var mesh: RID; var it: RID; var task := -1; var raw: PackedByteArray; var lo: Vector3; var sz: Vector3; var e: Array; var d := 0.0; var fc: PackedVector3Array; var bd: RID; var sh: RID; var used := 0; var ft := -1
var cs: Array[C] = []; var mat: ShaderMaterial; var r := 420.0; var _lp := Vector3(1e9, 0, 0); var _t := 0; var _busy: Array[C] = []; var _grid := {}; var _s := 0; var _bod: Array[C] = []
func setup(land: Land, m: ShaderMaterial) -> void:
	mat = m; var fn := "res://data/%s_skin.json" % Land.KEY
	if not FileAccess.file_exists(fn) or not FileAccess.file_exists(Land.DIR + "skin_0.bin"): return
	for e in JSON.parse_string(FileAccess.get_file_as_string(fn)).c:
		var c := C.new(); c.e = e; c.i = int(e[0]); c.lo = Vector3(e[11], e[12], e[13]); c.sz = Vector3(e[14], e[15], e[16]); cs.append(c); _grid[Vector2i(c.i % 128, c.i / 128)] = c
func quality(d: int) -> void: r = [240.0, 340.0, 480.0, 700.0][d]; mat.set_shader_parameter("skin_r", r)
func _read(c: C) -> void:
	var f := FileAccess.open(Land.DIR + "skin_%d.bin" % int(c.e[1]), FileAccess.READ); f.seek(int(c.e[2])); c.raw = f.get_buffer(int(c.e[3])).decompress(int(c.e[4]), FileAccess.COMPRESSION_ZSTD)
func _faces(c: C) -> void:
	var f := FileAccess.open(Land.DIR + "skin_%d.bin" % int(c.e[1]), FileAccess.READ); f.seek(int(c.e[2]) + int(c.e[3])); c.fc = f.get_buffer(int(c.e[9])).decompress(int(c.e[10]), FileAccess.COMPRESSION_ZSTD).to_vector3_array()
func _up(c: C) -> void:
	var RS := RenderingServer; var nv := int(c.e[5]); var a := nv * 8; var b := a * 2; var L := []; var o := b
	for k in 3: var n := int(c.e[6 + k]) * 2; L.append(c.raw.slice(o, o + n)); o += n
	var fm := RS.ARRAY_FORMAT_VERTEX | RS.ARRAY_FORMAT_COLOR | RS.ARRAY_FORMAT_CUSTOM0 | RS.ARRAY_FORMAT_INDEX | (RS.ARRAY_CUSTOM_RGBA8_UNORM << RS.ARRAY_FORMAT_CUSTOM0_SHIFT) | RS.ARRAY_FLAG_COMPRESS_ATTRIBUTES | RS.ARRAY_FLAG_FORMAT_CURRENT_VERSION
	var s := {"primitive": RS.PRIMITIVE_TRIANGLES, "format": fm, "vertex_data": c.raw.slice(0, a), "attribute_data": c.raw.slice(a, b), "vertex_count": nv, "index_data": L[0], "index_count": int(c.e[6]), "aabb": AABB(c.lo, c.sz), "uv_scale": Vector4(), "lods": []}
	if L[1].size() > 8 and L[1].size() < L[0].size(): s.lods.append({"edge_length": 0.20, "index_data": L[1]})
	if L[2].size() > 8 and L[2].size() < L[1].size(): s.lods.append({"edge_length": 0.65, "index_data": L[2]})
	c.mesh = RS.mesh_create(); RS.mesh_add_surface(c.mesh, s); c.it = RS.instance_create2(c.mesh, get_world_3d().scenario); RS.instance_geometry_set_material_override(c.it, mat.get_rid()); RS.instance_geometry_set_cast_shadows_setting(c.it, RS.SHADOW_CASTING_SETTING_OFF); RS.instance_set_visible(c.it, is_visible_in_tree()); c.raw = PackedByteArray(); c.st = 2
func _drop(c: C) -> void: RenderingServer.free_rid(c.it); RenderingServer.free_rid(c.mesh); c.it = RID(); c.mesh = RID(); c.st = 0
func tick(p: Vector3, all := false) -> void:
	if cs.is_empty(): return
	if p.distance_squared_to(_lp) > 150.0 * 150.0: all = true      # the picture jumped somewhere else
	_lp = p
	var up := 0
	for q in range(_busy.size() - 1, -1, -1):
		var c := _busy[q]
		if not all and (up >= 2 or not WorkerThreadPool.is_task_completed(c.task)): continue
		WorkerThreadPool.wait_for_task_completion(c.task); _busy.remove_at(q); _up(c); up += 1
	_t += 1
	if not all and _t % 9 != 0: return
	var want: Array[C] = []
	for c in cs:
		c.d = Vector2(maxf(maxf(c.lo.x - p.x, p.x - c.lo.x - c.sz.x), 0.0), maxf(maxf(c.lo.z - p.z, p.z - c.lo.z - c.sz.z), 0.0)).length()
		if c.st == 0 and c.d < r * 1.06: want.append(c)
		elif c.st == 2 and c.d > r * 1.35: _drop(c)
	if want.is_empty(): return
	want.sort_custom(func(a: C, b: C) -> bool: return a.d < b.d)
	for c in want:
		if not all and _busy.size() >= 6: break
		c.st = 1; c.task = WorkerThreadPool.add_task(_read.bind(c)); _busy.append(c)
	if all:
		for c in _busy: WorkerThreadPool.wait_for_task_completion(c.task); _up(c)
		_busy.clear()
## hard rock, only around those who drive
func solids(racers: Array) -> void:
	if cs.is_empty(): return
	_s += 1
	for q in range(_bod.size() - 1, -1, -1):
		var c := _bod[q]
		if c.ft >= 0:
			if not WorkerThreadPool.is_task_completed(c.ft): continue
			WorkerThreadPool.wait_for_task_completion(c.ft); c.ft = -1; var ps := PhysicsServer3D; c.sh = ps.concave_polygon_shape_create(); ps.shape_set_data(c.sh, {"faces": c.fc, "backface_collision": false}); c.fc = PackedVector3Array()
			c.bd = ps.body_create(); ps.body_set_mode(c.bd, ps.BODY_MODE_STATIC); ps.body_set_collision_layer(c.bd, 2); ps.body_set_collision_mask(c.bd, 0); ps.body_add_shape(c.bd, c.sh); ps.body_set_space(c.bd, get_world_3d().space)
		elif _s - c.used > 600: PhysicsServer3D.free_rid(c.bd); PhysicsServer3D.free_rid(c.sh); c.bd = RID(); c.sh = RID(); _bod.remove_at(q)
	if _s % 6 != 0: return
	for v in racers:
		if not is_instance_valid(v): continue
		for k in [0.0, 1.2]:
			var q: Vector3 = v.global_position + v.linear_velocity * k
			for z in range(floori((q.z + 4096.0 - 20.0) / 64.0), floori((q.z + 4096.0 + 20.0) / 64.0) + 1):
				for x in range(floori((q.x + 4096.0 - 20.0) / 64.0), floori((q.x + 4096.0 + 20.0) / 64.0) + 1):
					var c: C = _grid.get(Vector2i(x, z)); if c == null or int(c.e[9]) == 0: continue
					c.used = _s; if c.ft < 0 and not c.bd.is_valid(): c.ft = WorkerThreadPool.add_task(_faces.bind(c)); _bod.append(c)
func _exit_tree() -> void:
	for c in _busy: WorkerThreadPool.wait_for_task_completion(c.task)
	for c in cs:
		if c.st == 2: _drop(c)
		if c.ft >= 0: WorkerThreadPool.wait_for_task_completion(c.ft)
		if c.bd.is_valid(): PhysicsServer3D.free_rid(c.bd); PhysicsServer3D.free_rid(c.sh)
	cs.clear(); _busy.clear(); _bod.clear()
