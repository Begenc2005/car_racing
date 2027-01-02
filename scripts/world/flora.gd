class_name Flora
extends Node3D
## Woods, rocks and undergrowth of the highlands: near models stream in 64 m cells, everything further away is a photograph per tree.
## the two models behind each kind of tree in the table
const KIND := [["spruce", "fir"], ["fir", "spruce"], ["oak", "silver"], ["birch", "maple"], ["silver", "maple"], ["cypress", "cypress"], ["palm", "palm"], ["pine", "pine"]]
const NAME := ["fir", "spruce", "oak", "silver", "birch", "maple", "pine", "cypress", "palm"]
## leaf tint and saturation, bark tint, bark scale, how thin the leaves are
const TONE := {"juniper": [Color(1.0, 1.0, 1.0, 0.92), Color(1, 1, 1), 0.9, 0.25], "pinyon": [Color(1.0, 1.0, 1.0, 0.90), Color(1, 1, 1), 0.9, 0.45], "fir": [Color(1.0, 1.0, 1.0, 0.85), Color(1, 1, 1), 0.5, 0.18], "spruce": [Color(1.0, 1.0, 1.0, 1.0), Color(1, 1, 1), 0.5, 0.18], "oak": [Color(1.0, 1.0, 1.0, 0.95), Color(1, 1, 1), 0.6, 0.55], "silver": [Color(1.0, 1.0, 1.0, 0.95), Color(1, 1, 1), 0.7, 0.55], "birch": [Color(1.0, 1.0, 1.0, 0.95), Color(1, 1, 1), 0.7, 0.55], "maple": [Color(1.0, 1.0, 1.0, 0.95), Color(1, 1, 1), 0.6, 0.55], "pine": [Color(1.0, 1.0, 1.0, 0.95), Color(1, 1, 1), 0.5, 0.2], "cypress": [Color(1.3, 1.25, 1.4, 0.85), Color(1, 1, 1), 0.5, 0.2], "palm": [Color(1, 1, 1, 0.8), Color(1, 1, 1), 0.5, 0.3]}
const OLD := {"cypress": ["land/cypress", "tS", Vector3(5.8, 0.8, 5.6)], "palm": ["props/palm", "palm", Vector3(9.5, 3.2, 2.5)]}
const SCAN := ["boulder", "nboulder02", "nboulder04", "nboulder05", "rockmossseta", "rockmosssetb", "rockmosssetc", "rock07", "deadtreetrunk", "treestump", "shrub02a", "shrub02b", "shrub04", "fern02a", "fern02b", "flowerheliophilaa", "flowerursiniaa", "weedplant02a"]
## the desert: junipers and pinyons, brush, sandstone blocks. Broad-leaved trees only on the river bank
const SCAN_C := ["nboulder02", "nboulder03", "nboulder04", "nboulder05", "nboulder06", "nrocks", "boulder", "rock07", "deadtreetrunk", "deadtreetrunk02", "searsiaburchelliia", "searsiaburchelliib", "searsialucida", "wildrooibosbusha", "wildrooibosbushb", "dideltaspinosa", "othonnacerarioidesa", "drybranchesmedium"]
const ROCK_C := [0.62, 1.05, 1.10, 0.40, 0.42, 0.09, 0.72, 0.10, 0.0, 0.45]
const KIND_C := [["juniper", "juniper"], ["pinyon", "juniper"], ["oak", "silver"], ["silver", "maple"], ["silver", "maple"], ["juniper", "juniper"], ["juniper", "juniper"], ["juniper", "juniper"]]; const NAME_C := ["juniper", "pinyon", "oak", "silver", "birch", "maple", "pine", "cypress", "palm"]
var kd: Array = KIND; var wnm: Array = NAME; var names: Array = SCAN; var radii: Array = ROCK; var dry := false
const REACH := [[95.0, 70.0, 1500.0, 150.0], [150.0, 95.0, 2300.0, 260.0], [240.0, 135.0, 3400.0, 420.0], [360.0, 190.0, 4800.0, 600.0]]   # trees, plants, pictures, rocks
const R0 := [36.0, 52.0, 78.0, 115.0]
var size_: Array = []; var bush: Array = []; var land: Land; var b: PackedByteArray; var body := 0; var kinds: Array = []; var cells := {}; var sel := Vector2(1e9, 1e9); var want: Array = []; var lod := 1; var far: Array = []; var fmat: ShaderMaterial; var scan: ShaderMaterial; var fm: Array = []; var gm: Array[ShaderMaterial] = []; var gi: Array[MultiMeshInstance3D] = []; var tl := [40.0, 100.0, 300.0]; var _scn: RID
class Cell:
	var g: Array = []; var c := Vector2.ZERO; var on := false; var used := 0
