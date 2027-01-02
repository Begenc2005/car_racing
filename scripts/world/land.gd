class_name Land
extends World
## The highlands: 8 x 8 km of eroded mountains, a lake, a coast and 57 km of country roads. Same interface as the city.
const SIZE := 8192.0; const Y0 := -150.0; const YR := 1600.0; const LAKE := 26.45
## mist per metre, how fast it thins out with height, strength of the blue air, low morning mist, shade of the clouds
const AIR := {"day": [0.000040, 0.0011, 3.7, 0.0, 0.62], "golden": [0.000075, 0.0014, 2.6, 0.00022, 0.40], "overcast": [0.00030, 0.0009, 1.2, 0.0004, 0.0], "dusk": [0.000085, 0.0016, 1.5, 0.0005, 0.0], "night": [0.00010, 0.0016, 0.7, 0.0003, 0.30]}
const MOON := 1.8
const LGAIN := {"day": 1.35, "golden": 1.45, "overcast": 1.15, "dusk": 1.35, "night": 4.0}
## which open country is loaded: folder of the baked files, name of the data files
static var DIR := "res://world/land/"; static var KEY := "land"
static func at(n: String) -> String: return DIR + n if DIR == "res://world/land/" or ResourceLoader.exists(DIR + n) or FileAccess.file_exists(DIR + n) else "res://world/land/" + n
static func js(n: String) -> Dictionary: return JSON.parse_string(FileAccess.get_file_as_string("res://data/" + KEY + n + ".json"))
var airp: Dictionary = AIR; var lgain: Dictionary = LGAIN; var vfp: Dictionary = VFOG; var pre := "land"; var life_h := 27.0
var info: Dictionary; var light: Dictionary; var hb: PackedByteArray; var hn := 4096; var ter: MultiMeshInstance3D; var tmat: ShaderMaterial; var rmat: ShaderMaterial; var mm_min: PackedFloat32Array; var sel_p := Vector3(1e9, 0, 0); var base_r := 150.0; var tex := {}; var vis_im: Image; var flora: Flora; var cliffs: Cliffs; var built: Built; var ga: Texture2DArray; var gn: Texture2DArray; var roads: Node3D
func load_all() -> void:
	var P := DIR; for r in ["roads.scn", "far.scn", "height.res", "lampm.res", "nrm.res", "ctrl.res", "veg.res", "vis.res", "tun.res"]: ResourceLoader.load_threaded_request(P + r)
	info = js(""); light = js("_light"); WorldMats.build(); var pr := []
	while ResourceLoader.load_threaded_get_status(P + "roads.scn", pr) == ResourceLoader.THREAD_LOAD_IN_PROGRESS: loading.emit(pr[0] * 0.3 if pr.size() else 0.0); await get_tree().process_frame
	var him: Image = ResourceLoader.load_threaded_get(P + "height.res"); hb = him.get_data(); var RS := RenderingServer
	tex.h = ImageTexture.create_from_image(him); RS.global_shader_parameter_set("land_h", tex.h.get_rid()); loading.emit(0.35); await get_tree().process_frame
	for q in [["lampm", "lampm.res"], ["nrm", "nrm.res"], ["ctrl", "ctrl.res"], ["veg", "veg.res"], ["vis", "vis.res"], ["tun", "tun.res"]]:
		var im: Image = ResourceLoader.load_threaded_get(P + q[1]); tex[q[0]] = ImageTexture.create_from_image(im); await get_tree().process_frame
		if q[0] == "vis": vis_im = im
	loading.emit(0.5); mm_min = FileAccess.get_file_as_bytes(P + "mm.bin").to_float32_array(); var sf := FileAccess.open_compressed(P + "surf.zst", FileAccess.READ, FileAccess.COMPRESSION_ZSTD); surf = sf.get_buffer(sf.get_length()); Tyre.ground = _kind
	var low := int(Game.g("detail")) == 0; ga = blk("t_a", low); gn = blk("t_n", low); await get_tree().process_frame; var ra := blk("r_a", low); var rn := blk("r_n", low); loading.emit(0.62); await get_tree().process_frame
	var noise: Texture2D = load("res://assets/tex/noise.png"); var G := {"ga": ga, "gn": gn, "ctrl": tex.ctrl, "veg": tex.veg, "vegl": tex.veg, "nrm_t": tex.nrm, "noise_tex": noise}; _extra(G)
	tmat = WorldMats.sh(pre + "_ter", G); _portals(Vector3.ZERO)
	rmat = WorldMats.sh(pre + "_road", G); rmat.set_shader_parameter("ra", ra); rmat.set_shader_parameter("rn", rn); rmat.set_shader_parameter("seal_tex", load("res://assets/tex/seal.png"))
	var wa := blk("w_a", true); var wn := blk("w_n", true); var conc: Texture2D = load("res://assets/hall/conc_a.jpg"); var cm := []
	for k in 4: cm.append(WorldMats.sh("land_conc", {"wa": wa, "wnr": wn, "conc": conc, "noise_tex": noise, "kind": k}))
	roads = ResourceLoader.load_threaded_get(P + "roads.scn").instantiate(); city = Node3D.new(); add_child(city)
	for g in [["road", rmat, 2600.0], ["conc", cm[0], 5000.0], ["stone", cm[1], 1100.0], ["rail", cm[2], 620.0], ["lamp", cm[3], 700.0]]:
		for m: MeshInstance3D in roads.get_node(g[0]).get_children(): m.material_override = g[1]; m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; m.visibility_range_end = g[2]; m.set_meta("vr", g[2])
	add_child(roads); _structures(G); loading.emit(0.72); await get_tree().process_frame
	var far: Node3D = ResourceLoader.load_threaded_get(P + "far.scn").instantiate(); var fm := WorldMats.sh(pre + "_far", {"noise_tex": noise}); _far(fm); for m: MeshInstance3D in far.get_children(): m.material_override = fm
	add_child(far); _terrain(); _water(); loading.emit(0.8); await get_tree().process_frame
	props = Props.new(); add_child(props); props.setup_mat()
	built = Built.new(); add_child(built); built.setup(self); loading.emit(0.86); await get_tree().process_frame
	flora = Flora.new(); add_child(flora); await flora.setup(self); loading.emit(0.90); await get_tree().process_frame; cliffs = Cliffs.new(); add_child(cliffs); cliffs.setup(self); loading.emit(0.93); await get_tree().process_frame
	env = SkyEnv.new(); add_child(env); traffic = Traffic.new(); traffic.file = "res://data/" + KEY + "_lanes.json"; traffic.narrow = true; add_child(traffic)
	probe = ReflectionProbe.new(); add_child(probe); probe.visible = false; lamps = LampLights.new(); add_child(lamps); grass = Grass.new(); add_child(grass); grass.visible = false
	life = Life.new(); add_child(life); _life(); refl = PackedVector3Array([Vector3.ZERO])
	trk = Tracks.new(); add_child(trk); trk.setup(int(Game.g("detail"))); CarFX.world_tracks = trk; Vehicle.roofed = _roof
	ready_ok = true; loading.emit(1.0)
