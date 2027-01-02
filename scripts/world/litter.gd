class_name Litter
extends Node3D
## Loose stones and dry bunch grass on the desert floor round the camera. Every cell of 16 m always grows the same things; worker threads lay them out.
const CELL := 16.0; const REACH := [34.0, 52.0, 74.0, 104.0]; const MANY := [0.45, 0.75, 1.0, 1.3]
class C:
	var k: Vector2i; var task := -1; var st := 0; var part: Array = []; var lo := 1e9; var hi := -1e9; var l := -1      # part: [mesh kind, floats, counts, mm, it]
var land: Land; var rd: PackedByteArray; var vl: PackedByteArray; var stones: Array = []; var tuft: Array = []; var ms: ShaderMaterial; var mt: ShaderMaterial; var cells := {}; var r := 52.0; var many := 0.75; var det := 1; var nz := FastNoiseLite.new(); var nz2 := FastNoiseLite.new(); var _last := Vector2i(1 << 20, 0); var _run: Array[C] = []; var _q: Array[Vector2i] = []; var wrow := 4096
func setup(l: Land, g: Dictionary) -> void:
	land = l; if not FileAccess.file_exists(Land.DIR + "stones.bin"): return
	vl = FileAccess.get_file_as_bytes(Land.DIR + "verge.zst").decompress(4096 * 4096, FileAccess.COMPRESSION_ZSTD); rd = FileAccess.get_file_as_bytes(Land.DIR + "rd.zst").decompress(4096 * 4096, FileAccess.COMPRESSION_ZSTD); nz.frequency = 0.035; nz.seed = 7; nz.fractal_octaves = 3; nz2.frequency = 0.021; nz2.seed = 31; nz2.fractal_octaves = 3
	var f := FileAccess.open(Land.DIR + "stones.bin", FileAccess.READ); var n := f.get_32(); ms = WorldMats.sh("canyon_stone", g); mt = WorldMats.sh("canyon_tuft", g)
	for i in n:
		var L := []
		for q in 3:
			var nv := f.get_32(); var ni := f.get_32(); var a := []; a.resize(Mesh.ARRAY_MAX); a[Mesh.ARRAY_VERTEX] = f.get_buffer(nv * 12).to_vector3_array(); a[Mesh.ARRAY_NORMAL] = f.get_buffer(nv * 12).to_vector3_array(); var ix := f.get_buffer(ni * 4).to_int32_array(); ix.reverse(); a[Mesh.ARRAY_INDEX] = ix; var m := ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a); L.append(m)
		stones.append(L)
	for i in 5: tuft.append([_blades(i, [74, 52, 90, 30, 150][i], 1.0), _blades(i, [26, 18, 30, 12, 55][i], 2.3), _blades(i, [9, 7, 11, 5, 20][i], 5.0)])
