class_name Traffic
extends Node3D
## Civilian traffic on the lane graph: car following, signals, turning, indicators and physical crashes.
var file := "res://data/lanes.json"; var lanes: Array = []; var L: Array[PackedVector3Array] = []; var D: Array[PackedFloat32Array] = []
var cars: Array = []; var by_lane := {}; var focus: Node3D; var count := 34; var route := {}; var racers: Array = []; var clock := 0.0
var dark := 0.0; var near := 70.0; var far := 330.0; var rng := RandomNumberGenerator.new(); var _grid := {}
const MIX := ["sedan10", "suvhd", "hatch", "taxi", "sedan86", "van", "suvhd", "compact95", "boxtruck", "wagon", "bus", "pickup2", "sedan80", "suv", "ambulance", "sedan10", "police", "boxpickup", "taxi", "pickup", "hatch", "suvhd"]
class Car:
	var side := 0.0; var body: RigidBody3D; var mi: MeshInstance3D; var type := ""; var lane := 0; var s := 0.0; var v := 0.0; var len := 4.5; var spin := 0.0; var dead := 0.0; var nxt := -1; var steer := 0.0; var active := false; var r := 0.31; var gl: LampGlow
func _ready() -> void:
	lanes = JSON.parse_string(FileAccess.get_file_as_string(file))
	for l in lanes:
		var a := PackedVector3Array(); var p: Array = l.p
		for i in range(0, p.size(), 3): a.append(Vector3(p[i], p[i + 1], p[i + 2]))
		var d := PackedFloat32Array(); d.append(0.0)
		for i in range(1, a.size()): d.append(d[i - 1] + a[i].distance_to(a[i - 1]))
		L.append(a); D.append(d)
	for i in L.size():
		for p in [L[i][0], L[i][L[i].size() / 2], L[i][L[i].size() - 1]]:
			var k := Vector2i(floori(p.x / 100.0), floori(p.z / 100.0))
			if not _grid.has(k): _grid[k] = {}
			_grid[k][i] = true
## lanes with a stunt ramp standing in them are closed for the length of the event
var closed := {}; var narrow := false
func close_lanes(at: Array) -> void:
	closed = {}
	for i in L.size():
		var a := L[i]
		for p in at:
			for j in range(0, a.size() - 1):
				var q := Geometry3D.get_closest_point_to_segment(p, a[j], a[j + 1]); if absf(q.y - p.y) < 3.0 and Vector2(q.x - p.x, q.z - p.z).length() < 5.2: closed[i] = true; break
## restrict traffic to the edges used by a race; pass {} for free roam
func set_route(edges: Dictionary) -> void: route = edges
func _allowed(i: int) -> bool:
	if route.is_empty(): return true
	if lanes[i].has("e"): return route.has(int(lanes[i].e))
	for q in lanes[i].n: return _allowed(int(q))
	return false
func _shut(i: int) -> bool:
	if closed.has(i): return true
	if int(lanes[i].t) == 0: return false
	for q in lanes[i].n: if not closed.has(int(q)): return false
	return lanes[i].n.size() > 0
func populate(n: int) -> void:
	count = n
	while cars.size() < n:
		var c := Car.new(); c.type = MIX[cars.size() % MIX.size()]; Props.load_traffic(c.type); var m: Dictionary = Props.tmeta[c.type]; c.len = m.size[1]; c.r = m.radius
		var b := RigidBody3D.new(); b.freeze_mode = RigidBody3D.FREEZE_MODE_KINEMATIC; b.freeze = true; b.mass = 1400.0 if c.len < 5.5 else 5200.0; b.collision_layer = 8; b.collision_mask = 1 | 2 | 4 | 8; b.set_meta("traffic", c); b.physics_material_override = steel(); b.center_of_mass_mode = RigidBody3D.CENTER_OF_MASS_MODE_CUSTOM; b.center_of_mass = Vector3(0, 0.48, 0); b.angular_damp = 0.4
		var cs := CollisionShape3D.new(); var bx := BoxShape3D.new(); bx.size = Vector3(m.size[0] * 0.92, m.size[2] * 0.75, m.size[1] * 0.98); cs.shape = bx; cs.position.y = m.size[2] * 0.52; b.add_child(cs)
		c.mi = Props.make_car(c.type, Props.PALETTE[rng.randi() % Props.PALETTE.size()] if m.tint else Color.WHITE); b.add_child(c.mi); c.body = b; Props.car_range(c.mi, 420.0)
		var lp: Array = Props.LAMPS[c.type]; c.gl = LampGlow.make(c.mi, Vector3(lp[0], lp[1], -c.len * 0.5 + 0.08), Vector3(lp[4], lp[5], c.len * 0.5 - 0.03))
		if c.type == "police": Props.car_par(c.mi, "beacon", 0.0)
		add_child(b); b.visible = false; b.position = Vector3(0, -50 - cars.size() * 5, 0); cars.append(c)
	while cars.size() > n: var c: Car = cars.pop_back(); _unlist(c); c.body.queue_free()