## what another country does differently
func _extra(_g: Dictionary) -> void: pass
func _far(_m: ShaderMaterial) -> void: pass
func _structures(_g: Dictionary) -> void: pass
func _life() -> void: life.setup_land(self)
## the ground is open at the mouths of the tunnels: only the nearest ones are passed on
func _portals(c: Vector3) -> void:
	var L: Array = info.tun
	if L.size() > 14: L = L.duplicate(); L.sort_custom(func(a, b): return c.distance_squared_to(Vector3(a[0], a[1], a[2])) < c.distance_squared_to(Vector3(b[0], b[1], b[2]))); L = L.slice(0, 10)
	var pp := []; var pd := []; for t in L: pp.append(Vector4(t[0], t[1], t[2], 0)); pd.append(Vector4(t[3], t[4], t[5], t[6]))
	tmat.set_shader_parameter("portal", pp); tmat.set_shader_parameter("portal_d", pd); tmat.set_shader_parameter("portals", pp.size())
## block compressed layers; the low setting leaves the finest level on the disk
static func blk(n: String, half: bool, own := -1) -> Texture2DArray:
	var fp := at(n + ".blk")
	if not FileAccess.file_exists(fp):      # public source: licensed scans are left out, plain surfaces stand in
		var G: Array[Image] = []
		for i in 16: var im := Image.create_empty(4, 4, false, Image.FORMAT_RGBA8); im.fill(Color(0.42, 0.40, 0.34, 0.5) if n.ends_with("_a") else Color(0.5, 0.5, 0.85, 1.0)); G.append(im)
		var e := Texture2DArray.new(); e.create_from_images(G); return e
	var f := FileAccess.open_compressed(fp, FileAccess.READ, FileAccess.COMPRESSION_ZSTD); var c := f.get_32(); var w := f.get_32(); var fmt := f.get_32(); var L: Array[Image] = []; var top := w * w / (2 if fmt == Image.FORMAT_DXT1 else 1)
	for i in c:
		var sz := f.get_32(); var b := f.get_buffer(sz)
		if half: L.append(Image.create_from_data(w / 2, w / 2, true, fmt, b.slice(top)))
		else: L.append(Image.create_from_data(w, w, true, fmt, b))
	if own >= 0 and DIR != "res://world/land/" and FileAccess.file_exists(DIR + "%s_%d.blk" % [n, own]):      # its own sheet of signs
		var g := FileAccess.open_compressed(DIR + "%s_%d.blk" % [n, own], FileAccess.READ, FileAccess.COMPRESSION_ZSTD); g.get_32(); g.get_32(); g.get_32(); var b := g.get_buffer(g.get_32()); L[own] = Image.create_from_data(w / 2, w / 2, true, fmt, b.slice(top)) if half else Image.create_from_data(w, w, true, fmt, b)
	var t := Texture2DArray.new(); t.create_from_images(L); return t
