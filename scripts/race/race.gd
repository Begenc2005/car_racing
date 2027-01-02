class_name Race
extends Node3D
## Runs an event: grid, countdown, laps, positions, opponents, pickups, knockouts, scoring and results.
signal event(kind: String, data: Dictionary)
signal finished(result: Dictionary)
enum S { IDLE, INTRO, COUNT, RUN, DONE }
var fired := false
var world: World; var cfg := {}; var track: Track; var state := S.IDLE; var racers: Array[Vehicle] = []; var info := {}; var ai: Array[AIDriver] = []; var player: Vehicle; var cam: ChaseCam; var skids: Skids; var feat: Node3D
var t_state := 0.0; var t_race := 0.0; var laps := 2; var score := 0.0; var knock := 0; var order: Array = []; var elim_t := 0.0; var chain := 0.0; var chain_mul := 1; var air_best := 0.0; var countdown := 4; var slow := 1.0; var wrong_t := 0.0; var fxs: Array[CarFX] = []; var pick: Array = []; var auto_player: AIDriver; var last_place := 0; var near_cd := 0.0; var time_limit := 0.0; var dt_acc := 0
## showroom colours, spread so that no two rivals look alike
const RIVALS := [Color(0.38, 0.010, 0.012), Color(0.055, 0.058, 0.064), Color(0.70, 0.70, 0.68), Color(0.66, 0.15, 0.010), Color(0.010, 0.030, 0.15), Color(0.42, 0.43, 0.45), Color(0.008, 0.095, 0.045), Color(0.74, 0.44, 0.012), Color(0.009, 0.010, 0.012), Color(0.15, 0.006, 0.020), Color(0.005, 0.12, 0.15), Color(0.27, 0.14, 0.05), Color(0.24, 0.38, 0.020)]
const AI_NAMES := ["K. Arslan", "M. Volkov", "A. Nury", "J. Hale", "S. Okada", "L. Ferri", "D. Baýram", "E. Lindt", "R. Castro", "T. Demir", "N. Orlova", "B. Kaya"]
var rec: Recorder; var ghost: Ghost
func setup(w: World, c: Dictionary, camera: ChaseCam) -> void:
	world = w; cfg = c; cam = camera; skids = Skids.new(); add_child(skids); feat = Node3D.new(); add_child(feat)
	var free: bool = c.mode == "free"; track = Track.make(c.get("track", "marina")); laps = int(c.get("laps", 2)); time_limit = float(c.get("limit", 0.0))
	world.tidy(); world.set_time(c.get("time", "day"), c.get("wet", false), c.get("damp", false)); var night: float = SkyEnv.P[c.get("time", "day")].night; var wet := world.env.lvl
	var no := int(c.get("opponents", 0)); player = _car(c.car, true); var slot := no       # player starts at the back
	for i in no:
		var pool: Array = c.get("pool", CarLibrary.ORDER); var r := RandomNumberGenerator.new(); r.seed = hash(str(c.get("seed", 1)) + str(i)); var id: String = pool[i % pool.size()]; var o := {"id": id, "up": c.get("ai_up", [0, 0, 0, 0]), "paint": RIVALS[(i * 5 + int(c.get("seed", 1))) % RIVALS.size()], "finish": [0, 0, 0, 1, 3, 0][(i + int(c.get("seed", 1))) % 6]}
		var a := _car(o, false); a.grip_mul = 1.06; info[a].name = AI_NAMES[(i * 5 + int(c.get("seed", 1))) % AI_NAMES.size()]; info[a].slot = i; var sk := clampf(float(c.get("skill", 0.6)) + 0.10 * (1.0 - float(i) / maxf(no - 1, 1)) - 0.05, 0.05, 1.0); ai.append(AIDriver.new(a, track, sk, i * 77 + int(c.get("seed", 1)))); ai.back().ramps = track.raw.ramps if c.mode != "drift" else []
	info[player].slot = slot; info[player].name = c.get("player_name", "YOU")
	for r in racers:
		var s: int = info[r].slot; var f := float(track.n) - (6.0 + s * 8.0) / track.step; var hw := track.w[int(f) % track.n]; var lat := (hw * 0.42) * (1.0 if s % 2 == 0 else -1.0); var x := track.xf(f, lat, 0.04)
		if free: x = c.spawn if c.has("spawn") else track.xf(8.0, 0.0, 0.04)
		r.place(x); r.enabled = free; info[r].f = f; info[r].lap = -1 if not free else 0
	for r in racers: fxs[racers.find(r)].set_env(night, wet)
	if not free: _features()
	world.follow = player; world.traffic.focus = player; world.traffic.racers = racers; var ed := {}
	if not free: for j in track.raw.junc: ed[int(j[1])] = true; ed[int(j[3])] = true
	world.traffic.close_lanes(track.raw.ramps.map(func(r): return track.at(float(r[0]), float(r[1]))) if not free and c.mode != "drift" else []); world.traffic.set_route(ed); world.traffic.near = 60.0 if free else 120.0; world.traffic.populate(int(c.get("traffic", 14))); world.traffic.reset()
	world.life.start(track if not free else null)
	cam.v = player; cam.others = racers; cam.seat(self); cam.snap(); state = S.RUN if free else S.INTRO; t_state = 0.0
	rec = Recorder.new(); add_child(rec); rec.setup(self)
	if not free and int(Game.s.get("ghost", 1)) == 1 and c.mode in ["race", "time"] and (c.mode == "time" or no == 0): ghost = Ghost.new(); add_child(ghost); ghost.setup(self); rec.rewound.connect(func(_l): ghost.rewind(float(info[player].lap_t)))
	if free: player.enabled = true; event.emit("go", {})
