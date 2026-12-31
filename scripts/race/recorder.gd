class_name Recorder
extends Node
## Black box of a race: 30 pictures a second of every car, of the traffic and of the score.
## Holding the rewind key lets time run backwards; after the finish the same record is the replay.
signal rewound(left: int)
const STEP := 4            # every 4th physics tick
const HZ := 30.0
const N := 36              # numbers per racer
const M := 12              # numbers per traffic car
const G := 10              # numbers for the race itself
const KEEP := 18000        # ten minutes
var race: Race; var F: Array[PackedFloat32Array] = []; var tick := 0; var on := false; var cut := 0      # cut: nothing before this picture can be called back
enum { OFF, BACK, PLAY }
var mode := OFF; var cur := 0.0; var left := 5; var from := 0; var marks := []      # marks: state of the bodywork before a blow
var speed := 1.0; var hold := false
func setup(r: Race) -> Recorder:
	race = r; process_priority = -5; race.event.connect(_ev); race.player.hit.connect(_mark); on = race.cfg.mode != "free" or true; return self
func _ev(k: String, _d: Dictionary) -> void:
	if k in ["eliminated", "respawn", "go"]: cut = F.size()
func _mark(s: float, _p: Vector3, _o: Node) -> void:
	if mode != OFF or s < 3.0 or (marks.size() and F.size() - int(marks.back()[0]) < 6): return
	marks.append([F.size()] + _body(race.player))
func _body(v: Vehicle) -> Array: return [v.vis._dent.duplicate(), v.vis._dn, v.vis._crack, v.dmg_eng, v.dmg_pull, v.dmg_t.duplicate(), v.dmg_s.duplicate()]
func _physics_process(_dt: float) -> void:
	if not on or mode != OFF or not race.state in [Race.S.COUNT, Race.S.RUN, Race.S.DONE]: return
	tick += 1; if tick % STEP != 0: return
	if F.size() >= KEEP:
		if race.state == Race.S.DONE: return
		F = F.slice(600); cut = maxi(cut - 600, 0); for m in marks: m[0] -= 600
	F.append(_shot())
func _shot() -> PackedFloat32Array:
	var a := PackedFloat32Array(); var T := race.world.traffic.cars; a.resize(G + race.racers.size() * N + T.size() * M); var i: Dictionary = race.info[race.player]
	a[0] = race.t_race; a[1] = race.score; a[2] = race.knock; a[3] = race.elim_t; a[4] = i.lap_t; a[5] = i.last; a[6] = i.best; a[7] = race.state; a[8] = race.t_state; a[9] = T.size(); var o := G
	for v in race.racers:
		var x := v.global_transform; var q := x.basis.orthonormalized().get_rotation_quaternion(); var inf: Dictionary = race.info[v]
		a[o] = x.origin.x; a[o + 1] = x.origin.y; a[o + 2] = x.origin.z; a[o + 3] = q.x; a[o + 4] = q.y; a[o + 5] = q.z; a[o + 6] = q.w; var l := v.linear_velocity; a[o + 7] = l.x; a[o + 8] = l.y; a[o + 9] = l.z; l = v.angular_velocity; a[o + 10] = l.x; a[o + 11] = l.y; a[o + 12] = l.z
		var fl := 0; for k in 4: a[o + 13 + k] = v.omega[k]; a[o + 17 + k] = v.comp[k]; if v.contact[k]: fl |= 1 << k
		if v.drift: fl |= 16
		if v.visible: fl |= 32
		if v.rev: fl |= 64
		if v.enabled: fl |= 128
		if v.in_brake > 0.1: fl |= 256
		if v.high: fl |= 512
		if v.hazard: fl |= 1024
		a[o + 21] = v.steer; a[o + 22] = v.rpm; a[o + 23] = v.throttle; a[o + 24] = v.nitro; a[o + 25] = v.nitro_on; a[o + 26] = v.gear; a[o + 27] = inf.f; a[o + 28] = inf.lap; a[o + 29] = fl; a[o + 30] = v.slip[2]; a[o + 31] = v.slip[3]; a[o + 32] = v.beta; a[o + 33] = v.wreck_t; a[o + 34] = v.hgt; a[o + 35] = v.lamps * 4 + v.sig + 1; o += N
	for c in T:
		var x: Transform3D = c.body.global_transform; var q := x.basis.orthonormalized().get_rotation_quaternion(); a[o] = x.origin.x; a[o + 1] = x.origin.y; a[o + 2] = x.origin.z; a[o + 3] = q.x; a[o + 4] = q.y; a[o + 5] = q.z; a[o + 6] = q.w; a[o + 7] = c.lane; a[o + 8] = c.s; a[o + 9] = c.v; a[o + 10] = c.dead; a[o + 11] = (1.0 if c.active else 0.0) + (2.0 if c.body.freeze else 0.0); o += M
	return a