## a clump of dry grass: every blade is a bent, tapering strip
func _blades(k: int, n: int, wide: float) -> ArrayMesh:
	var g := RandomNumberGenerator.new(); g.seed = 77 + k * 13; var P := PackedVector3Array(); var N := PackedVector3Array(); var U := PackedVector2Array(); var K := PackedColorArray(); var I := PackedInt32Array(); var tall: float = [0.42, 0.30, 0.55, 0.24, 0.40][k]; var rad: float = [0.055, 0.07, 0.065, 0.10, 0.20][k]
	for i in n:
		var a := g.randf() * TAU; var b := a + g.randfn(0.0, 0.7); var o := Vector3(cos(a), 0, sin(a)) * rad * sqrt(g.randf()); var h := tall * g.randf_range(0.45, 1.1); var lean := g.randf_range(0.10, 0.75) * (1.3 if k == 1 or k == 3 else 0.9); var dir := Vector3(cos(b), 0, sin(b)); var sd := Vector3(-dir.z, 0, dir.x) * g.randf_range(0.0016, 0.0030) * wide * (1.5 if k == 3 else 1.0); var s := P.size(); var c := Color(g.randf(), g.randf(), 1.0 if k == 4 else 0.0, 1); if k == 4: sd *= 2.6; lean = g.randf_range(0.2, 1.15); h *= 1.0 - 0.35 * lean
		var seed_head := g.randf() < 0.22 and k != 3
		for q in 4:
			var t := q / 3.0; var p := o + dir * h * lean * t * t + Vector3.UP * h * (t - 0.28 * lean * t * t); var w := (1.0 - t * 0.55) * (2.2 if seed_head and q == 2 else 1.0); var nn := (Vector3.UP * 0.75 + dir * (0.5 - t * 0.3)).normalized()
			if q < 3:
				for e in [-1.0, 1.0]: P.append(p + sd * e * w); N.append(nn); U.append(Vector2(e * 0.5 + 0.5, t)); K.append(c)
			else: P.append(p); N.append(nn); U.append(Vector2(0.5, 1.0)); K.append(c)
		I.append_array([s, s + 1, s + 2, s + 1, s + 3, s + 2, s + 2, s + 3, s + 4, s + 3, s + 5, s + 4, s + 4, s + 5, s + 6])
	var A := []; A.resize(Mesh.ARRAY_MAX); A[Mesh.ARRAY_VERTEX] = P; A[Mesh.ARRAY_NORMAL] = N; A[Mesh.ARRAY_TEX_UV] = U; A[Mesh.ARRAY_COLOR] = K; A[Mesh.ARRAY_INDEX] = I; var m := ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, A); return m
func quality(d: int) -> void:
	det = d; r = REACH[d]; many = MANY[d]
	if ms: ms.set_shader_parameter("reach", r); mt.set_shader_parameter("reach", r)
	clear()
func clear() -> void:
	for c in _run: WorkerThreadPool.wait_for_task_completion(c.task)
	_run.clear(); _q.clear(); _last = Vector2i(1 << 20, 0)
	for k in cells: _free(cells[k])
	cells.clear()
func _free(c: C) -> void:
	for p in c.part: if p.size() > 3: RenderingServer.free_rid(p[4]); RenderingServer.free_rid(p[3])
	c.part.clear()