func _car(o: Dictionary, pl: bool) -> Vehicle:
	var v := Vehicle.new(); add_child(v); v.setup(o.id, o); v.ai = not pl; v.arcade = true if not pl else cfg.get("arcade", true); v.feel = int(Game.s.arcade) if pl else 2; racers.append(v); info[v] = {"f": 0.0, "lap": 0, "prog": 0.0, "best": 0.0, "lap_t": 0.0, "last": 0.0, "done": false, "time": 0.0, "out": false, "off": 0.0, "slot": 0, "name": "", "id": o.id, "player": pl}
	var q := clampi(int(Game.g("detail")), 0, 3); v.vis.set_lod(([1.5, 1.7, 2.0, 3.0] if pl else [0.55, 0.7, 1.0, 2.0])[q])
	v.dmg_on = int(Game.s.get("mdmg", 1)) > 0 and cfg.mode != "drift"; v.dmg_k = 1.0 if int(Game.s.get("mdmg", 1)) > 1 else 0.42; if pl: v.broke.connect(func(k): event.emit("broke", {"k": k}))
	var f := CarFX.new(); add_child(f); f.setup(v, skids, pl, racers.size()); fxs.append(f); v.hit.connect(_on_hit.bind(v)); v.wrecked.connect(_on_wreck.bind(v))
	if pl: v.landed.connect(_on_land); v.nitro_level.connect(func(l): event.emit("nitro", {"level": l}))
	return v
func _solid(mesh: Mesh, mat: Material, x: Transform3D, shp: Shape3D, layer: int, off := Vector3.ZERO, surf := "wall") -> void:
	var b := StaticBody3D.new(); b.collision_layer = layer; b.collision_mask = 0; b.set_meta("surface", surf); var mi := MeshInstance3D.new(); mi.mesh = mesh; mi.material_override = mat; b.add_child(mi); var cs := CollisionShape3D.new(); cs.shape = shp; cs.position = off; b.add_child(cs); feat.add_child(b); b.global_transform = x