# ------------------------------------------------------------------ showing a moment
func _xf(a: PackedFloat32Array, b: PackedFloat32Array, o: int, u: float) -> Transform3D:
	var p := Vector3(a[o], a[o + 1], a[o + 2]); var r := Vector3(b[o], b[o + 1], b[o + 2]); var q := Quaternion(a[o + 3], a[o + 4], a[o + 5], a[o + 6]); var s := Quaternion(b[o + 3], b[o + 4], b[o + 5], b[o + 6])
	if p.distance_squared_to(r) > 144.0: return Transform3D(Basis(q), p)      # put back on the road in between
	if q.dot(s) < 0.0: s = -s
	return Transform3D(Basis(q.slerp(s, u).normalized()), p.lerp(r, u))
func show_at(c: float, dt: float) -> void:
	if F.size() < 2: return
	var i := clampi(int(c), 0, F.size() - 2); var u := clampf(c - i, 0.0, 1.0); var a := F[i]; var b := F[i + 1]; if a.size() != b.size(): b = a
	race.t_race = lerpf(a[0], b[0], u); race.score = a[1]; race.knock = int(a[2]); race.elim_t = a[3]; var inf: Dictionary = race.info[race.player]; inf.lap_t = a[4]; inf.last = a[5]; inf.best = a[6]; var o := G
	for v in race.racers:
		var x := _xf(a, b, o, u); v.global_transform = x; v.reset_physics_interpolation(); var fl := int(a[o + 29]); v.linear_velocity = Vector3(a[o + 7], a[o + 8], a[o + 9]) if mode == PLAY else Vector3.ZERO; v.speed = Vector3(a[o + 7], a[o + 8], a[o + 9]).dot(-x.basis.z); v.grounded = 0
		for k in 4:
			v.omega[k] = a[o + 13 + k]; v.comp[k] = lerpf(a[o + 17 + k], b[o + 17 + k], u); v.contact[k] = fl & (1 << k) != 0; if v.contact[k]: v.grounded += 1
			v.cpoint[k] = x * (v._wp[k] + Vector3(0, v.comp[k] - a[o + 34] - v._r[k], 0)); v.cnormal[k] = x.basis.y
		v.drift = fl & 16 != 0; v.visible = fl & 32 != 0; v.rev = fl & 64 != 0; v.in_brake = 1.0 if fl & 256 else 0.0; v.high = fl & 512 != 0; v.hazard = fl & 1024 != 0; v.steer = lerpf(a[o + 21], b[o + 21], u); v.rpm = lerpf(a[o + 22], b[o + 22], u); v.throttle = a[o + 23]; v.nitro = a[o + 24]; v.nitro_on = int(a[o + 25]); v.gear = maxi(int(a[o + 26]), 1); v.slip[2] = a[o + 30]; v.slip[3] = a[o + 31]; v.beta = a[o + 32]; v.wreck_t = 0.0; v.hgt = a[o + 34]; var ls := int(a[o + 35]); v.lamps = ls / 4; v.sig = ls % 4 - 1
		var r: Dictionary = race.info[v]; r.f = a[o + 27]; r.lap = int(a[o + 28]); r.prog = r.lap * race.track.n + r.f; o += N
	var T := race.world.traffic.cars
	for k in mini(T.size(), int(a[9])):
		var c2 = T[k]; c2.body.global_transform = _xf(a, b, o, u); c2.body.reset_physics_interpolation(); c2.body.visible = int(a[o + 11]) & 1 != 0; c2.spin = fposmod(c2.spin + a[o + 9] * dt / c2.r * (1.0 if mode == PLAY else -1.0), TAU); Props.car_par(c2.mi, "st", Vector4(c2.spin, 0.0, 2.0, 0.0)); o += M
	race.order = race.racers.duplicate(); race.order.sort_custom(func(p, q): return race._key(p) > race._key(q))
## (positions are set once per drawn frame here, so they must not be smoothed between two steps of the physics: camera and car would drift apart)
func _still(s: bool) -> void:
	var im := Node.PHYSICS_INTERPOLATION_MODE_OFF if s else Node.PHYSICS_INTERPOLATION_MODE_INHERIT
	for v in race.racers: v.physics_interpolation_mode = im; v.raw = Engine.get_process_frames() + 2; v.reset_physics_interpolation()
	for c in race.world.traffic.cars: c.body.physics_interpolation_mode = im; c.body.reset_physics_interpolation()
	for v in race.racers:
		if v.process_mode == Node.PROCESS_MODE_DISABLED: continue
		v.freeze_mode = RigidBody3D.FREEZE_MODE_KINEMATIC; v.freeze = s; v.set_physics_process(not s)
	race.world.traffic.set_physics_process(not s)
	for c in race.world.traffic.cars: if s: c.body.freeze = true