static func blk_file(p: String) -> Texture2DArray:
	var f := FileAccess.open_compressed(p, FileAccess.READ, FileAccess.COMPRESSION_ZSTD); var c := f.get_32(); var w := f.get_32(); var fmt := f.get_32(); var L: Array[Image] = []
	for i in c: L.append(Image.create_from_data(w, w, true, fmt, f.get_buffer(f.get_32())))
	var t := Texture2DArray.new(); t.create_from_images(L); return t
# ---------------------------------------------------------------- ground
func hraw(i: int, j: int) -> float: i = clampi(i, 0, hn - 1); j = clampi(j, 0, hn - 1); return hb.decode_u16((j * hn + i) * 2) / 65535.0 * YR + Y0
func height(x: float, z: float) -> float:
	var u := (x + 4096.0) * 0.5 - 0.5; var v := (z + 4096.0) * 0.5 - 0.5; var i := floori(u); var j := floori(v); var a := u - i; var b := v - j
	return lerpf(lerpf(hraw(i, j), hraw(i + 1, j), a), lerpf(hraw(i, j + 1), hraw(i + 1, j + 1), a), b)
func _terrain() -> void:
	var P := PackedVector3Array(); var I := PackedInt32Array(); var N := PackedVector3Array()
	for z in 17: for x in 17: P.append(Vector3(x, 0, z)); N.append(Vector3.UP)
	for z in 16:
		for x in 16:
			var a := z * 17 + x
			if (x + z) % 2 == 0: I.append_array([a, a + 1, a + 18, a, a + 18, a + 17])
			else: I.append_array([a, a + 1, a + 17, a + 1, a + 18, a + 17])
	var A := []; A.resize(Mesh.ARRAY_MAX); A[Mesh.ARRAY_VERTEX] = P; A[Mesh.ARRAY_NORMAL] = N; A[Mesh.ARRAY_INDEX] = I; var m := ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, A)
	var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_custom_data = true; mm.mesh = m; mm.instance_count = 3000; mm.visible_instance_count = 0; ter = MultiMeshInstance3D.new(); ter.multimesh = mm; ter.material_override = tmat; ter.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; ter.custom_aabb = AABB(Vector3(-4200, -200, -4200), Vector3(8400, 1800, 8400)); ter.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF; ter.name = "ground"; add_child(ter)