func _features() -> void:
	var pm := world.props.prop_mat; var d: Dictionary = track.raw
	# barricades
	var s: Node = load("res://assets/props/barrier.glb").instantiate(); var bm: MeshInstance3D = s.find_children("*", "MeshInstance3D", true, false)[0]; var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.mesh = bm.mesh; mm.instance_count = d.bars.size(); var body := StaticBody3D.new(); body.collision_layer = 2; body.set_meta("surface", "wall"); feat.add_child(body); var bs := BoxShape3D.new(); bs.size = Vector3(1.66, 1.6, 0.6)
	for i in d.bars.size(): var b: Array = d.bars[i]; var x := Transform3D(Basis(Vector3.UP, b[3]), Vector3(b[0], b[1] - 0.02, b[2])); mm.set_instance_transform(i, x); var cs := CollisionShape3D.new(); cs.shape = bs; body.add_child(cs); cs.transform = x.translated(Vector3.UP * 0.8)
	var mi := MultiMeshInstance3D.new(); mi.multimesh = mm; feat.add_child(mi); s.free()
	var cm: Mesh = load("res://world/props/chevron_0.res")
	for c in d.chev:
		var n := MeshInstance3D.new(); n.mesh = cm; n.material_override = pm; feat.add_child(n); n.global_transform = Transform3D(Basis(Vector3.UP, c[3]), Vector3(c[0], c[1], c[2]))
		if int(c[4]) < 0: n.scale.x = -1.0
	var rs := ConvexPolygonShape3D.new(); var pts := PackedVector3Array()
	var shapes := []; var w := 3.6
	for i in 4: # curved wedge as convex slices
		var f0 := i / 4.0; var f1 := (i + 1) / 4.0; var z0 := lerpf(5.5, -5.5, f0); var z1 := lerpf(5.5, -5.5, f1); var y0 := 1.55 * pow(f0, 1.55); var y1 := 1.55 * pow(f1, 1.55); var h := ConvexPolygonShape3D.new(); h.points = PackedVector3Array([Vector3(-w, y0, z0), Vector3(w, y0, z0), Vector3(-w, y1, z1), Vector3(w, y1, z1), Vector3(-w, -0.4, z0), Vector3(w, -0.4, z0), Vector3(-w, -0.4, z1), Vector3(w, -0.4, z1)]); shapes.append(h)
	if cfg.mode != "drift":
		for r in d.ramps:
			var x := track.xf(float(r[0]), float(r[1]), -0.03); var b := StaticBody3D.new(); b.collision_layer = 1; b.set_meta("surface", "road"); var m2 := MeshInstance3D.new(); m2.mesh = load("res://world/props/ramp_0.res"); m2.material_override = pm; b.add_child(m2)
			for h in shapes: var cs := CollisionShape3D.new(); cs.shape = h; b.add_child(cs)
			var sb := StaticBody3D.new(); sb.collision_layer = 2; b.add_child(sb)   # the flanks and the back are solid steel, not something to drive through
			for i in 4:
				var f0 := i / 4.0; var f1 := (i + 1) / 4.0; var t0 := 1.55 * pow(f0, 1.55) - 0.50; var t1 := 1.55 * pow(f1, 1.55) - 0.50; var z0 := lerpf(5.5, -5.5, f0); var z1 := lerpf(5.5, -5.5, f1)
				if t1 < 0.12: continue
				for sx in [-1.0, 1.0]: var h := ConvexPolygonShape3D.new(); var xa: float = sx * 3.6; var xb: float = sx * 3.3; h.points = PackedVector3Array([Vector3(xa, -0.4, z0), Vector3(xa, -0.4, z1), Vector3(xa, t0, z0), Vector3(xa, t1, z1), Vector3(xb, -0.4, z0), Vector3(xb, -0.4, z1), Vector3(xb, t0, z0), Vector3(xb, t1, z1)]); var cs := CollisionShape3D.new(); cs.shape = h; sb.add_child(cs)
			var bk := CollisionShape3D.new(); var bbx := BoxShape3D.new(); bbx.size = Vector3(7.0, 1.3, 0.3); bk.shape = bbx; bk.position = Vector3(0, 0.25, -5.2); sb.add_child(bk)
			feat.add_child(b); b.global_transform = x
	for r in d.nitro:
		var n := MeshInstance3D.new(); n.mesh = load("res://world/props/nitro_0.res"); n.material_override = pm; n.scale = Vector3.ONE * 1.25; feat.add_child(n); n.global_position = track.at(float(r[0]), float(r[1])) + Vector3.UP * 0.95; pick.append({"n": n, "p": n.global_position, "t": 0.0})
	var g := MeshInstance3D.new(); g.mesh = load("res://world/props/gantry_0.res"); g.material_override = pm; feat.add_child(g); g.global_transform = track.xf(0.0, 0.0, 0.0)
	var gb := StaticBody3D.new(); gb.collision_layer = 2; feat.add_child(gb); gb.global_transform = g.global_transform
	for sx in [-8.4, 8.4]: var cs := CollisionShape3D.new(); var bx := BoxShape3D.new(); bx.size = Vector3(0.9, 7, 0.9); cs.shape = bx; cs.position = Vector3(sx, 3.5, 0); gb.add_child(cs)