func lift(x: float, z: float) -> float: var v := vl[clampi(int((z + 4096.0) * 0.5), 0, 4095) * 4096 + clampi(int((x + 4096.0) * 0.5), 0, 4095)]; return 0.0 if v == 0 else maxf(v * 0.01 - 0.30, -0.25)
func road(x: float, z: float) -> float: return rd[clampi(int((z + 4096.0) * 0.5), 0, 4095) * 4096 + clampi(int((x + 4096.0) * 0.5), 0, 4095)] * 0.125 - 1.0
func _make(c: C) -> void:
	var g := RandomNumberGenerator.new(); g.seed = hash(c.k) ^ 0x5bd1e995; var ox := c.k.x * CELL; var oz := c.k.y * CELL; var bins := {}; var sh := [g.randi() % stones.size(), g.randi() % stones.size(), g.randi() % stones.size()]; var near := 1e9
	for i in 5: near = minf(near, road(ox + [8.0, 1, 15, 1, 15][i], oz + [8.0, 1, 1, 15, 15][i]))
	for i in int(460 * many):
		var x := ox + g.randf() * CELL; var z := oz + g.randf() * CELL; var a := g.randf(); var b := g.randf(); var e := g.randf(); var yaw := g.randf() * TAU; var t1 := g.randf(); var t2 := g.randf(); var d := road(x, z); if d < 0.25: continue
		var h := land.height(x, z); if h < 1.6: continue
		var gx := (land.height(x + 1.0, z) - h); var gz := (land.height(x, z + 1.0) - h); var sl := sqrt(gx * gx + gz * gz); if sl > 1.0: continue
		var cl := nz.get_noise_2d(x, z); var pr := 0.38 + smoothstep(-0.10, 0.40, cl) * 0.60 + smoothstep(0.22, 0.6, sl) * 0.35 + (0.55 if d < 3.2 else 0.0); if a > pr: continue
		var s := 0.040 * pow(maxf(b, 0.004), -0.60); s = minf(s, 0.55) * lerpf(0.8, 1.35, smoothstep(0.1, 0.5, cl)); if d < 2.4: s = minf(s, 0.045 + d * 0.05)
		var bs := Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, (t1 - 0.5) * 0.7) * Basis(Vector3.FORWARD, (t2 - 0.5) * 0.7); bs = Basis(bs.x * s * lerpf(0.75, 1.2, t2), bs.y * s * lerpf(0.55, 1.15, t1), bs.z * s * lerpf(0.75, 1.2, e)); var y := h + s * (0.20 + 0.10 * e) + (lift(x, z) if d < 4.5 else 0.0)
		var bk: int = sh[int(e * 2.999)]; if not bins.has(bk): bins[bk] = []
		bins[bk].append([s, bs, Vector3(x - ox, y, z - oz)]); c.lo = minf(c.lo, y); c.hi = maxf(c.hi, y)
	# gravel: too small to see from further away than a few car lengths
	for i in int(1300 * many):
		var x := ox + g.randf() * CELL; var z := oz + g.randf() * CELL; var a := g.randf(); var e := g.randf(); var b := g.randf(); var d := road(x, z); if d < 0.10: continue
		if a > 0.22 + 0.6 * smoothstep(-0.15, 0.35, nz.get_noise_2d(x * 2.3, z * 2.3)) + (0.5 if d < 1.8 else 0.0): continue
		var h := land.height(x, z); if h < 1.6: continue
		var s := 0.016 + 0.034 * b * b; var bs := Basis.from_euler(Vector3(e * 0.8 - 0.4, a * 40.0, b * 0.8 - 0.4)).scaled(Vector3(s, s * lerpf(0.6, 1.1, e), s)); var bk: int = 50 + sh[int(b * 2.999)]; if not bins.has(bk): bins[bk] = []
		bins[bk].append([s, bs, Vector3(x - ox, h + s * 0.22 + (lift(x, z) if d < 4.5 else 0.0), z - oz)])
	for i in int(150 * many):
		var x := ox + g.randf() * CELL; var z := oz + g.randf() * CELL; var a := g.randf(); var e := g.randf(); var yaw := g.randf() * TAU; var b := g.randf(); var d := road(x, z); if d < 0.55: continue
		var h := land.height(x, z); if h < 1.8: continue
		var sl := Vector2(land.height(x + 1.0, z) - h, land.height(x, z + 1.0) - h).length(); if sl > 0.75: continue
		var cl := nz2.get_noise_2d(x, z); var pr := smoothstep(-0.25, 0.35, cl) * 0.90 * (1.0 - 0.6 * smoothstep(0.3, 0.7, sl)) + 0.15 + (0.20 if d < 3.0 else 0.0); if a > pr: continue
		var s := lerpf(0.55, 1.25, b) * lerpf(0.8, 1.15, smoothstep(0.0, 0.5, cl)) * (0.7 if d < 1.4 else 1.0); var kd := 100 + (int(e * 3.999) if cl > 0.0 else 1 + 2 * int(e * 1.999)); if nz.get_noise_2d(z * 0.7 + 311.0, x * 0.7) + b * 0.25 > 0.20 and d > 1.6: kd = 104; s = lerpf(0.6, 1.9, e * e)
		if not bins.has(kd): bins[kd] = []
		bins[kd].append([s, Basis(Vector3.UP, yaw).scaled(Vector3(s, s * lerpf(0.8, 1.2, e), s)), Vector3(x - ox, h - 0.015 + (lift(x, z) if d < 4.5 else 0.0), z - oz)]); c.lo = minf(c.lo, h); c.hi = maxf(c.hi, h)
	for k: int in bins:
		var L: Array = bins[k]; L.sort_custom(func(p, q): return p[0] > q[0]); var F := PackedFloat32Array(); F.resize(L.size() * 12); var o := 0; var n1 := 0; var n2 := 0
		for e in L:
			var B: Basis = e[1]; var P: Vector3 = e[2]; F[o] = B.x.x; F[o + 1] = B.y.x; F[o + 2] = B.z.x; F[o + 3] = P.x; F[o + 4] = B.x.y; F[o + 5] = B.y.y; F[o + 6] = B.z.y; F[o + 7] = P.y; F[o + 8] = B.x.z; F[o + 9] = B.y.z; F[o + 10] = B.z.z; F[o + 11] = P.z; o += 12
			if e[0] > 0.055: n1 += 1
			if e[0] > 0.11: n2 += 1
		c.part.append([k, F, [L.size(), 0, 0] if k >= 50 and k < 100 else [L.size(), n1, n2] if k < 50 else [L.size(), L.size(), L.size()]])