var _buf := PackedFloat32Array(); var _n := 0
func _mmx(x: int, z: int, s: int) -> Vector2:   # lowest and highest point of a node, 64 m units
	var lo := 1e9; var hi := -1e9
	for j in range(z, mini(z + s, 128), maxi(s / 4, 1)): for i in range(x, mini(x + s, 128), maxi(s / 4, 1)): var k := (j * 128 + i) * 2; lo = minf(lo, mm_min[k]); hi = maxf(hi, mm_min[k + 1])
	return Vector2(lo - (0.0 if s < 8 else 80.0), hi + (0.0 if s < 8 else 80.0))
func _hit(x: float, z: float, s: float, mm: Vector2, c: Vector3, r: float) -> bool:
	var dx := maxf(maxf(x - c.x, c.x - x - s), 0.0); var dz := maxf(maxf(z - c.z, c.z - z - s), 0.0); var dy := maxf(maxf(mm.x - c.y, c.y - mm.y), 0.0); return dx * dx + dy * dy + dz * dz < r * r
func _put(x: float, z: float, cell: float, l: int) -> void:
	if _n >= 3000: return
	var r1 := base_r * (1 << l); var o := _n * 16; _buf[o] = 1.0; _buf[o + 3] = x; _buf[o + 5] = 1.0; _buf[o + 10] = 1.0; _buf[o + 11] = z; _buf[o + 12] = cell; _buf[o + 13] = r1 * 0.72 if l < 7 else 1e9; _buf[o + 14] = r1 * 0.96 if l < 7 else 2e9; _n += 1
func _sel(xi: int, zi: int, l: int, c: Vector3) -> bool:
	var s := 1 << l; var x := xi * 64.0 - 4096.0; var z := zi * 64.0 - 4096.0; var w := s * 64.0; var mm := _mmx(xi, zi, s)
	if l < 7 and not _hit(x, z, w, mm, c, base_r * (1 << l)): return false
	var h := w * 0.5; var cell := w / 32.0
	if l == 0 or not _hit(x, z, w, mm, c, base_r * (1 << (l - 1))):
		for q in 4: _put(x + (q & 1) * h, z + (q >> 1) * h, cell, l)
		return true
	for q in 4:
		if not _sel(xi + (q & 1) * (s >> 1), zi + (q >> 1) * (s >> 1), l - 1, c): _put(x + (q & 1) * h, z + (q >> 1) * h, cell, l)
	return true
func _select(c: Vector3) -> void:
	sel_p = c; if info.tun.size() > 14: _portals(c)
	if _buf.size() != 3000 * 16: _buf.resize(3000 * 16)
	_buf.fill(0.0); _n = 0; _sel(0, 0, 7, c); ter.multimesh.buffer = _buf; ter.multimesh.visible_instance_count = _n
func _water() -> void:
	water = MeshInstance3D.new(); var pm := PlaneMesh.new(); pm.size = Vector2(60000, 60000); pm.subdivide_width = 24; pm.subdivide_depth = 24; water.mesh = pm; var W := {"wave_tex": load("res://assets/tex/water_n.png"), "noise_tex": load("res://assets/tex/noise.png")}; water.material_override = WorldMats.sh("land_water", W); water.position.y = 0.0; water.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(water)
	if not info.has("lake"): return
	var P := PackedVector3Array(); var N := PackedVector3Array(); var I := PackedInt32Array(); var v: Array = info.lake.v
	for i in range(0, v.size(), 2): P.append(Vector3(v[i], 0, v[i + 1])); N.append(Vector3.UP)
	for i in info.lake.i: I.append(int(i))
	var A := []; A.resize(Mesh.ARRAY_MAX); A[Mesh.ARRAY_VERTEX] = P; A[Mesh.ARRAY_NORMAL] = N; A[Mesh.ARRAY_INDEX] = I; var m := ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, A); var l := MeshInstance3D.new(); l.mesh = m; l.position.y = LAKE; l.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; var lm := WorldMats.sh("land_water", W); lm.set_shader_parameter("calm", 0.42); lm.set_shader_parameter("mid", Color(0.010, 0.060, 0.055)); lm.set_shader_parameter("sand", Color(0.16, 0.145, 0.11)); l.material_override = lm; add_child(l)