func gap_to_leader(v: Vehicle) -> float: return (info[order[0]].prog - info[v].prog) * track.step if order.size() else 0.0
func place_of(v: Vehicle) -> int: return order.find(v) + 1
func start_now() -> void:
	if state == S.INTRO: state = S.COUNT; t_state = 0.0; countdown = 4; cam.end_special(); event.emit("count_start", {})
func _physics_process(dt_: float) -> void: var t0_ := Time.get_ticks_usec(); _phys(dt_); Prof.add("race.p", t0_)
func _phys(dt: float) -> void:
	if state == S.IDLE or player == null or rec and rec.mode != Recorder.OFF: return
	t_state += dt; _later(dt); var P := player.global_position; near_cd = maxf(near_cd - dt, 0.0)
	match state:
		S.INTRO:
			if not fired and t_state > 0.9: fired = true; if player.spec.idle > 0.0: Snd.play("pro/fx/start.wav", -5.0)   # the engine is woken up while the camera circles the car
			if t_state > float(cfg.get("intro", 5.0)): start_now()
		S.COUNT:
			var k := 3 - int(t_state / 0.9)
			if k != countdown and k >= 1: countdown = k; event.emit("count", {"n": k})
			if t_state >= 2.7:
				state = S.RUN; t_race = 0.0; event.emit("go", {}); elim_t = float(cfg.get("elim_every", 25.0)) + 20.0
				for r in racers: r.enabled = true
				if player.in_throttle > 0.5 and countdown == 1: player.apply_central_impulse(-player.global_transform.basis.z * player.mass * 3.0)
		S.RUN, S.DONE: if state == S.RUN: t_race += dt
	if cfg.mode == "free": _free(dt); return
	# --- progress
	for r in racers:
		if not r.visible: continue
		var i: Dictionary = info[r]; var f := track.locate(r.global_position, i.f); var df := f - float(i.f)
		if df < -track.n * 0.5:
			i.lap += 1
			if state == S.RUN and i.lap >= 1 and i.lap > int(i.get("top", 0)): i.top = i.lap; _lap(r)      # a lap counts once, however often somebody turns round on the line
		elif df > track.n * 0.5: i.lap -= 1
		i.f = f; i.prog = i.lap * track.n + f
		if state == S.RUN and not i.done: i.lap_t += dt
		var la := absf(track.lateral(r.global_position, f)); i.off = i.off + dt if la > track.w[int(f) % track.n] + 11.0 or r.global_position.y < track.at(f).y - 6.0 else 0.0
		var flat: bool = r.global_transform.basis.y.y < 0.15 and r.linear_velocity.length() < 4.0 and i.off + t_state > 3.0 and r.wreck_t <= 0.0; i.wait = float(i.get("wait", 0.0)) + dt if i.off > 1.6 or flat else 0.0
		if i.wait > 0.0 and state != S.INTRO and (r == player or i.wait > 9.0 or r.global_position.y < track.at(f).y - 6.0 or not _seen(r.global_position)): i.wait = 0.0; respawn(r)
	order = racers.duplicate(); order.sort_custom(func(a, b): return _key(a) > _key(b))
	# --- opponents
	var obs := []
	if dt_acc % 3 == 0 or true:
		for c in world.traffic.cars: if c.active and c.body.global_position.distance_squared_to(P) < 160000.0: obs.append({"global_position": c.body.global_position, "vel": -c.body.global_transform.basis.z * c.v if c.dead <= 0.0 else c.body.linear_velocity})
	dt_acc += 1
	for d in ai:
		var v := d.v; if info[v].out: v.in_throttle = 0.0; v.in_brake = 1.0; continue
		var g: float = (info[player].prog - info[v].prog) * track.step; d.tick(dt, racers, g, obs)
		if d.stuck > 3.2 and state == S.RUN and (d.stuck > 11.0 or not _seen(v.global_position)): respawn(v); d.stuck = 0.0
		if info[v].done: v.in_nitro = false; v.in_throttle = minf(v.in_throttle, 0.55)
	if auto_player:
		auto_player.tick(dt, racers, 0.0, obs)
		if auto_player.stuck > 3.2: respawn(player); auto_player.stuck = 0.0
	if state == S.RUN: _rules(dt)
	_pickups(dt); _knockables()
	# wrong way
	var fw := -player.global_transform.basis.z; wrong_t = wrong_t + dt if fw.dot(track.d_at(info[player].f)) < -0.35 and player.speed > 5.0 else 0.0
	_score(dt)
