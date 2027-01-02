class_name Gates
extends Node3D
## Steel arches where one country ends and the next begins. In the canyon the road simply leads out; on the loops of the others you stop below the arch.
const LOOP := {"city": [["marina", 92, "canyon"]], "land": [["coast", 76, "canyon"]]}
var w: World; var region := ""; var L: Array = []; var t := 0.0; var busy := false; var main: Node
func setup(world: World, r: String) -> void:
	w = world; region = r; main = get_tree().get_first_node_in_group("main")
	if r == "canyon":
		var G: Dictionary = (w as Land).info.gates; for k in G: var g: Array = G[k]; _arch(Vector3(g[0], g[1], g[2]), Vector3(g[3], 0, g[4]), 4.5, k, true)
	else:
		for g in LOOP[r]: var tr := Track.make(g[0]); var x := tr.xf(float(g[1]), 0.0, 0.0); _arch(x.origin, -x.basis.z, tr.w[g[1]] + 0.35, g[2], false)
func _arch(p: Vector3, d: Vector3, hw: float, to: String, out: bool) -> void:
	var n := Node3D.new(); add_child(n); n.transform = Transform3D(Basis.looking_at(d, Vector3.UP), p); var m := StandardMaterial3D.new(); m.albedo_color = Color(0.11, 0.115, 0.125); m.metallic = 0.5; m.roughness = 0.45; var b := StaticBody3D.new(); b.collision_layer = 2; b.collision_mask = 0; b.set_meta("surface", "wall"); n.add_child(b); var s := hw + 1.9; var H := 6.3
	for q in [[Vector3(-s, H * 0.5 - 0.6, 0), Vector3(0.55, H + 1.2, 0.75)], [Vector3(s, H * 0.5 - 0.6, 0), Vector3(0.55, H + 1.2, 0.75)], [Vector3(0, H + 0.95, 0), Vector3(s * 2.0 + 0.55, 1.9, 0.5)]]:
		var mi := MeshInstance3D.new(); var bx := BoxMesh.new(); bx.size = q[1]; mi.mesh = bx; mi.material_override = m; mi.position = q[0]; mi.visibility_range_end = 1400.0; n.add_child(mi); var c := CollisionShape3D.new(); var sh := BoxShape3D.new(); sh.size = q[1]; c.shape = sh; c.position = q[0]; b.add_child(c)
	var em := StandardMaterial3D.new(); em.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; em.albedo_color = Color(2.6, 1.5, 0.45)
	for x in [-s + 0.30, s - 0.30]: for z in [-0.39, 0.39]: var mi := MeshInstance3D.new(); var bx := BoxMesh.new(); bx.size = Vector3(0.05, H - 0.6, 0.03); mi.mesh = bx; mi.material_override = em; mi.position = Vector3(x, H * 0.5, z); mi.visibility_range_end = 700.0; n.add_child(mi)
	for sd in [1.0, -1.0]: var l := Label3D.new(); l.text = Loc.up("r_" + to) if sd > 0.0 or not out else Loc.up("r_" + region); l.font = Kit.font(700); l.font_size = 120; l.pixel_size = minf(0.0085, (s * 2.0 - 1.0) / maxf(Kit.font(700).get_string_size(l.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 120).x, 1.0)); l.modulate = Color(1.25, 1.2, 1.1); l.outline_size = 0; l.shaded = false; l.double_sided = false; n.add_child(l); l.position = Vector3(0, H + 0.98, -0.27 * sd); l.rotation.y = PI if sd > 0.0 else 0.0; l.visibility_range_end = 900.0
	L.append({"p": p, "d": d, "w": hw + 2.0, "to": to, "out": out})
## where somebody who comes from that country enters this one
static func entry(r: String, from: String) -> Transform3D:
	var p := Vector3.ZERO; var d := Vector3.FORWARD
	if r == "canyon": var g: Array = JSON.parse_string(FileAccess.get_file_as_string("res://data/canyon.json")).gates.get(from, [0, 0, 0, 0, 1]); p = Vector3(g[0], g[1], g[2]); d = Vector3(g[3], 0, g[4])
	else: var g: Array = LOOP[r][0]; var x := Track.make(g[0]).xf(float(g[1]) + 10.0, 1.6, 0.04); return x
	return Transform3D(Basis.looking_at(d, Vector3.UP), p + d * 16.0 + Vector3.UP * 0.25)
func _process(dt: float) -> void:
	if busy or main == null or main.get("race") == null or not is_instance_valid(main.race) or main.race.cfg.mode != "free" or main.busy or not is_instance_valid(w.follow): return
	var v := w.follow as Vehicle; if v == null: return
	var near := false
	for g in L:
		var q: Vector3 = v.global_position - g.p; if q.length() > 40.0: continue
		var a: float = q.dot(g.d); var s: float = absf(q.dot(Vector3(-g.d.z, 0, g.d.x)))
		if g.out: if a < -1.0 and s < g.w + 6.0: _go(g.to); return
		elif absf(a) < 6.0 and s < g.w:
			near = true; if v.speed < 1.2: t += dt; if t > 1.6: _go(g.to); return
			if main.hud and fmod(t, 1.0) < 0.02 and v.speed < 14.0: main.hud.note("%s  →  %s" % [Loc.t("gate"), Loc.t("r_" + g.to)], Kit.ACC2); t += 0.021
	if not near: t = 0.0
func _go(to: String) -> void: busy = true; var e: Dictionary = main.last_e.duplicate(); e.region = to; e.track = {"land": "coast", "canyon": "skyway", "city": "marina"}[to]; var x := entry(to, region); e.spawn = x; main.start_race(e)
