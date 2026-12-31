class_name Ghost
extends Node3D
## Hologram of the best lap: records every lap of the player and lets the fastest one drive along.
var race: Race; var vis: CarVisual; var data := {}; var P := PackedFloat32Array(); var key := ""; var rec := PackedFloat32Array(); var acc := 0.0; var lap := -99; var delta := 0.0; var has := false; var live := false; var i0 := 0; var omega := 0.0
const K := 10      # time, position, rotation, steering, progress along the lap
const HZ := 20.0
static func file(k: String) -> String: return "user://ghosts/%s.dat" % k
func setup(r: Race) -> Ghost:
	race = r; key = "%s_%s" % [race.track.id, "w" if race.world.env.lvl > 0.7 else "d"]
	if FileAccess.file_exists(file(key)): var f := FileAccess.open_compressed(file(key), FileAccess.READ, FileAccess.COMPRESSION_ZSTD); if f: var q = f.get_var(); if q is Dictionary and q.has("p") and q.get("n", 0) == race.track.n: data = q; P = data.p; has = P.size() >= K * 20
	if has and CarLibrary.CARS.has(data.car):
		vis = CarVisual.new(); vis.setup(data.car, {"paint": Color(0.1, 0.4, 0.9), "finish": 0}); add_child(vis); var m := ShaderMaterial.new(); m.shader = load("res://shaders/ghost.gdshader")
		for n in vis.find_children("*", "MeshInstance3D", true, false): n.material_override = m; n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; for s in (n.mesh.get_surface_count() if n.mesh else 0): n.set_surface_override_material(s, null)
		if vis.has_method("shadow_off"): vis.call("shadow_off")
		vis.visible = false
	return self
func _physics_process(dt: float) -> void:
	if race.state != Race.S.RUN and race.state != Race.S.DONE or race.rec and race.rec.mode != Recorder.OFF: return
	var i: Dictionary = race.info[race.player]; if i.done and lap == -99: return
	if i.lap != lap:
		if lap >= 0 and i.lap == lap + 1 and rec.size() > K * 30: _keep(float(i.last), lap)
		lap = i.lap; rec = PackedFloat32Array(); acc = 1.0; i0 = 0
	if lap < 0 or i.done: return
	acc += dt * HZ
	if acc >= 1.0: acc -= 1.0; var x := race.player.global_transform; var q := x.basis.orthonormalized().get_rotation_quaternion(); rec.append_array([i.lap_t, x.origin.x, x.origin.y, x.origin.z, q.x, q.y, q.z, q.w, race.player.steer, i.f])
func _keep(t: float, _lap: int) -> void:
	if t < 5.0 or has and t >= float(data.t): return
	data = {"t": t, "car": race.info[race.player].id, "p": rec, "n": race.track.n}; DirAccess.make_dir_recursive_absolute("user://ghosts"); var f := FileAccess.open_compressed(file(key), FileAccess.WRITE, FileAccess.COMPRESSION_ZSTD); if f: f.store_var(data); f.close()
	race.event.emit("ghost_best", {"time": t})
## after a rewind the part of the lap that never happened is taken out of the record
func rewind(t: float) -> void:
	while rec.size() >= K and rec[rec.size() - K] > t: rec.resize(rec.size() - K)
	i0 = 0
func _process(dt: float) -> void:
	live = false
	if vis == null: return
	var i: Dictionary = race.info[race.player]
	if race.state != Race.S.RUN or int(i.lap) < 0 or i.done: vis.visible = false; return
	var t: float = i.lap_t; var n := P.size() / K
	if t < P[i0 * K]: i0 = 0
	while i0 < n - 2 and P[(i0 + 1) * K] <= t: i0 += 1
	var a := i0 * K; var b := a + K; var u := clampf((t - P[a]) / maxf(P[b] - P[a], 0.001), 0.0, 1.0)
	var p := Vector3(P[a + 1], P[a + 2], P[a + 3]).lerp(Vector3(P[b + 1], P[b + 2], P[b + 3]), u); var q := Quaternion(P[a + 4], P[a + 5], P[a + 6], P[a + 7]); var q2 := Quaternion(P[b + 4], P[b + 5], P[b + 6], P[b + 7]); if q.dot(q2) < 0.0: q2 = -q2
	vis.global_transform = Transform3D(Basis(q.slerp(q2, u).normalized()), p); var v := Vector3(P[b + 1] - P[a + 1], 0, P[b + 3] - P[a + 3]).length() / maxf(P[b] - P[a], 0.01); omega = v / 0.34; vis.animate(dt, P[a + 8], [omega, omega, omega, omega], [0.0, 0.0, 0.0, 0.0]); vis.visible = t < P[(n - 1) * K] + 1.0 and p.distance_squared_to(race.cam.global_position) > 9.0; live = true
	# how far ahead or behind: the time the hologram needed to get to where the player is now
	var f: float = i.f; var lo := 0; var hi := n - 1
	while lo < hi:
		var m := (lo + hi) / 2
		if P[m * K + 9] < f: lo = m + 1
		else: hi = m
	if lo > 0 and lo < n: var f0 := P[(lo - 1) * K + 9]; var f1 := P[lo * K + 9]; var w := clampf((f - f0) / maxf(f1 - f0, 0.001), 0.0, 1.0); delta = lerpf(delta, t - lerpf(P[(lo - 1) * K], P[lo * K], w), 1.0 - exp(-dt * 8.0))