func _key(r: Vehicle) -> float:
	var i: Dictionary = info[r]; if i.done: return 1e7 - i.time
	return i.prog - (1e6 if i.out else 0.0)
func _lap(r: Vehicle) -> void:
	var i: Dictionary = info[r]; i.last = i.lap_t; if i.best == 0.0 or i.lap_t < i.best: i.best = i.lap_t
	i.lap_t = 0.0; if i.player: event.emit("lap", {"lap": i.lap + 1, "of": laps, "time": i.last, "best": i.best})
	if i.lap >= laps and not i.done and cfg.mode in ["race", "time", "drift", "takedown"]:
		i.done = true; i.time = t_race
		if i.player: _finish()
func _rules(dt: float) -> void:
	match cfg.mode:
		"elim":
			elim_t -= dt
			if elim_t <= 0.0:
				elim_t = float(cfg.get("elim_every", 25.0)); var alive := order.filter(func(r): return not info[r].out)
				if alive.size() > 1:
					var l: Vehicle = alive[alive.size() - 1]; info[l].out = true; info[l].time = t_race; event.emit("eliminated", {"name": info[l].name, "player": info[l].player, "left": alive.size() - 1}); if not info[l].player: later.append([2.6, l, 2])
					if info[l].player: _finish()
					elif alive.size() == 2: _finish()
		"takedown", "drift":
			if time_limit > 0.0 and t_race >= time_limit: _finish()
		"time":
			if time_limit > 0.0 and t_race >= time_limit * 1.8: _finish()
func _finish() -> void:
	if state == S.DONE: return
	state = S.DONE; t_state = 0.0; var i: Dictionary = info[player]; i.time = t_race; var pl := place_of(player)
	if cfg.mode == "elim": pl = 1 if not i.out else order.filter(func(r): return not info[r].out).size() + 1
	var res := {"mode": cfg.mode, "place": pl, "time": t_race, "best": i.best, "score": int(score), "knock": knock, "air": air_best, "table": []}
	for r in order: res.table.append({"name": info[r].name, "player": info[r].player, "time": info[r].time if info[r].done else 0.0, "id": info[r].id, "out": info[r].out})
	player.enabled = true; player.ai = true; auto_player = AIDriver.new(player, track, 0.35, 5); auto_player.f = i.f; player.arcade = true; cam.start_special("finish"); finished.emit(res)
	if pl <= 3 and not res.get("out", false): _confetti(track.at(i.f, 0.0))
