class_name ChaseCam
extends Camera3D
## Race camera: chase (near / far), bonnet, bumper, cockpit, look-back, takedown and orbit shots.
enum M { CHASE, FAR, HOOD, BUMPER, COCKPIT }
const SEAT := {"falcone": Vector2(0.255, 0.48), "akhal": Vector2(0.17, 0.42)}   # eye above and behind the steering wheel
var v: Vehicle; var mode := M.CHASE; var look_back := false; var shake := 0.0; var fv := 62.0; var base_fov := 62.0; var d := Vector3(0, 0, -1); var pos := Vector3.ZERO; var ready_pos := false; var t := 0.0; var special := ""; var sp_t := 0.0; var sp_target: Node3D; var shake_mul := 1.0; var noise := FastNoiseLite.new(); var up_s := Vector3.UP; var orbit := Vector2(0.6, 0.18); var orbit_d := 6.0; var lag := 0.0; var y_s := 0.0
func _ready() -> void: near = 0.08; far = 4200.0; noise.frequency = 1.3; physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF; process_priority = 10
func snap() -> void: ready_pos = false
## the cockpit of the own car; it is built once per race and only drawn while somebody sits in it
var cab: Cockpit; var night := 0.0; var rain := 0.0; var race: Race; var look := Vector2.ZERO; var hd := Vector3.ZERO; var hv := Vector3.ZERO; var mlook := Vector2.ZERO
func seat(r: Race) -> void:
	leave(); race = r
	if not Cockpit.has(v.vis.id): return
	cab = Cockpit.new(); v.vis.body.add_child(cab); if not cab.setup(v.vis, float(v.spec.vmax)): cab.queue_free(); cab = null; return
	var P := PackedVector2Array(); var c: PackedVector3Array = r.track.c; var st := maxi(1, c.size() / 2600); for i in range(0, c.size(), st): P.append(Vector2(c[i].x, c[i].z))
	if r.cfg.mode == "free": P.clear()
	cab.sheet.pts = P; var tr: String = r.cfg.get("track", ""); cab.sheet.title = String(r.track.raw.get("name", tr)).to_upper() if r.cfg.mode != "free" else ""; var td: String = r.cfg.get("time", "day"); cab.sheet.clock = {"day": 13.35, "golden": 18.7, "dusk": 20.2, "night": 23.25, "overcast": 10.6}.get(td, 12.0); cab.sheet.tempc = {"day": 31, "golden": 26, "dusk": 21, "night": 14, "overcast": 17}.get(td, 20)
func leave() -> void:
	if cab and is_instance_valid(cab): cab.show_cab(false); cab.queue_free()
	cab = null; race = null
func _unhandled_input(e: InputEvent) -> void:      # the mouse turns the head while its right button is held
	if e is InputEventMouseMotion and mode == M.COCKPIT and e.button_mask & MOUSE_BUTTON_MASK_RIGHT: mlook = (mlook + Vector2(e.relative.x, e.relative.y) * 0.0032).clamp(Vector2(-2.2, -0.6), Vector2(2.2, 0.7))
	elif e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_RIGHT and not e.pressed: mlook = Vector2.ZERO
func _dash(dt: float) -> void:
	if cab == null: return
	var on := mode == M.COCKPIT and special == "" and v.visible; cab.show_cab(on); if not on: return
	var s := cab.sheet; var x := v.shown(); s.me = Vector2(x.origin.x, x.origin.z); var f := -x.basis.z; s.yaw = atan2(f.x, -f.z)
	if race and Engine.get_process_frames() % 10 == 0:
		s.s.place = "%d/%d" % [race.place_of(v), race.racers.size()] if race.cfg.mode != "free" and race.racers.size() > 1 else ""; s.s.lap = "%d/%d" % [clampi(race.info[v].lap + 1, 1, race.laps), race.laps] if race.cfg.mode in ["race", "time"] else ""; s.s.mode = Loc.t("dm_" + v.dm).to_upper() if v.dm != "" else ""; s.clock = fmod(s.clock + dt * 10.0 / 3600.0, 24.0)
	cab.tick(dt, v, self, night, rain)
func cycle() -> void:
	mode = (mode + 1) % 5 as M
	if mode == M.COCKPIT and cab == null and not v.vis.has_interior: mode = M.CHASE
	snap()