func setup(l: Land) -> void:
	land = l; dry = Land.KEY == "canyon"; if dry: names = SCAN_C; radii = ROCK_C; kd = KIND_C; wnm = NAME_C
	var f := FileAccess.open_compressed(Land.at("flora.zst"), FileAccess.READ, FileAccess.COMPRESSION_ZSTD); b = f.get_buffer(f.get_length()); f.close(); body = 4 + 16384 * 8; _scn = get_world_3d().scenario; var noise: Texture2D = load("res://assets/tex/noise.png"); var gm_: Texture2D = load("res://assets/tex/groundmap.png"); var sh: Shader = load("res://shaders/foliage.gdshader")
	var wsh: Shader = load("res://shaders/wood.gdshader"); var wj: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/wood_c.json" if dry else "res://data/wood.json")); var md := {}
	for nm: String in (NAME if not dry else ["juniper", "pinyon", "oak", "silver", "maple"]):
		var m := ShaderMaterial.new()
		if OLD.has(nm): var t: Array = OLD[nm]; m.shader = sh; m.set_shader_parameter("tex", load("res://assets/tex/%s.png" % t[1])); m.set_shader_parameter("ntex", load("res://assets/tex/%s_d.png" % t[1])); m.set_shader_parameter("bark", load("res://assets/tex/%s_bark.jpg" % t[1])); m.set_shader_parameter("groundmap", gm_); m.set_shader_parameter("crown", t[2]); m.set_shader_parameter("mip_bias", -0.5); m.set_shader_parameter("vary", 0.5); m.set_shader_parameter("bark_tri", 1.0 if nm == "cypress" else 0.0); m.set_shader_parameter("sat", 0.92); md[nm] = [load("res://world/%s_0.res" % t[0]), load("res://world/%s_1.res" % t[0]), m]
		else:
			if not ResourceLoader.exists(Land.at("w_%s_0.res" % nm)): md[nm] = md["juniper" if dry else "fir"]; continue
			var tn: Array = TONE[nm]; var c: Color = tn[0]; var tx := nm; var bt: Color = tn[1]; m.shader = wsh; m.set_shader_parameter("tex", load("res://assets/tex/w_%s.png" % tx)); m.set_shader_parameter("ntex", load("res://assets/tex/w_%s_d.png" % tx)); m.set_shader_parameter("bark", load("res://assets/tex/w_%s_bark.jpg" % tx)); m.set_shader_parameter("noise_tex", noise); m.set_shader_parameter("tint", Vector3(c.r, c.g, c.b)); m.set_shader_parameter("sat", c.a); m.set_shader_parameter("btint", Vector3(bt.r, bt.g, bt.b)); m.set_shader_parameter("bscale", tn[2]); m.set_shader_parameter("thin", tn[3]); m.set_shader_parameter("top", float(wj.crown[nm][0]) + float(wj.crown[nm][2])); md[nm] = [load(Land.at("w_%s_0.res" % nm)), load(Land.at("w_%s_1.res" % nm)), m]
	if dry: for nm: String in NAME_C + NAME: if not md.has(nm): md[nm] = md.juniper
	for i in 8: kinds.append([[md[kd[i][0]][0], md[kd[i][1]][0]], [md[kd[i][0]][1], md[kd[i][1]][1]], [md[kd[i][0]][2], md[kd[i][1]][2]], 0])
	size_ = wj.size
	bush = [[[md.oak[1], md.birch[1]], [md.oak[1], md.birch[1]], [md.oak[2], md.birch[2]], 2], [[md.silver[1], md.maple[1]], [md.silver[1], md.maple[1]], [md.silver[2], md.maple[2]], 2]]
	scan = WorldMats.sh("land_scan", {"sa": Land.blk("s_a", true), "sn": Land.blk("s_n", true), "noise_tex": noise})
	if dry: scan.set_shader_parameter("alb", land.tex.alb); scan.set_shader_parameter("dry", 1.0)
	for i in names.size(): var q0: Mesh = load(Land.at(names[i] + "_0.res")); var q1: Mesh = load(Land.at(names[i] + "_1.res")); kinds.append([[q0, q0], [q1, q1], [scan, scan], 1 if i < 10 or (dry and i < 13) else 2])
	if not dry and ResourceLoader.exists(Land.at("w_oak_0.res")): kinds[18] = bush[0]; kinds[19] = bush[1]      # young trees and suckers instead of modelled shrubs
	await get_tree().process_frame; _far(); _grass(noise)