## strips of foil rain down over the finish line for the podium places
func _confetti(p: Vector3) -> void:
	var g := GPUParticles3D.new(); var m := ParticleProcessMaterial.new(); m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX; m.emission_box_extents = Vector3(10, 3.5, 15); m.direction = Vector3(0, 1, 0); m.spread = 75.0; m.initial_velocity_min = 0.5; m.initial_velocity_max = 3.0; m.gravity = Vector3(0.25, -2.2, 0.15); m.damping_min = 0.8; m.damping_max = 1.6; m.turbulence_enabled = true; m.turbulence_noise_strength = 1.6; m.turbulence_noise_scale = 4.0; m.turbulence_influence_min = 0.04; m.turbulence_influence_max = 0.12; m.angle_min = 0.0; m.angle_max = 360.0
	var q := QuadMesh.new(); var sm := ShaderMaterial.new(); sm.shader = load("res://shaders/confetti.gdshader"); q.material = sm; g.process_material = m; g.draw_pass_1 = q; g.amount = 1100; g.lifetime = 8.0; g.explosiveness = 0.35; g.one_shot = true; g.local_coords = false; g.interpolate = false; g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; g.visibility_aabb = AABB(Vector3(-30, -14, -30), Vector3(60, 24, 60)); add_child(g); g.global_position = p + Vector3.UP * 8.5; g.emitting = true
## nobody may vanish or pop up in front of the player: rivals are only put back on the road while the camera looks elsewhere
func _seen(p: Vector3) -> bool:
	var c := get_viewport().get_camera_3d(); if c == null: return false
	var d := p - c.global_position; var l := d.length(); return l < 6.0 or (l < 240.0 and -c.global_transform.basis.z.dot(d / l) > 0.42)
func respawn(r: Vehicle) -> void:
	Prof.mark("respawn"); r.vis.repair(); r.fix(); r.winch_off(); if r == player: event.emit("respawn", {})
	var i: Dictionary = info[r]; var f: float = i.f; var lat := 0.0
	for k in 8:
		var ok := true; var p := track.at(f, lat)
		for o in racers: if o != r and o.global_position.distance_squared_to(p) < 30.0: ok = false
		if ok: break
		lat = (k % 3 - 1) * 2.6; if k % 3 == 2: f -= 2.0
	r.place(track.xf(f, lat, 0.06), minf(14.0, absf(r.speed)) if r == player else 16.0); r.ghost_t = 2.5; i.off = 0.0; r.collision_mask = 2 | 16; r.collision_layer = 0; later.append([2.5, r, 0])
	if r == player: cam.end_special()
func respawn_free(r: Vehicle) -> void:
	var b := 1e18; var bx := Transform3D(); var p := r.global_position
	for li in world.traffic.L.size():
		if int(world.traffic.lanes[li].t) != 0: continue
		var a := world.traffic.L[li]
		for j in range(0, a.size() - 1, 2): var q := a[j].distance_squared_to(p); if q < b: b = q; bx = Transform3D(Basis.looking_at((a[j + 1] - a[j]).normalized(), Vector3.UP), a[j] + Vector3.UP * 0.08)
	for a: PackedVector3Array in world.extra_ways:      # hidden roads that were found
		for j in range(1, a.size() - 2): var q := a[j].distance_squared_to(p); if q < b: b = q; bx = Transform3D(Basis.looking_at((a[j + 1] - a[j]).normalized(), Vector3.UP), a[j] + Vector3.UP * 0.12)
	r.vis.repair(); r.fix(); r.winch_off(); r.place(bx); cam.end_special(); event.emit("respawn", {})
func _free(dt: float) -> void:
	_knockables(); _score(dt); var u := player.global_transform.basis.y.y
	info[player].off = info[player].off + dt if (u < 0.2 and player.linear_velocity.length() < 3.0) or player.global_position.y < -4.0 else 0.0
	if info[player].off > 1.5: info[player].off = 0.0; respawn_free(player)