# ------------------------------------------------------------------ rewind
func can_back() -> bool: return mode == OFF and left > 0 and race.state == Race.S.RUN and F.size() - 1 - cut > 20
func back_start() -> bool:
	if not can_back(): return false
	F.append(_shot()); mode = BACK; cur = F.size() - 1.0; from = int(cur); left -= 1; race.later = race.later.filter(func(e): return e[2] == 2); race.td_t = 0.0; race.slow_t = 0.0; Engine.time_scale = 1.0; race.cam.end_special(); _still(true); return true
func back_end() -> void:
	if mode != BACK: return
	var i := clampi(int(cur), cut, F.size() - 1); show_at(float(i), 0.0); mode = OFF; var a := F[i]; var o := G; _still(false)
	for v in race.racers:
		var inf: Dictionary = race.info[v]
		if inf.out or v.process_mode == Node.PROCESS_MODE_DISABLED: o += N; continue
		v.freeze = false; v.collision_layer = 4; v.collision_mask = Vehicle.SOLID; v._flip = false; v.ghost_t = 0.0; v.linear_velocity = Vector3(a[o + 7], a[o + 8], a[o + 9]); v.angular_velocity = Vector3(a[o + 10], a[o + 11], a[o + 12]); v._pv = v.linear_velocity; v.enabled = int(a[o + 29]) & 128 != 0; v.locked = false; v.land_t = 0.0; v.air_t = 0.0; inf.off = 0.0; inf.wait = 0.0
		if v.wreck_t <= 0.0 and a[o + 33] > 0.05: v.wreck_t = a[o + 33]; race.later.append([minf(v.wreck_t, 2.3), v, 1])
		o += N
	for d in race.ai: d.f = race.info[d.v].f; d.stuck = 0.0; d.back = 0.0; d.tries = 0
	if race.auto_player: race.auto_player.f = race.info[race.player].f
	var T := race.world.traffic; T.by_lane.clear()
	for k in mini(T.cars.size(), int(a[9])):
		var c = T.cars[k]; c.lane = int(a[o + 7]); c.s = a[o + 8]; c.v = a[o + 9]; c.dead = a[o + 10]; var fl := int(a[o + 11]); c.active = fl & 1 != 0; c.nxt = -1; c.body.visible = c.active; c.body.freeze = fl & 2 != 0; o += M
		if c.active and c.dead <= 0.0: T._list(c)
		elif not c.active: c.body.position.y = -60.0
	# the bodywork as it was then
	var best := []
	for m in marks: if int(m[0]) >= i and best.is_empty(): best = m
	if not best.is_empty(): _dress(best)
	marks = marks.filter(func(m): return int(m[0]) < i); F.resize(i + 1); race.cam.snap(); rewound.emit(left)
func _process(dt: float) -> void:
	if mode == BACK:
		var rate := lerpf(1.2, 3.2, smoothstep(0.0, 2.5, (from - cur) / HZ)); cur = maxf(cur - dt * HZ * rate, float(cut)); show_at(cur, dt)
		if cur <= float(cut) + 0.01 or from - cur > HZ * 14.0: back_end()
	elif mode == PLAY:
		if not hold: cur = clampf(cur + dt * HZ * speed, 0.0, F.size() - 1.001)
		show_at(cur, dt if not hold else 0.0); _wear()
# ------------------------------------------------------------------ replay
var fin := []; var shown := -9
func play_start() -> void: fin = [F.size()] + _body(race.player); shown = -9; mode = PLAY; cur = 0.0; speed = 1.0; hold = false; _still(true)
## dents appear in the replay at the moment they were made
func _wear() -> void:
	var k := 0
	while k < marks.size() and int(marks[k][0]) + 2 <= int(cur): k += 1
	if k != shown: shown = k; _dress(marks[k] if k < marks.size() else fin)
func _dress(m: Array) -> void:
	var v := race.player; var vs := v.vis; vs._dent = m[1].duplicate(); vs._dn = m[2]; if vs._dent.is_empty(): vs._dent.resize(6)
	for q in [vs.paint_mat, vs.paint2_mat]: if q: q.set_shader_parameter("dents", vs._dent)
	vs._crack = m[3]; if vs.body.has_node("bodyglass"): (vs.body.get_node("bodyglass") as MeshInstance3D).set_instance_shader_parameter("crack", vs._crack)
	v.dmg_eng = m[4]; v.dmg_pull = m[5]; v.dmg_t = m[6].duplicate(); v.dmg_s = m[7].duplicate()
func at_end() -> bool: return cur >= F.size() - 1.2
func length() -> float: return F.size() / HZ