# ---- pictures
func _far() -> void:
	var wf := "res://assets/tex/wood_far_c" if dry else "res://assets/tex/wood_far"
	if not ResourceLoader.exists(wf + ".png"): return      # not part of the public source
	var ix: Image = load(Land.at("ftree_ix.res")); fmat = WorldMats.sh("land_tree_far", {"trees": ImageTexture.create_from_image(load(Land.at("ftree.res"))), "index": ImageTexture.create_from_image(ix), "tex": load(wf + ".png"), "ntex": load(wf + "_n.png"), "vtex": load(wf + "_v.png"), "size": PackedFloat32Array(size_)}); var mo := PackedInt32Array(); var to: Array = []
	for i in 16: mo.append(wnm.find(kd[i >> 1][i & 1]))
	for n: String in wnm: var c: Color = TONE[n][0]; to.append(Vector4(c.r, c.g, c.b, c.a))
	fmat.set_shader_parameter("model", mo); fmat.set_shader_parameter("tone", to); fmat.set_shader_parameter("sel", Vector4(1e9, 1e9, 0, 1000))
	for n: int in [128, 512, 1024, 1900]:
		var V := PackedVector3Array(); var I := PackedInt32Array(); V.resize(n * 4); I.resize(n * 6)
		for q in n:
			for k in 4: V[q * 4 + k] = Vector3(-1.0 if k in [0, 3] else 1.0, 0.0 if k < 2 else 1.0, 0.0)
			var o := q * 4; var j := q * 6; I[j] = o; I[j + 1] = o + 1; I[j + 2] = o + 2; I[j + 3] = o; I[j + 4] = o + 2; I[j + 5] = o + 3
		var a := []; a.resize(Mesh.ARRAY_MAX); a[Mesh.ARRAY_VERTEX] = V; a[Mesh.ARRAY_INDEX] = I; var m := ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a); fm.append([n, m])
	for z in 32:
		for x in 32:
			var n := int(ix.get_pixel(x, z).g); if n < 1: continue
			var lo := 1e9; var hi := -1e9
			for j in 4: for i in 4: var k := ((z * 4 + j) * 128 + x * 4 + i) * 2; lo = minf(lo, land.mm_min[k]); hi = maxf(hi, land.mm_min[k + 1])
			var mi := MeshInstance3D.new(); mi.mesh = fm.filter(func(q): return q[0] >= n)[0][1]; mi.material_override = fmat; mi.position = Vector3(x * 256.0 - 4096.0, 0, z * 256.0 - 4096.0); mi.custom_aabb = AABB(Vector3(-12, lo - 4.0, -12), Vector3(280, hi - lo + 34.0, 280)); mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; mi.set_meta("c", Vector2(x * 256.0 - 3968.0, z * 256.0 - 3968.0)); add_child(mi); far.append(mi)
# ---- grass
func _grass(noise: Texture2D) -> void:
	for k in 3: var m := WorldMats.sh("land_grass" if k == 0 else "land_card", {"card": load("res://assets/tex/meadow.png"), "cardn": load("res://assets/tex/meadow_n.png"), "veg": land.tex.veg, "vegl": land.tex.veg, "ctrl": land.tex.ctrl, "nrm_t": land.tex.nrm, "noise_tex": noise, "dryland": 1.0 if dry else 0.0}); gm.append(m); var mi := MultiMeshInstance3D.new(); mi.material_override = m; mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; mi.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF; mi.layers = 4; add_child(mi); gi.append(mi)