func punch(a: float) -> void: shake = maxf(shake, a)
func _process(dt_: float) -> void: var t0_ := Time.get_ticks_usec(); _frame(dt_); Prof.add("chase_cam.f", t0_)
func _frame(dt: float) -> void:
	if v == null or not v.is_inside_tree(): return
	t += dt; _dash(dt); var x := v.shown(); var vel := v.linear_velocity; var s := vel.length(); shake = move_toward(shake, 0.0, dt * 2.2); var L: float = v.vis.meta.size[1]; var Hh: float = v.vis.meta.size[2]; var fwd := -x.basis.z
	if special != "": _special(dt, x, L); _clear(); return
	if cab == null or not cab.on: v.vis.body.get_node("body").visible = true
	var spd := clampf(s / 95.0, 0.0, 1.0); var nit := float(v.nitro_on) * 3.5
	if mode <= M.FAR:
		var dir := fwd
		if s > 4.0 and v.wreck_t <= 0.0: dir = fwd.lerp(vel / s, 0.55 if v.drift else 0.30).normalized() if vel.dot(fwd) > 0.0 else fwd
		dir.y *= 0.55; dir = dir.normalized()
		if not ready_pos: d = dir; ready_pos = true; lag = 0.0; y_s = x.origin.y
		d = d.lerp(dir, 1.0 - exp(-dt * (4.6 if v.drift else 6.8))).normalized(); lag = lerpf(lag, clampf(v.g_long * 0.32, -0.55, 0.65) + nit * 0.05, 1.0 - exp(-dt * 3.0)); y_s = clampf(lerpf(y_s, x.origin.y, 1.0 - exp(-dt * 14.0)), x.origin.y - 0.22, x.origin.y + 0.5)
		var dist := (L * 0.5 + (3.15 if mode == M.CHASE else 5.2)) + lag + spd * 0.35; var h := Hh + (0.42 if mode == M.CHASE else 1.0); var dd := -d if look_back else d
		var c := Vector3(x.origin.x, y_s, x.origin.z); var p := c - dd * dist + Vector3.UP * h; var o := c + Vector3.UP * (Hh * 0.85)
		var q := PhysicsRayQueryParameters3D.create(o, p + (p - o).normalized() * 0.35, 3); var r := get_world_3d().direct_space_state.intersect_ray(q) if Engine.is_in_physics_frame() or true else {}
		if not r.is_empty(): p = r.position - (p - o).normalized() * 0.35
		var look := c + dd * (6.0 + spd * 5.0) + Vector3.UP * (Hh * 0.62); global_position = p; look_at(look, Vector3.UP); rotate_object_local(Vector3.BACK, clampf(v.g_lat * -0.012, -0.03, 0.03))
		fv = lerpf(fv, base_fov + spd * 20.0 + nit * 1.6, 1.0 - exp(-dt * 4.0))
	else:
		var p := Vector3(0, Hh * 0.80, -L * 0.16)
		if mode == M.BUMPER: p = Vector3(0, 0.55, -L * 0.5 - 0.05)
		if mode == M.COCKPIT and cab:
			# the head leans against the forces, looks a little into the bend and wherever the driver wants
			var want := Vector2(Input.get_axis("lk_l", "lk_r") * 1.9, Input.get_axis("lk_u", "lk_d") * 0.7) + mlook; if Phone.on: want += Vector2(Phone.look.x * 1.9, Phone.look.y * 0.7)
			var k := 1.0 - exp(-dt * 9.0); look = look.lerp(want + Vector2(v.steer * 0.16 * clampf(s / 12.0, 0.0, 1.0), 0.0), k); var tg := Vector3(clampf(-v.g_lat * 0.016, -0.035, 0.035), -0.004 * absf(v.g_lat), clampf(v.g_long * 0.018, -0.03, 0.03)); hv += ((tg - hd) * 95.0 - hv * 13.0) * minf(dt, 0.03); hd += hv * minf(dt, 0.03)
			p = cab.eye + hd + Vector3(sin(look.x) * 0.10, 0.0, -(1.0 - cos(look.x)) * 0.04)
			var up: Node3D = cab; var rel := Transform3D.IDENTITY; while up != null and up != v: rel = up.transform * rel; up = up.get_parent() as Node3D
			x = x * rel      # the head sits in the body, which leans and dives on its springs
		elif mode == M.COCKPIT:
			var st: Array = v.vis.meta.steer.pos; var e: Vector2 = SEAT.get(v.vis.id, Vector2(0.30, 0.55)); p = Vector3(st[0], st[2] + e.x, -st[1] + e.y)
		var b := x.basis.orthonormalized()
		if look_back: b = b.rotated(b.y, PI)
		if mode == M.COCKPIT and cab and not look_back: b = b.rotated(b.y, -look.x); b = b.rotated(b.x, -look.y - 0.045)
		if mode == M.HOOD: b = b.rotated(b.x, 0.075)   # more road, less bonnet
		global_transform = Transform3D(b, x * p); fv = lerpf(fv, base_fov + (4.0 if mode != M.COCKPIT else 2.0) + spd * (16.0 if mode != M.COCKPIT else 6.0) + nit * 1.5, 1.0 - exp(-dt * 4.0))
	var a := (shake * 0.05 + pow(spd, 3.0) * 0.007 + (0.008 if v.nitro_on > 0 else 0.0)) * shake_mul
	if a > 0.0001: rotate_object_local(Vector3.RIGHT, noise.get_noise_2d(t * 26.0, 0.0) * a); rotate_object_local(Vector3.UP, noise.get_noise_2d(0.0, t * 26.0) * a)
	fov = clampf(fv, 40.0, 105.0); _clear()