## solid ground only where somebody drives: 128 m tiles that come and go
var surf: PackedByteArray
func _kind(p: Vector3) -> String: return Tyre.KIND[surf[clampi(int((p.z + 4096.0) / 8.0), 0, 1023) * 1024 + clampi(int((p.x + 4096.0) / 8.0), 0, 1023)]]
var tiles := {}; var _tt := 0
func _tile(k: Vector2i) -> void:
	var i0 := k.x * 64; var j0 := k.y * 64; if i0 < 0 or j0 < 0 or i0 >= hn or j0 >= hn: return
	var H := PackedFloat32Array(); H.resize(65 * 65); var n := 0
	for j in 65:
		var o := (mini(j0 + j, hn - 1) * hn) * 2
		for i in 65: H[n] = hb.decode_u16(o + mini(i0 + i, hn - 1) * 2) * (YR / 65535.0) + Y0; n += 1
	for t in info.tun:   # the mountain is open where a tunnel begins
		var a := Vector2(t[0], t[2]); if Vector2(-4096.0 + (i0 + 32) * 2.0, -4096.0 + (j0 + 32) * 2.0).distance_to(a) > 110.0: continue
		for j in 65: for i in 65: var p := Vector2(-4096.0 + (i0 + i + 0.5) * 2.0, -4096.0 + (j0 + j + 0.5) * 2.0) - a; var u := p.dot(Vector2(t[3], t[4])); if u < 1.5 and u > -16.0 and absf(p.dot(Vector2(-t[4], t[3]))) < t[5] + 1.5 and H[j * 65 + i] > t[1] - 0.4: H[j * 65 + i] = NAN
	var ps := PhysicsServer3D; var s := ps.heightmap_shape_create(); ps.shape_set_data(s, {"width": 65, "depth": 65, "heights": H, "min_height": -200.0, "max_height": 1500.0}); var b := StaticBody3D.new(); b.collision_layer = 1; b.collision_mask = 0; b.set_meta("surface", "ground"); add_child(b); ps.body_add_shape(b.get_rid(), s, Transform3D(Basis().scaled(Vector3(2, 1, 2)), Vector3.ZERO)); b.position = Vector3(-4096.0 + (i0 + 32.5) * 2.0, 0, -4096.0 + (j0 + 32.5) * 2.0); tiles[k] = [b, s, _tt]
func _tiles_near(p: Vector3, r: float, now: bool) -> int:
	var made := 0
	for z in range(floori((p.z + 4096.0 - r) / 128.0), floori((p.z + 4096.0 + r) / 128.0) + 1):
		for x in range(floori((p.x + 4096.0 - r) / 128.0), floori((p.x + 4096.0 + r) / 128.0) + 1):
			var k := Vector2i(x, z)
			if tiles.has(k): tiles[k][2] = _tt
			else: _tile(k); made += 1; if not now: return made
	return made
func _colliders() -> void: pass
func _exit_tree() -> void: for k in tiles: PhysicsServer3D.free_rid(tiles[k][1])
func _phys(_dt: float) -> void:
	if follow == null or not ready_ok or not is_instance_valid(follow): return
	_tt += 1; var v := Vector3.ZERO
	if follow is Vehicle: v = (follow as Vehicle).linear_velocity
	_tiles_near(follow.global_position, 12.0, true); if _tt % 3 == 0: _tiles_near(follow.global_position + v * 1.5, 70.0, false)
	for r in traffic.racers: if r != follow and is_instance_valid(r): _tiles_near(r.global_position, 14.0, true)
	flora.solids(traffic.racers, follow, v); cliffs.solids(traffic.racers)
	if _tt % 60 == 0:
		for k in tiles.keys(): if _tt - int(tiles[k][2]) > 420: tiles[k][0].queue_free(); PhysicsServer3D.free_rid(tiles[k][1]); tiles.erase(k)