func _tufts(k: int, count: int, tile: float, me: Mesh, fade: Vector2, inner: Vector2, big: float) -> void:
	tl[k] = tile; var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.mesh = me; mm.instance_count = count; var n := int(ceil(sqrt(count))); var st := tile / n; var r := RandomNumberGenerator.new(); r.seed = 9 + k; var B := PackedFloat32Array(); B.resize(count * 12)
	for i in count: var a := r.randf() * TAU; var s := r.randf_range(0.8, 1.3); var c := cos(a) * s; var d := sin(a) * s; var o := i * 12; B[o] = c; B[o + 2] = d; B[o + 3] = (i % n + r.randf()) * st - tile * 0.5; B[o + 5] = s; B[o + 8] = -d; B[o + 10] = c; B[o + 11] = (i / n + r.randf()) * st - tile * 0.5
	mm.buffer = B; gi[k].multimesh = mm; gi[k].custom_aabb = AABB(Vector3(-5000, -100, -5000), Vector3(10000, 1500, 10000)); gm[k].set_shader_parameter("tile", tile); gm[k].set_shader_parameter("fade", fade); gm[k].set_shader_parameter("inner", inner); gm[k].set_shader_parameter("big", big); gi[k].visible = count > 1
## three upright pictures of real meadow grass, crossed
static func card_mesh() -> ArrayMesh:
	var V := PackedVector3Array(); var U := PackedVector2Array(); var U2 := PackedVector2Array(); var N := PackedVector3Array(); var I := PackedInt32Array()
	for k in 3:
		var a := k * PI / 3.0 + 0.2; var d := Vector3(cos(a), 0, sin(a)); var o: Vector3 = Vector3(-d.z, 0, d.x) * [0.10, -0.08, 0.05][k]; var b0 := V.size(); var ln: Vector3 = Vector3(-d.z, 0, d.x) * [0.10, -0.12, 0.08][k]
		for j in 3:
			for q in 2: var y := j * 0.5; V.append(o + d * (q - 0.5) * 0.90 + Vector3.UP * y * 0.45 + ln * y * y); U.append(Vector2(q, y)); U2.append(Vector2(k, 0)); N.append(Vector3(-d.z, 0, d.x))
		for j in 2: var e := b0 + j * 2; I.append_array([e, e + 1, e + 3, e, e + 3, e + 2])
	var A := []; A.resize(Mesh.ARRAY_MAX); A[Mesh.ARRAY_VERTEX] = V; A[Mesh.ARRAY_NORMAL] = N; A[Mesh.ARRAY_TEX_UV] = U; A[Mesh.ARRAY_TEX_UV2] = U2; A[Mesh.ARRAY_INDEX] = I; var m := ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, A); return m
func quality(d: int) -> void:
	lod = d; sel = Vector2(1e9, 1e9); var c: Array = [[3000, 18.0, 10000, 54.0, 9000, 150.0], [9000, 24.0, 26000, 74.0, 26000, 215.0], [22000, 30.0, 62000, 98.0, 64000, 330.0], [44000, 38.0, 120000, 124.0, 130000, 470.0]][d]; var cm := card_mesh()
	_tufts(0, c[0], c[1], Grass.blade_mesh(14 if d > 0 else 10, 0.26, 0.10, 0.30, 0.0032 if d > 1 else 0.0045, 3 if d > 0 else 2), Vector2(c[1] * 0.30, c[1] * 0.49), Vector2(-2, -1), 1.0)
	_tufts(1, c[2], c[3], cm, Vector2(c[3] * 0.34, c[3] * 0.48), Vector2(-2, -1), 1.0); _tufts(2, c[4], c[5], cm, Vector2(c[5] * 0.30, c[5] * 0.48), Vector2(c[3] * 0.27, c[3] * 0.44), 2.1)
	for k in cells: _free(cells[k])
	cells.clear(); far_vis(Vector2(land.sel_p.x, land.sel_p.z) if land.sel_p.x < 1e8 else Vector2.ZERO)