static var _steel: PhysicsMaterial
static func steel() -> PhysicsMaterial:
	if _steel == null: _steel = PhysicsMaterial.new(); _steel.friction = 0.62; _steel.bounce = 0.0
	return _steel
## the momentum of the blow is shared by both cars; they slide and turn, they do not take off
static func shove(b: RigidBody3D, own: Vector3, vel: Vector3) -> void:
	var k := 1500.0 / (1500.0 + b.mass) * 1.25; b.linear_velocity = own + (vel - own) * k; b.linear_velocity.y = clampf(b.linear_velocity.y, -2.0, 0.35); var h := minf(vel.length() * 0.05, 1.4)
	b.angular_velocity = Vector3(randf_range(-0.25, 0.25), randf_range(-1.6, 1.6), randf_range(-0.25, 0.25)) * h
static func calm(b: RigidBody3D) -> void:
	if b.linear_velocity.y > 1.7: b.linear_velocity.y = 1.7
	var w := b.angular_velocity; if w.length_squared() > 12.0: b.angular_velocity = w.normalized() * 3.46
func _list(c: Car) -> void:
	if not by_lane.has(c.lane): by_lane[c.lane] = []
	by_lane[c.lane].append(c)
func _unlist(c: Car) -> void:
	if by_lane.has(c.lane): by_lane[c.lane].erase(c)
func _pose(c: Car) -> Transform3D:
	var a := L[c.lane]; var d := D[c.lane]; var i := clampi(d.bsearch(c.s) - 1, 0, a.size() - 2); var u := clampf((c.s - d[i]) / maxf(d[i + 1] - d[i], 0.01), 0.0, 1.0); var p := a[i].lerp(a[i + 1], u)
	var d0 := (a[i + 1] - a[i]).normalized(); var d1 := (a[mini(i + 2, a.size() - 1)] - a[mini(i + 1, a.size() - 2)]).normalized() if i + 2 < a.size() else d0; var dd := d0.lerp(d1, u * 0.5 + 0.25).normalized(); c.steer = clampf(-d0.cross(d1).y * -2.0, -0.5, 0.5); return Transform3D(Basis.looking_at(dd, Vector3.UP), p + Vector3.UP * 0.02 + dd.cross(Vector3.UP) * c.side)
func _spawn(c: Car, initial := false) -> void:
	if focus == null: return
	var fp := focus.global_position; var fw := -focus.global_transform.basis.z
	for t in 14:
		var a := rng.randf() * TAU; var r := rng.randf_range(near if initial else 160.0, far * 0.85); var q := fp + Vector3(cos(a), 0, sin(a)) * r + (Vector3.ZERO if initial else fw * 70.0); var k := Vector2i(floori(q.x / 100.0), floori(q.z / 100.0))
		if not _grid.has(k): continue
		var ks: Array = _grid[k].keys(); var li: int = ks[rng.randi() % ks.size()]
		if int(lanes[li].t) != 0 or closed.has(li) or not _allowed(li): continue
		var ll: float = D[li][D[li].size() - 1]
		if ll < 20.0: continue
		var s := rng.randf_range(6.0, ll - 6.0); var ok := true
		for o in by_lane.get(li, []): if absf(o.s - s) < 16.0: ok = false
		if not ok: continue
		c.lane = li; c.s = s; var x := _pose(c); var dist := x.origin.distance_to(fp)
		if dist < near or dist > far: continue
		if not initial and dist < 190.0 and (x.origin - fp).normalized().dot(fw) > 0.55: continue
		c.v = float(lanes[li].v) * 0.8; c.nxt = -1; c.dead = 0.0; c.active = true; c.body.freeze = true; c.body.visible = true; c.body.global_transform = x; c.body.reset_physics_interpolation(); _list(c); return
func reset(initial := true) -> void:
	for c in cars: _unlist(c); c.active = false; c.body.visible = false; c.body.freeze = true; c.body.position.y = -60.0
	by_lane.clear()
	for c in cars: _spawn(c, initial)
