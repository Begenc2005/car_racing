class_name Cliffs
extends Node3D
## Scanned rock faces on the slopes. One multimesh per kind and cell; the level of detail follows the nearest edge of the cell.
const P := "res://world/land/"
const NEAR := [0.0, 10.0, 20.0, 38.0]; const MID := [45.0, 80.0, 120.0, 220.0]; const FAR := [350.0, 520.0, 800.0, 1300.0]
class G:
	var it: RID; var mm: RID; var k := 0; var lo := Vector3.ZERO; var hi := Vector3.ZERO; var l := -2; var m := 1.0
var gs: Array = []; var me: Array = []; var mat: ShaderMaterial; var lod := 1; var _i := 0; var buf: PackedByteArray; var cells: Array = []; var shp: Array = []; var sol := {}; var _s := 0
func setup(land: Land) -> void:
	if not FileAccess.file_exists(P + "cliffs.bin") or not ResourceLoader.exists(P + "cliff00_0.res"): return      # the scans are not part of the public source
	var J: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/land_cliffs.json")); buf = FileAccess.get_file_as_bytes(P + "cliffs.bin"); cells = J.cells; var roles: String = J.roles; var low := int(Game.g("detail")) < 2
	mat = WorldMats.sh("land_cliff", {"ca": Land.blk("c_a", low), "cn": Land.blk("c_n", low), "ga": land.ga, "gn": land.gn, "noise_tex": load("res://assets/tex/noise.png")})
	for k in roles.length(): me.append([load(P + "cliff%02d_0.res" % k), load(P + "cliff%02d_1.res" % k), load(P + "cliff%02d_2.res" % k)]); shp.append(RID())
	var RS := RenderingServer; var sc := get_world_3d().scenario
	for c in cells:
		var g := G.new(); g.k = int(c.k); var n := int(c.n); g.mm = RS.multimesh_create(); RS.multimesh_allocate_data(g.mm, n, RS.MULTIMESH_TRANSFORM_3D); RS.multimesh_set_mesh(g.mm, me[g.k][2].get_rid()); RS.multimesh_set_buffer(g.mm, buf.slice(int(c.off), int(c.off) + n * 48).to_float32_array())
		g.it = RS.instance_create2(g.mm, sc); RS.instance_geometry_set_material_override(g.it, mat.get_rid()); RS.instance_set_transform(g.it, Transform3D(Basis(), Vector3(c.o[0], 0, c.o[1]))); RS.instance_set_visible(g.it, false); RS.instance_geometry_set_cast_shadows_setting(g.it, RS.SHADOW_CASTING_SETTING_OFF); var o := Vector3(c.o[0], 0, c.o[1])
		g.lo = o + Vector3(c.lo[0], c.lo[1], c.lo[2]); g.hi = o + Vector3(c.hi[0], c.hi[1], c.hi[2]); g.m = 3.2 if roles[g.k] == "m" else 1.0; gs.append(g)
func quality(d: int) -> void: lod = d; for g in gs: g.l = -2
func _lod(g: G, p: Vector3) -> void:
	var d := (p - p.clamp(g.lo, g.hi)).length() / g.m; var l := 0 if d < NEAR[lod] else (1 if d < MID[lod] else (2 if d < FAR[lod] else -1))
	if l == g.l: return
	var RS := RenderingServer; RS.instance_set_visible(g.it, l >= 0); g.l = l
	if l >= 0: RS.multimesh_set_mesh(g.mm, me[g.k][l].get_rid()); RS.instance_geometry_set_cast_shadows_setting(g.it, RS.SHADOW_CASTING_SETTING_ON if l < 2 and lod > 1 else RS.SHADOW_CASTING_SETTING_OFF)
func tick(p: Vector3, all := false) -> void:
	var n := gs.size(); var m := n if all else mini(n, 260)
	if n == 0: return
	for q in m: _lod(gs[_i], p); _i = (_i + 1) % n
## rock is hard: the coarse mesh is solid, but only around those who drive
var _gr := {}
func solids(racers: Array) -> void:
	_s += 1; if _s % 7 != 0: return
	for r in racers:
		if not is_instance_valid(r): continue
		var q: Vector3 = r.global_position + r.linear_velocity * 0.6
		if _gr.is_empty():
			for i in gs.size():
				var h: G = gs[i]
				for cz in range(floori((h.lo.z - 22.0) / 128.0), floori((h.hi.z + 22.0) / 128.0) + 1):
					for cx in range(floori((h.lo.x - 22.0) / 128.0), floori((h.hi.x + 22.0) / 128.0) + 1): var kk := Vector2i(cx, cz); var pa: Array = _gr.get_or_add(kk, []); pa.append(i)
		for i: int in _gr.get(Vector2i(floori(q.x / 128.0), floori(q.z / 128.0)), []):
			var g: G = gs[i]; if q.x < g.lo.x - 22.0 or q.x > g.hi.x + 22.0 or q.z < g.lo.z - 22.0 or q.z > g.hi.z + 22.0: continue
			if sol.has(i): sol[i][1] = _s; continue
			_solid(i)
	if _s % 210 == 0: for i in sol.keys(): if _s - int(sol[i][1]) > 500: PhysicsServer3D.free_rid(sol[i][0]); sol.erase(i)
func _solid(i: int) -> void:
	var g: G = gs[i]; var c: Dictionary = cells[i]; var ps := PhysicsServer3D
	if not shp[g.k].is_valid(): shp[g.k] = ps.concave_polygon_shape_create(); ps.shape_set_data(shp[g.k], {"faces": (me[g.k][2] as Mesh).get_faces(), "backface_collision": false})
	var bd := ps.body_create(); ps.body_set_mode(bd, PhysicsServer3D.BODY_MODE_STATIC); ps.body_set_collision_layer(bd, 2); ps.body_set_collision_mask(bd, 0); var o := Vector3(c.o[0], 0, c.o[1]); var f := buf.slice(int(c.off), int(c.off) + int(c.n) * 48).to_float32_array()
	for e in int(c.n): var q := e * 12; ps.body_add_shape(bd, shp[g.k], Transform3D(Vector3(f[q], f[q + 4], f[q + 8]), Vector3(f[q + 1], f[q + 5], f[q + 9]), Vector3(f[q + 2], f[q + 6], f[q + 10]), Vector3(f[q + 3], f[q + 7], f[q + 11]) + o))
	ps.body_set_space(bd, get_world_3d().space); sol[i] = [bd, _s]
func _exit_tree() -> void:
	for g in gs: RenderingServer.free_rid(g.it); RenderingServer.free_rid(g.mm)
	for i in sol: PhysicsServer3D.free_rid(sol[i][0])
	for s in shp: if s.is_valid(): PhysicsServer3D.free_rid(s)
	gs.clear(); sol.clear(); shp.clear()