func light(_t: String) -> void: pass
# ---- near cells
func _build(key: int) -> Cell:
	var c := Cell.new(); var cx := key & 127; var cz := key >> 7; c.c = Vector2(cx * 64.0 - 4064.0, cz * 64.0 - 4064.0); var o := b.decode_u32(4 + key * 4); var n := b.decode_u32(4 + 65536 + key * 4); var i := 0; var RS := RenderingServer; var x0 := cx * 64.0 - 4096.0; var z0 := cz * 64.0 - 4096.0
	while i < n:
		var p := body + (o + i) * 10; var k := b[p + 6]; var j := i
		while j < n and b[body + (o + j) * 10 + 6] == k: j += 1
		if k < 8 or (kinds[k][2][0] as ShaderMaterial).shader != scan.shader:
			_wood(c, k, 0, o, i, j, x0, z0); _wood(c, k, 1, o, i, j, x0, z0); i = j; continue
		var B := PackedFloat32Array(); B.resize((j - i) * 12); var rock := k >= 8 and k < 18; var q := 0; var lo := 1e9; var hi := -1e9
		for e in range(i, j):
			p = body + (o + e) * 10; var x := x0 + b.decode_u16(p) / 1024.0; var z := z0 + b.decode_u16(p + 2) / 1024.0; var y := b.decode_u16(p + 4) * (1600.0 / 65535.0) - 150.0; var s := b[p + 7] / 64.0; var a := b[p + 8] * 0.02454369; lo = minf(lo, y); hi = maxf(hi, y)
			if rock:
				var gx := (land.height(x + 1.5, z) - land.height(x - 1.5, z)) / 3.0; var gz := (land.height(x, z + 1.5) - land.height(x, z - 1.5)) / 3.0; var t := b[p + 9]; var up := Vector3(-gx * 0.8 + ((t & 15) - 7.5) * 0.02, 1.0, -gz * 0.8 + ((t >> 4) - 7.5) * 0.02).normalized(); var fw := Vector3(sin(a), 0, cos(a)); var rt := up.cross(fw).normalized(); fw = rt.cross(up); y -= ((0.13 if k != 16 else 0.05) if not dry else (0.24 if k < 13 else 0.05)) * s
				B[q] = rt.x * s; B[q + 1] = up.x * s; B[q + 2] = fw.x * s; B[q + 3] = x; B[q + 4] = rt.y * s; B[q + 5] = up.y * s; B[q + 6] = fw.y * s; B[q + 7] = y; B[q + 8] = rt.z * s; B[q + 9] = up.z * s; B[q + 10] = fw.z * s; B[q + 11] = z
			else:
				var cs := cos(a) * s; var sn := sin(a) * s; B[q] = cs; B[q + 2] = sn; B[q + 3] = x; B[q + 5] = s; B[q + 7] = y - 0.12 * minf(s, 1.0) if k < 8 else y - 0.03; B[q + 8] = -sn; B[q + 10] = cs; B[q + 11] = z
			q += 12
		var K: Array = kinds[k]; var mm := RS.multimesh_create(); RS.multimesh_allocate_data(mm, j - i, RS.MULTIMESH_TRANSFORM_3D); RS.multimesh_set_mesh(mm, K[1][0].get_rid()); RS.multimesh_set_buffer(mm, B); var it := RS.instance_create2(mm, _scn); RS.instance_geometry_set_material_override(it, K[2][0].get_rid()); RS.instance_geometry_set_cast_shadows_setting(it, RS.SHADOW_CASTING_SETTING_OFF); RS.instance_set_layer_mask(it, 1 if k < 8 else 4); RS.instance_set_custom_aabb(it, AABB(Vector3(x0 - 7, lo - 3, z0 - 7), Vector3(78, hi - lo + (32.0 if k < 8 else 7.0), 78))); RS.instance_set_visible(it, false); c.g.append([mm, it, k, 1, int(K[3]), 0]); i = j
	return c