func _physics_process(dt_: float) -> void: var t0_ := Time.get_ticks_usec(); _phys(dt_); Prof.add("traffic.p", t0_)
func _phys(dt: float) -> void:
	clock += dt; RenderingServer.global_shader_parameter_set("sig_time", clock)
	if focus == null: return
	var fp := focus.global_position; var sp := 0
	for c: Car in cars:
		if not c.active:
			if sp < 1: _spawn(c); sp += 1
			continue
		var bp := c.body.global_position
		if c.dead > 0.0:
			c.dead += dt; calm(c.body); Props.car_par(c.mi, "st", Vector4(c.spin, 0.2, 2.0, 2.0)); c.gl.power(dark, dark, 1.0 if c.body.global_transform.basis.y.y > 0.97 and absf(c.body.linear_velocity.y) < 0.6 else 0.0)
			if (c.dead > 7.0 and bp.distance_squared_to(fp) > 2500.0) or c.dead > 20.0 or bp.y < -20.0: c.active = false; c.body.visible = false; c.body.freeze = true; c.body.position.y = -60.0
			continue
		if bp.distance_squared_to(fp) > far * far * 1.3: _unlist(c); c.active = false; c.body.visible = false; c.body.position.y = -60.0; continue
		_drive(c, dt)
func sig_red(sg: Array) -> bool:
	var ph := fposmod((clock + float(sg[1]) * 3.7) / 26.0 + float(sg[0]) * 0.5, 1.0); return ph > 0.44
func _drive(c: Car, dt: float) -> void:
	var ln: Dictionary = lanes[c.lane]; var ll: float = D[c.lane][D[c.lane].size() - 1]; var gap := 200.0; var lv := c.v; var rem := ll - c.s
	for o: Car in by_lane.get(c.lane, []):
		if o != c and o.s > c.s: var g := o.s - c.s - (o.len + c.len) * 0.5; if g < gap: gap = g; lv = o.v
	if c.nxt < 0 and not ln.n.is_empty():
		var op := []
		for q in ln.n: if _allowed(int(q)) and not _shut(int(q)): op.append(int(q))
		if op.is_empty(): op = [int(ln.n[0])]
		c.nxt = op[0] if op.size() == 1 or rng.randf() < 0.55 else op[rng.randi() % op.size()]
	if gap > rem and c.nxt >= 0:
		for o: Car in by_lane.get(c.nxt, []): var g := rem + o.s - (o.len + c.len) * 0.5; if g < gap: gap = g; lv = o.v
	var v0: float = ln.v
	if c.nxt >= 0 and int(lanes[c.nxt].t) >= 2 and rem < 30.0: v0 = lerpf(float(lanes[c.nxt].v), v0, clampf((rem - 4.0) / 26.0, 0.0, 1.0))
	if ln.get("sig") != null and rem < 45.0 and sig_red(ln.sig) and rem > 0.5 and rem > c.v * c.v / 13.0 - 2.0: if rem - 1.0 < gap: gap = rem - 1.0; lv = 0.0
	var p := c.body.global_position; var fw := -c.body.global_transform.basis.z
	if narrow:      # country road: whoever hears a race coming keeps well to the right and slows down
		var by := false
		for r: Vehicle in racers: if is_instance_valid(r) and r.global_position.distance_squared_to(p) < 14400.0: by = true; break
		c.side = move_toward(c.side, 0.95 if by else 0.0, dt * 0.55); if by: v0 *= 0.62
	for r: Vehicle in racers:
		var q := r.global_position - p; var ah := q.dot(fw)
		if ah > 0.0 and ah < 32.0 and absf(q.dot(c.body.global_transform.basis.x)) < 1.7: var g := ah - c.len * 0.5 - 2.4; if g < gap: gap = g; lv = maxf(r.linear_velocity.dot(fw), 0.0)
	var ss := 2.2 + maxf(0.0, c.v * 1.15 + c.v * (c.v - lv) / 7.5); var a := 2.6 * (1.0 - pow(c.v / maxf(v0, 1.0), 4.0) - pow(ss / maxf(gap, 0.3), 2.0)); a = clampf(a, -9.0, 2.6); c.v = maxf(c.v + a * dt, 0.0); c.s += c.v * dt; c.spin = fposmod(c.spin + c.v * dt / c.r, TAU)
	if c.s >= ll:
		if c.nxt < 0: _unlist(c); c.active = false; c.body.visible = false; c.body.position.y = -60.0; return
		_unlist(c); c.s -= ll; c.lane = c.nxt; c.nxt = -1; _list(c)
	var x := _pose(c); c.body.global_transform = x
	var tk := int(lanes[c.lane].t); var tn := tk if tk >= 2 else (int(lanes[c.nxt].t) if c.nxt >= 0 and rem < 28.0 else 0); Props.car_par(c.mi, "st", Vector4(c.spin, c.steer, 3.0 if a < -1.2 or c.v < 0.3 else 2.0, -1.0 if tn == 2 else (1.0 if tn == 3 else 0.0))); c.gl.power(dark, dark * (2.6 if a < -1.2 or c.v < 0.3 else 1.0))
func crash(c: Car, vel: Vector3, imp: Vector3) -> void:
	if c.dead > 0.0: return
	Prof.mark("crash")
	_unlist(c); c.dead = 0.01; var fw := -c.body.global_transform.basis.z * c.v; c.body.freeze = false; shove(c.body, fw, vel)