func _pickups(dt: float) -> void:
	for p in pick:
		if p.t > 0.0:
			p.t -= dt; if p.t <= 0.0: p.n.visible = true
			continue
		p.n.rotate_y(dt * 2.2); p.n.global_position.y = p.p.y + sin(Time.get_ticks_msec() * 0.003) * 0.12
		for r in racers:
			if r.global_position.distance_squared_to(p.p) < 6.5: r.nitro = minf(r.nitro + 0.34, 1.0); p.t = 6.0; p.n.visible = false; if r == player: event.emit("pickup", {}); break
func _knockables() -> void:
	if player.linear_velocity.length() < 3.0: return
	for e in world.knock(player): world.throw_prop(e, player.linear_velocity); player.linear_velocity *= 0.985; event.emit("prop", {"kind": e[0]})
func _add(kind: String, pts: float) -> void: score += pts; event.emit("score", {"kind": kind, "pts": int(pts)})
var _dscore := 0.0
func _score(dt: float) -> void:
	if state != S.RUN: return
	if player.drift and player.grounded >= 2: _dscore += absf(player.beta) * player.linear_velocity.length() * dt * 14.0; chain = 1.2
	elif _dscore > 0.0:
		chain -= dt
		if chain <= 0.0:
			if _dscore > 60.0: _add("drift", _dscore)
			_dscore = 0.0
	if near_cd <= 0.0 and player.speed > 28.0:
		for c in world.traffic.cars:
			if c.active and c.dead <= 0.0:
				var l: Vector3 = player.global_transform.affine_inverse() * c.body.global_position
				if absf(l.z) < 2.0 and absf(l.x) < 3.1 and absf(l.x) > 1.7: near_cd = 1.0; player.nitro = minf(player.nitro + 0.10, 1.0); _add("near", 150.0); break
func drift_live() -> int: return int(_dscore)
func _on_land(s: float, a: float) -> void:
	cam.punch(clampf(s * 0.35, 0.0, 1.6)); air_best = maxf(air_best, a)
	if a > 0.55 and state == S.RUN: _add("air", a * 420.0); player.nitro = minf(player.nitro + a * 0.07, 1.0)
	event.emit("land", {"s": s, "air": a})
func _on_hit(s: float, p: Vector3, o: Node, v: Vehicle) -> void:
	if state == S.INTRO or state == S.COUNT: return
	var pl := v == player; if pl: event.emit("hit", {"s": s, "p": p}); cam.punch(clampf(s * 0.10, 0.0, 1.8))
	elif s > 2.5 and not (o == player) and p.distance_squared_to(cam.global_position) < 14400.0: Snd.crash(s * 0.8, "car", p)
	if o is RigidBody3D and o.has_meta("traffic"):
		var c = o.get_meta("traffic"); var rel := v.linear_velocity
		if s > 2.0: world.traffic.crash(c, rel, Vector3.ZERO)
		if pl and s > 21.0 and v.nitro_on < 3: v.wreck()
		elif not pl: v.linear_velocity *= 0.93
		return
	if o is RigidBody3D and o.has_meta("parked"):
		if s > 3.0: world.hit_parked(o, v.linear_velocity)
		if pl and s > 24.0 and v.nitro_on < 3: v.wreck()
		return
	if o is Vehicle:
		var w: Vehicle = o
		if pl and w.wreck_t <= 0.0 and w.ghost_t <= 0.0 and (s > 9.0 or (v.nitro_on > 0 and s > 5.0) or (v.nitro_on == 3 and s > 2.0)) and v.linear_velocity.length() > w.linear_velocity.length() - 3.0:
			var sd := (w.global_position - v.global_position).normalized(); sd.y = 0.0; w.wreck((sd * 4.2 + v.linear_velocity * 0.10 * Vector3(1, 0, 1)) * w.mass); knock += 1; v.nitro = minf(v.nitro + 0.25, 1.0); _add("knock", 1000.0); event.emit("knockout", {"name": info[w].name}); if cfg.get("cinematic", true): slowmo(0.9, w)
		return
	if s > (19.0 if pl else 21.0): v.wreck()
	elif s > 3.0: v.linear_velocity *= 0.97