func _wood(c: Cell, k: int, w: int, o: int, i: int, j: int, x0: float, z0: float) -> void:
	var B := PackedFloat32Array(); B.resize((j - i) * 12); var q := 0; var lo := 1e9; var hi := -1e9; var RS := RenderingServer; var small := 0.155 if k > 8 else 1.0
	for e in range(i, j):
		var p := body + (o + e) * 10
		if (b[p + 8] & 1) != w: continue
		var y := b.decode_u16(p + 4) * (1600.0 / 65535.0) - 150.0; var s := b[p + 7] / 64.0 * small; var a := b[p + 8] * 0.02454369; var cs := cos(a) * s; var sn := sin(a) * s; lo = minf(lo, y); hi = maxf(hi, y); B[q] = cs; B[q + 2] = sn; B[q + 3] = x0 + b.decode_u16(p) / 1024.0; B[q + 5] = s; B[q + 7] = y - 0.12 * minf(s, 1.0); B[q + 8] = -sn; B[q + 10] = cs; B[q + 11] = z0 + b.decode_u16(p + 2) / 1024.0; q += 12
	if q == 0: return
	B.resize(q); var K: Array = kinds[k]; var mm := RS.multimesh_create(); RS.multimesh_allocate_data(mm, q / 12, RS.MULTIMESH_TRANSFORM_3D); RS.multimesh_set_mesh(mm, K[1][w].get_rid()); RS.multimesh_set_buffer(mm, B); var it := RS.instance_create2(mm, _scn); RS.instance_geometry_set_material_override(it, K[2][w].get_rid()); RS.instance_geometry_set_cast_shadows_setting(it, RS.SHADOW_CASTING_SETTING_OFF); RS.instance_set_layer_mask(it, 1); RS.instance_set_custom_aabb(it, AABB(Vector3(x0 - 9, lo - 3, z0 - 9), Vector3(82, hi - lo + 34.0, 82))); RS.instance_set_visible(it, false); c.g.append([mm, it, k, 1, int(K[3]), w])
func _free(c: Cell) -> void:
	for g in c.g: RenderingServer.free_rid(g[1]); RenderingServer.free_rid(g[0])
func _exit_tree() -> void:
	for k in cells: _free(cells[k])
	for k in sol: PhysicsServer3D.free_rid(sol[k][0])
	for s in shp.values(): PhysicsServer3D.free_rid(s)
# ---- trunks and boulders are solid, but only around those who drive
const TRUNK := [0.28, 0.22, 0.34, 0.26, 0.30, 0.14, 0.26, 0.24]; const ROCK := [0.55, 0.62, 1.05, 0.40, 1.0, 0.85, 0.95, 0.0, 0.0, 0.42]
var sol := {}; var shp := {}; var _st := 0
func _shape(r: float, rock: bool) -> RID:
	var k := Vector2i(roundi(r * 20.0), 1 if rock else 0)
	if not shp.has(k):
		var s: RID
		if rock: s = PhysicsServer3D.sphere_shape_create(); PhysicsServer3D.shape_set_data(s, k.x / 20.0)
		else: s = PhysicsServer3D.cylinder_shape_create(); PhysicsServer3D.shape_set_data(s, {"radius": maxf(k.x / 20.0, 0.05), "height": 6.0})
		shp[k] = s
	return shp[k]
func _solid(key: int) -> void:
	var ps := PhysicsServer3D; var bd := ps.body_create(); ps.body_set_mode(bd, PhysicsServer3D.BODY_MODE_STATIC); ps.body_set_collision_layer(bd, 2); ps.body_set_collision_mask(bd, 0); var o := b.decode_u32(4 + key * 4); var n := b.decode_u32(4 + 65536 + key * 4); var x0 := (key & 127) * 64.0 - 4096.0; var z0 := (key >> 7) * 64.0 - 4096.0
	for e in n:
		var p := body + (o + e) * 10; var k := b[p + 6]; if k > 17: break
		var s := b[p + 7] / 64.0; var y := b.decode_u16(p + 4) * (1600.0 / 65535.0) - 150.0; var x := x0 + b.decode_u16(p) / 1024.0; var z := z0 + b.decode_u16(p + 2) / 1024.0
		if k < 8: ps.body_add_shape(bd, _shape(TRUNK[k] * s, false), Transform3D(Basis(), Vector3(x, y + 2.6, z)))
		elif radii[k - 8] * s > 0.42: var r: float = radii[k - 8] * s; ps.body_add_shape(bd, _shape(r, true), Transform3D(Basis(), Vector3(x, y + r * 0.35, z)))
	ps.body_set_space(bd, get_world_3d().space); sol[key] = [bd, _st]