# ---------------------------------------------------------------- light
func gi_images(t: String) -> Dictionary: return {"sun": load(DIR + "sun_%s.res" % t), "refl": load(DIR + "refl_%s.res" % t), "shade": load(DIR + "shade_%s.res" % t) if t != "overcast" else null}
func _sun_e() -> float: return SkyEnv.P[env.cur].e * (2.6 if env.cur == "night" else 1.0)
func _haze(r: float) -> void: _air(r)
func _gain() -> float: return lgain[gi_tod]
func set_gi(t: String) -> void:
	if gi_tod != t:
		var o: Dictionary = ready_gi.get(t, {}); ready_gi = {}; if o.is_empty(): o = gi_images(t)
		gi_tod = t; tex.sun = ImageTexture.create_from_image(o.sun); tex.refl = Texture2DArray.new(); var L: Array[Image] = []; L.assign(o.refl.get_meta("im")); tex.refl.create_from_images(L)
		if t != "overcast": var r: Resource = o.shade; tex.ix = ImageTexture.create_from_image(r.get_meta("ix")); tex.tiles = ImageTexture.create_from_image(r.get_meta("im")); tex.rows = float(r.get_meta("rows"))
		else: var im := Image.create_empty(265, 265, false, Image.FORMAT_RG8); im.fill(Color(1, 1, 0)); tex.ix = ImageTexture.create_from_image(im); tex.tiles = null; tex.rows = 1.0
	bind_gi()
var cold := 0.0; var trk: Tracks
func season(k: float) -> void: cold = k; dazzle = lerpf(1.0, {"day": 0.72, "golden": 0.80, "overcast": 0.84, "dusk": 0.90}.get(gi_tod, 0.85), k); bind_gi(); _air()      # white land all around: the eye closes a little
func bind_gi() -> void:
	if gi_tod == "": return
	var R := RenderingServer; var l: Dictionary = light[gi_tod]; R.global_shader_parameter_set("land_on", 1.0); R.global_shader_parameter_set("land_lampm", tex.lampm.get_rid()); R.global_shader_parameter_set("land_vis", tex.vis.get_rid()); R.global_shader_parameter_set("land_sun", tex.sun.get_rid()); R.global_shader_parameter_set("land_tun", tex.tun.get_rid()); R.global_shader_parameter_set("gi_refl", tex.refl.get_rid()); R.global_shader_parameter_set("land_ix", tex.ix.get_rid()); R.global_shader_parameter_set("land_rows", tex.rows)
	if tex.tiles: R.global_shader_parameter_set("land_tiles", tex.tiles.get_rid())
	R.global_shader_parameter_set("gi_gain", _gain() * _dim())
	if gi_tod == "night": var np: Dictionary = SkyEnv.P.night; env.sun.light_energy = np.e * 2.6; R.global_shader_parameter_set("sun_color", np.sun * env.sun.light_energy); (env.env.sky.sky_material as ShaderMaterial).set_shader_parameter("energy", np.sky_e * MOON)      # no street lamps out here: the moon has to do the work
	R.global_shader_parameter_set("land_up", Vector3(l.up[0], l.up[1], l.up[2])); var gn3 := Vector3(l.gnd[0], l.gnd[1], l.gnd[2]); var up3 := Vector3(l.up[0], l.up[1], l.up[2]); R.global_shader_parameter_set("land_gnd", gn3.lerp(Vector3(0.94, 0.98, 1.06) * (gn3.dot(Vector3(0.3, 0.6, 0.1)) * 1.3 + up3.dot(Vector3(0.3, 0.6, 0.1)) * 0.55), cold)); R.global_shader_parameter_set("land_dir", Vector4(l.dir[0], l.dir[1], l.dir[2], l.dir[3])); R.global_shader_parameter_set("land_lamp", Vector3(1.0, 0.80, 0.55) * 0.42 / lgain[gi_tod] / maxf(env.exp0, 0.5))
	R.global_shader_parameter_set("gi_rp", Vector4(0, 1, 0, 1)); _air()
func _roof(p: Vector3) -> bool:
	for t in info.tun: var d := Vector2(p.x - t[0], p.z - t[2]); if d.length_squared() < 90.0 and d.dot(Vector2(t[3], t[4])) < 0.0: return true
	return false