func _on_wreck(v: Vehicle) -> void:
	Prof.mark("wreck")
	if v == player: event.emit("wreck", {}); cam.start_special("wreck"); slow_t = 1.0
	later.append([2.35, v, 1])
var later: Array = []
## still on its wheels, on the road and pointing more or less the right way
func _rolls(v: Vehicle) -> bool: return v.global_basis.y.y > 0.85 and v.grounded > 2 and (-v.global_basis.z).dot(track.d_at(info[v].f)) > 0.1 and absf(track.lateral(v.global_position, info[v].f)) < track.w[int(info[v].f) % track.n]
func _later(dt: float) -> void:
	for e in later.duplicate():
		e[0] -= dt
		if e[0] > 0.0: continue
		later.erase(e); var v: Vehicle = e[1]
		if v != player and (e[2] == 2 or (e[2] == 1 and not _rolls(v))) and _seen(v.global_position):      # wrecks stay where they are for as long as somebody looks at them
			var n: int = e[3] if e.size() > 3 else 0
			if n < 26: later.append([0.35, v, e[2], n + 1]); continue
		if e[2] == 2: v.visible = false; v.freeze = true; v.collision_layer = 0; v.collision_mask = 0; v.enabled = false; v.process_mode = Node.PROCESS_MODE_DISABLED; v.global_position.y -= 60.0; continue   # knocked out cars leave the road
		if e[2] == 0: v.collision_mask = Vehicle.SOLID; v.collision_layer = 4; v._flip = false
		elif not info[v].out:
			if cfg.mode == "free": respawn_free(v)
			elif v != player and _rolls(v): pass      # still on its wheels: drives on with its dents
			else: respawn(v)
var slow_t := 0.0; var td_t := 0.0
func slowmo(sec: float, w: Node3D) -> void: td_t = sec; cam.start_special("takedown", w)
func _process(dt_: float) -> void: var t0_ := Time.get_ticks_usec(); _frame(dt_); Prof.add("race.f", t0_)
func _frame(dt: float) -> void:
	var rd := dt / maxf(Engine.time_scale, 0.01)
	if td_t > 0.0:
		td_t -= rd; if td_t <= 0.0 and cam.special == "takedown": cam.end_special()
	slow_t = maxf(slow_t - rd, 0.0); var tg := 0.28 if td_t > 0.0 else (0.45 if slow_t > 0.0 else 1.0)
	if not get_tree().paused: Engine.time_scale = move_toward(Engine.time_scale, tg, rd * 5.0)
	if state == S.INTRO and cam and rec.mode == Recorder.OFF: _intro_cam()
func _intro_cam() -> void:
	cam.special = "intro"; var u := t_state / float(cfg.get("intro", 5.0)); var x := player.global_transform
	if u < 0.55: var f := lerpf(70.0, 30.0, u / 0.55) / track.step * 3.0; var p := track.at(f, 0.0) + Vector3.UP * lerpf(16.0, 6.0, u / 0.55); cam.global_position = p; cam.look_at(track.at(0.0) + Vector3.UP * 2.0, Vector3.UP); cam.fov = 55.0
	else: var k := (u - 0.55) / 0.45; var a := lerpf(2.5, 0.5, smoothstep(0.0, 1.0, k)); var c := x.origin + Vector3.UP * 0.7; cam.global_position = c + x.basis * Vector3(sin(a) * 5.2, lerpf(0.5, 1.5, k), cos(a) * 5.8); cam.look_at(c, Vector3.UP); cam.fov = 45.0
func _exit_tree() -> void: Engine.time_scale = 1.0