func solids(racers: Array, f: Node3D, v: Vector3) -> void:
	_st += 1; if _st % 6 != 0: return
	for r in racers:
		if not is_instance_valid(r): continue
		var q: Vector3 = r.global_position
		for w in ([Vector3.ZERO, v * 1.1] if r == f else [Vector3.ZERO]):
			for d in [Vector2(-22, -22), Vector2(22, -22), Vector2(-22, 22), Vector2(22, 22)]:
				var i := floori((q.x + w.x + d.x + 4096.0) / 64.0); var j := floori((q.z + w.z + d.y + 4096.0) / 64.0); if i < 0 or j < 0 or i > 127 or j > 127: continue
				var k := j * 128 + i; if sol.has(k): sol[k][1] = _st
				else: _solid(k)
	if _st % 180 == 0: for k in sol.keys(): if _st - int(sol[k][1]) > 400: PhysicsServer3D.free_rid(sol[k][0]); sol.erase(k)
var _n := 0; var _todo: Array = []; var _next := Vector2.ZERO
func _keys(p: Vector2, r: float) -> Array:
	var L := []; var i0 := clampi(floori((p.x - r + 4096.0) / 64.0), 0, 127); var i1 := clampi(floori((p.x + r + 4096.0) / 64.0), 0, 127); var j0 := clampi(floori((p.y - r + 4096.0) / 64.0), 0, 127); var j1 := clampi(floori((p.y + r + 4096.0) / 64.0), 0, 127)
	for j in range(j0, j1 + 1): for i in range(i0, i1 + 1): if Vector2(i * 64.0 - 4064.0, j * 64.0 - 4064.0).distance_to(p) < r: L.append(j * 128 + i)
	return L
func _commit(p: Vector2) -> void:
	sel = p; _n += 1; var R: Array = REACH[lod]; var r0: float = R0[lod]; var RS := RenderingServer
	for k: int in _keys(p, maxf(R[0], R[3])):
		if not cells.has(k): cells[k] = _build(k)
		var c: Cell = cells[k]; c.used = _n; var d: float = c.c.distance_to(p); var l := 0 if d < r0 + 20.0 else 1
		for g in c.g:
			var on: bool = d < [R[0], R[3], R[1]][g[4]]; RS.instance_set_visible(g[1], on)
			if on and g[3] != l: g[3] = l; RS.multimesh_set_mesh(g[0], kinds[g[2]][l][g[5]].get_rid())
	for k in cells.keys():
		var c: Cell = cells[k]
		if c.used != _n:
			if c.used == _n - 1: for g in c.g: RS.instance_set_visible(g[1], false)
			if c.c.distance_to(p) > maxf(R[0], R[3]) + 260.0: _free(c); cells.erase(k)
	if fmat: fmat.set_shader_parameter("sel", Vector4(p.x, p.y, R[0], R[2]))
	land.tmat.set_shader_parameter("wood_d", Vector2(R[2] * 0.62, R[2] * 0.96))
func far_vis(p: Vector2) -> void: var r: float = REACH[lod][2] + 190.0; for mi in far: mi.visible = p.distance_to(mi.get_meta("c")) < r
var _fp := Vector2(1e9, 1e9); var _q: Array = []; var _qp := Vector2(1e9, 1e9)
func tick(c: Vector3, _dt: float) -> void:
	var p := Vector2(c.x, c.z); if p.distance_to(sel) > 160.0: _commit(p); _q = []; _qp = p
	elif p.distance_to(sel) > 9.0: _commit(p)
	# cells just outside the circle are prepared one at a time, nearest first
	if p.distance_to(_qp) > 24.0: _qp = p; _q = _keys(p, maxf(REACH[lod][0], REACH[lod][3]) + 90.0).filter(func(k): return not cells.has(k)); _q.sort_custom(func(a, d): return _kd(a, p) > _kd(d, p))
	if _q.size(): var k: int = _q.pop_back(); if not cells.has(k): cells[k] = _build(k); cells[k].used = 0
	if p.distance_to(_fp) > 40.0: _fp = p; far_vis(p)
	var cam := get_viewport().get_camera_3d()
	if cam: var f := -cam.global_basis.z; var fl := Vector2(f.x, f.z).normalized(); for i in 3: if gi[i].visible: var t: float = tl[i]; gm[i].set_shader_parameter("cam", c + Vector3(fl.x, 0, fl.y) * t * (0.24 if i == 0 else 0.20))
func _kd(k: int, p: Vector2) -> float: return Vector2((k & 127) * 64.0 - 4064.0, (k >> 7) * 64.0 - 4064.0).distance_squared_to(p)