func unbind() -> void: Tyre.ground = Callable(); RenderingServer.global_shader_parameter_set("land_on", 0.0); RenderingServer.global_shader_parameter_set("cloud_p", Vector4(0, 0, 0.0002, 0)); RenderingServer.global_shader_parameter_set("air_r", Vector4.ZERO)
func _air(wet := -1.0) -> void:
	if gi_tod == "": return
	var a: Array = airp[gi_tod]; if wet < 0.0: wet = 1.0 if env.rain else 0.0
	var p: Dictionary = SkyEnv.P[gi_tod]; RenderingServer.global_shader_parameter_set("haze_p", Vector4(a[0] * (1.0 + 4.0 * wet), p.sky_e * (MOON if gi_tod == "night" else 1.0) * veil_b * lerpf(1.0, veil_a, 0.5), a[1], {"dusk": 0.62, "golden": 1.15}.get(gi_tod, 0.0))); RenderingServer.global_shader_parameter_set("air_r", Vector4(0.0000058 * a[2], 0.0000135 * a[2], 0.0000331 * a[2], a[3] * (1.0 + 2.0 * wet)))
## mist with light shafts: the sun reaches the air only where it reaches the ground behind it
var fogv: FogVolume; var _fk := 1.0
const VFOG := {"day": [0.0005, Color(0.95, 0.97, 1.0), 0.60, 0.9], "golden": [0.0011, Color(1.0, 0.95, 0.88), 0.74, 1.0], "overcast": [0.0026, Color(0.95, 0.97, 1.0), 0.3, 0.0], "dusk": [0.0018, Color(0.94, 0.92, 1.0), 0.66, 1.0], "night": [0.0034, Color(0.90, 0.94, 1.0), 0.45, 0.7]}
func _vfog() -> void:
	var e := env.env; if not e.volumetric_fog_enabled or gi_tod == "":
		if fogv: fogv.visible = false
		return
	var d: Array = vfp[gi_tod]; var r := 1.8 if env.rain else 1.0
	if fogv == null: fogv = FogVolume.new(); fogv.shape = RenderingServer.FOG_VOLUME_SHAPE_WORLD; var m := ShaderMaterial.new(); m.shader = load("res://shaders/land_fog.gdshader"); fogv.material = m; add_child(fogv)
	fogv.visible = true; e.volumetric_fog_density = 0.0; e.volumetric_fog_anisotropy = d[2]; e.volumetric_fog_length = 170.0; e.volumetric_fog_detail_spread = 1.7; e.volumetric_fog_ambient_inject = 0.05; e.volumetric_fog_sky_affect = 0.0; e.volumetric_fog_gi_inject = 0.0; e.volumetric_fog_temporal_reprojection_enabled = true; env.sun.light_volumetric_fog_energy = 0.0
	var fm: ShaderMaterial = fogv.material; fm.set_shader_parameter("dens", d[0] * r); fm.set_shader_parameter("alb", d[1]); fm.set_shader_parameter("aniso", d[2]); fm.set_shader_parameter("tiles_on", 1.0 if gi_tod != "overcast" else 0.0); var sc := env.sun.light_color.srgb_to_linear(); fm.set_shader_parameter("sun_col", Vector3(sc.r, sc.g, sc.b) * env.sun.light_energy * d[3] * float(OS.get_environment("FOGK") if OS.get_environment("FOGK") != "" else "3.0"))