func _show(c: C) -> void:
	var RS := RenderingServer; var sc := get_world_3d().scenario
	for p in c.part:
		var n: int = p[2][0]; var mm := RS.multimesh_create(); RS.multimesh_allocate_data(mm, n, RS.MULTIMESH_TRANSFORM_3D); RS.multimesh_set_mesh(mm, _mesh(p[0], 2).get_rid()); RS.multimesh_set_buffer(mm, p[1]); p[1] = null; var it := RS.instance_create2(mm, sc); RS.instance_set_transform(it, Transform3D(Basis(), Vector3(c.k.x * CELL, 0, c.k.y * CELL))); RS.instance_geometry_set_material_override(it, (ms if int(p[0]) < 100 else mt).get_rid()); p.append(mm); p.append(it)
	c.st = 2; c.l = -1
func _mesh(k: int, l: int) -> Mesh: return stones[k][l] if k < 50 else (stones[k - 50][2] if k < 100 else tuft[k - 100][l])
func _level(c: C, p: Vector3) -> void:
	var o := Vector3(c.k.x * CELL, c.lo, c.k.y * CELL); var d := (p - p.clamp(o, Vector3(o.x + CELL, maxf(c.hi, c.lo), o.z + CELL))).length(); var l := 0 if d < 9.0 + det * 2.5 else (1 if d < 24.0 + det * 7.0 else 2)
	if l == c.l: return
	c.l = l; var RS := RenderingServer
	for q in c.part: RS.multimesh_set_mesh(q[3], _mesh(q[0], l).get_rid()); RS.multimesh_set_visible_instances(q[3], int(q[2][l])); RS.instance_geometry_set_cast_shadows_setting(q[4], RS.SHADOW_CASTING_SETTING_ON if l == 0 and det > 0 and (int(q[0]) < 50 or int(q[0]) >= 100) else RS.SHADOW_CASTING_SETTING_OFF)
func tick(p: Vector3) -> void:
	if stones.is_empty(): return
	var k := Vector2i(floori(p.x / CELL), floori(p.z / CELL)); var jump := (k - _last).length_squared() > 16
	if k != _last:
		_last = k; var n := ceili(r / CELL); var W: Array = []
		for z in range(-n, n + 1):
			for x in range(-n, n + 1):
				var q := k + Vector2i(x, z); if not cells.has(q) and Vector2(maxf(absf(x) - 1.0, 0.0), maxf(absf(z) - 1.0, 0.0)).length() * CELL < r: W.append([x * x + z * z, q])
		W.sort_custom(func(a, b): return a[0] < b[0]); _q.clear(); for w in W: _q.append(w[1])
		for q: Vector2i in cells.keys(): if maxi(absi(q.x - k.x), absi(q.y - k.y)) > n + 1 and cells[q].st == 2: _free(cells[q]); cells.erase(q)
	for i in range(_run.size() - 1, -1, -1): if jump or WorkerThreadPool.is_task_completed(_run[i].task): WorkerThreadPool.wait_for_task_completion(_run[i].task); _show(_run[i]); _level(_run[i], p); _run.remove_at(i)
	while not _q.is_empty() and (jump or _run.size() < 4): var c := C.new(); c.k = _q.pop_front(); cells[c.k] = c; c.task = WorkerThreadPool.add_task(_make.bind(c)); _run.append(c)
	if jump:
		for c in _run: WorkerThreadPool.wait_for_task_completion(c.task); _show(c)
		_run.clear()
	for q in cells: if cells[q].st == 2: _level(cells[q], p)
func _exit_tree() -> void: clear()