## a car that rolls through the lens is taken out of the picture for that moment, instead of filling the screen with its inside
var _hid := []; var others: Array = []; var _ball: PhysicsShapeQueryParameters3D
func _clear() -> void:
	for n in _hid: if is_instance_valid(n): n.visible = true
	_hid.clear()
	if _ball == null: var sp := SphereShape3D.new(); sp.radius = 0.95; _ball = PhysicsShapeQueryParameters3D.new(); _ball.shape = sp; _ball.collision_mask = 4 | 8
	var S := get_world_3d().direct_space_state; _ball.transform = Transform3D(Basis(), global_position - global_basis.z * 0.35); _ball.exclude = [v.get_rid()]
	for h in S.intersect_shape(_ball, 6): _hide(h.collider)
	for r2 in others:      # the cars of the race are asked for where they are drawn: while time runs back the physics comes one picture later
		if r2 == v or not is_instance_valid(r2) or r2.global_position.distance_squared_to(global_position) > 36.0: continue
		var q2: Vector3 = r2.shown().affine_inverse() * global_position; var z2: Array = r2.vis.meta.size
		if absf(q2.x) < float(z2[0]) * 0.5 + 0.45 and absf(q2.z) < float(z2[1]) * 0.5 + 0.6 and q2.y > -0.4 and q2.y < float(z2[2]) + 0.4: _hide(r2)
	if mode <= M.FAR or special != "":      # nothing big between the lens and the own car
		var tg: Node3D = sp_target if special == "takedown" and is_instance_valid(sp_target) else v; var a := global_position; var b := tg.global_position + Vector3.UP * 0.7; var q := PhysicsRayQueryParameters3D.create(a, a + (b - a).limit_length(3.4), 4 | 8, [v.get_rid()] if not tg is CollisionObject3D else [v.get_rid(), tg.get_rid()]); q.hit_from_inside = true; var r := S.intersect_ray(q)
		if not r.is_empty(): _hide(r.collider)
func _hide(c: Object) -> void:
	var n: Node3D = c.vis if c is Vehicle else c as Node3D
	if n and n.visible: n.visible = false; _hid.append(n)
var wdir := Vector3.ZERO
func _ray(a: Vector3, b: Vector3) -> Dictionary: return get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(a, b, 3))
## crash camera: a fixed world direction beside the car, on the side with more open space
func _pick_side(tp: Vector3) -> void:
	var h := global_position - tp; h.y = 0.0; h = h.normalized() if h.length() > 0.5 else Vector3.BACK; var best := -1.0
	for an in [0.75, -0.75, 0.2, -0.2]:
		var q := h.rotated(Vector3.UP, an); var r := _ray(tp + Vector3.UP * 0.5, tp + q * 7.5 + Vector3.UP * 0.9); var l := 7.5 if r.is_empty() else tp.distance_to(r.position)
		if l > best + 0.4: best = l; wdir = q
func start_special(nm: String, target: Node3D = null) -> void: wdir = Vector3.ZERO; special = nm; sp_t = 0.0; sp_target = target; pos = global_position
func end_special() -> void: special = ""; snap()
func _special(dt: float, x: Transform3D, L: float) -> void:
	sp_t += dt; var c := x.origin + Vector3.UP * 0.7
	match special:
		"wreck", "takedown":
			var tg := sp_target if sp_target and is_instance_valid(sp_target) else v; var tp: Vector3 = (tg.shown() if tg is Vehicle else tg.get_global_transform_interpolated()).origin + Vector3.UP * 0.6; var fl := v.cpoint[0].y
			if wdir == Vector3.ZERO: _pick_side(tp)
			var w := tp + wdir * 6.4; w.y = clampf(tp.y + 1.1, fl + 0.8, fl + 2.6); var r := _ray(tp + Vector3.UP * 0.5, w)
			if not r.is_empty(): w = r.position - (w - tp).normalized() * 0.5
			pos = pos.lerp(w, 1.0 - exp(-dt * 7.0)); var h := pos - tp; var room: float = minf(4.6, w.distance_to(tp))
			if h.length() < room: pos = tp + (h.normalized() if h.length() > 0.5 else wdir) * room   # never inside the tumbling car
			global_position = pos; look_at(tp, Vector3.UP); fov = lerpf(fov, 52.0, dt * 5.0)
		"orbit": orbit.x += dt * 0.22; _orb(c)
		"finish": orbit.x += dt * 0.35; orbit_d = 6.4; _orb(c)
		"photo": _orb(c)
		"intro": pass
func _orb(c: Vector3) -> void: global_position = c + Vector3(sin(orbit.x) * cos(orbit.y), sin(orbit.y), cos(orbit.x) * cos(orbit.y)) * orbit_d; look_at(c, Vector3.UP); fov = lerpf(fov, 46.0, 0.1)