func set_time(t: String, wet: bool, damp := false) -> void: env.apply(t, wet, damp); _shadow(); set_gi(t); _vfog(); lights_env(); traffic.dark = LampGlow.dark(float(SkyEnv.P[t].night), 1.0 if wet else 0.0); flora.light(t)
## the shade of the woods is baked, nothing to draw here
func shadow_region(_box: Rect2) -> void: await get_tree().process_frame
func _frame(dt: float) -> void:
	if studio or not ready_ok: return
	var cam := get_viewport().get_camera_3d(); if cam == null: return
	var c := cam.global_position; if c.distance_squared_to(sel_p) > 64.0: _select(c)
	if fogv and fogv.visible: (fogv.material as ShaderMaterial).set_shader_parameter("cam", c)
	built.tick(dt, float(SkyEnv.P[env.cur].night) if env.cur != "" else 0.0); flora.tick(c, dt); cliffs.tick(c); _ct += clampf(dt, 0.0, 0.1); RenderingServer.global_shader_parameter_set("cloud_p", Vector4(_ct * 0.0011, _ct * 0.0006, 1.0 / 5200.0, 0.0 if env.rain or gi_tod == "" else airp[gi_tod][4]))
	var p: Vector3 = follow.global_position if is_instance_valid(follow) else c; var u := Vector2((p.x + 4096.0) / SIZE, (p.z + 4096.0) / SIZE); var px := vis_im.get_pixel(clampi(int(u.x * 2048.0), 0, 2047), clampi(int(u.y * 2048.0), 0, 2047)); var wood := smoothstep(0.25, 0.85, px.a); var deep := smoothstep(0.80, 0.50, px.b); _wd = lerpf(_wd, wood, 1.0 - exp(-dt * 2.0)); _dp = lerpf(_dp, deep, 1.0 - exp(-dt * 1.5))
	RenderingServer.global_shader_parameter_set("gi_rp", Vector4(0, 1 if _wd * 0.8 >= _dp * 0.7 else 2, maxf(_wd * 0.8, _dp * 0.7), 1)); RenderingServer.global_shader_parameter_set("gi_pa", Vector4(p.x, p.y, p.z, 0)); RenderingServer.global_shader_parameter_set("gi_pb", Vector4(p.x, p.y, p.z, 0)); var tg := lerpf(1.0, 1.55, _wd * 0.55 + _dp * 0.45) if env.cur != "night" else 1.0; eye = tg if dt <= 0.0 or absf(dt) > 0.5 else lerpf(eye, tg, 1.0 - exp(-dt * 1.2))
var _ct := 0.0; var _wd := 0.0; var _dp := 0.0
func knock(_v: Vehicle) -> Array: return []
func tidy() -> void: pass
func apply_quality(s: Dictionary) -> void:
	q = s; var e := env.env; var sun := env.sun; var d := int(s.detail); base_r = [130.0, 170.0, 240.0, 340.0][d] * (1.45 if KEY == "canyon" else 1.0); if KEY == "canyon" and flora and flora.fmat: flora.fmat.set_shader_parameter("lod_r", base_r); sel_p = Vector3(1e9, 0, 0); _shadow()
	var k: float = [0.75, 1.0, 1.4, 2.0][d]; for g in roads.get_children(): for m in g.get_children(): if m.has_meta("vr"): m.visibility_range_end = float(m.get_meta("vr")) * k
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL if int(s.shadows) <= 1 else DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS; sun.directional_shadow_max_distance = [50.0, 60.0, 110.0, 160.0][s.shadows]
	sun.light_angular_distance = 0.4 if s.shadows > 1 else 0.0; sun.shadow_blur = 1.0 if s.shadows > 1 else 0.9      # the few samples of the lower settings leave dots in a shadow that softens with distance
	RenderingServer.directional_shadow_atlas_set_size([1024, 2048, 4096, 8192][s.shadows], true); RenderingServer.directional_soft_shadow_filter_set_quality([RenderingServer.SHADOW_QUALITY_HARD, RenderingServer.SHADOW_QUALITY_SOFT_VERY_LOW, RenderingServer.SHADOW_QUALITY_SOFT_LOW, RenderingServer.SHADOW_QUALITY_SOFT_HIGH][s.shadows])
	e.ssao_enabled = s.ssao > 0; e.ssao_radius = 1.6; e.ssao_intensity = 2.0; e.ssao_light_affect = 0.15; e.ssil_enabled = false; e.sdfgi_enabled = false; e.volumetric_fog_enabled = s.vfog > 0; _vfog(); e.glow_enabled = s.glow > 0
	tmat.set_shader_parameter("detail", 1.0 if d > 0 else 0.9); flora.quality(d); cliffs.quality(d); built.quality(d); lamps.setup(props.data.lamps, [0, 0, 8, 18][s.get("lights", 0)], [0, 0, 0, 4][s.get("lights", 0)]); lights_env()
	for c in traffic.cars: c.mi.lod_bias = Props.car_lod; Props.car_range(c.mi, 420.0)
