class_name Vehicle
extends RigidBody3D
## Full vehicle dynamics: ray-cast double-rate suspension, combined-slip Magic Formula tyres with load
## sensitivity, limited-slip differentials, engine with turbo lag, gearbox, ABS / TCS / ESC, aero, plus an
## arcade layer (drift control, nitro, air control) that can be switched off for simulation handling.
signal hit(strength: float, point: Vector3, other: Node)
signal shifted(up: bool)
signal landed(strength: float, air: float)
signal wrecked
signal nitro_level(l: int)
signal mode_changed(k: String, ok: bool)

const SUBS := 3
const MASK := 1
const SOLID := 2 | 4 | 8 | 16      # drivable surfaces (1) are handled by the suspension only
var spec: Dictionary
var vis: CarVisual
var arcade := true
var ai := false
var auto_gear := true
var abs_on := true; var tcs_on := true; var esc_on := true
# inputs
var in_throttle := 0.0; var in_brake := 0.0; var in_steer := 0.0; var in_hand := false; var in_nitro := false
var enabled := true
# state
var speed := 0.0            # m/s along the car
var rpm := 0.0; var gear := 1; var shift_t := 0.0; var throttle := 0.0; var boost := 0.0
var steer := 0.0
var omega := [0.0, 0.0, 0.0, 0.0]; var comp := [0.0, 0.0, 0.0, 0.0]; var vcomp := [0.0, 0.0, 0.0, 0.0]
var load_n := [0.0, 0.0, 0.0, 0.0]; var slip := [0.0, 0.0, 0.0, 0.0]; var slip_long := [0.0, 0.0, 0.0, 0.0]; var temp := [70.0, 70.0, 70.0, 70.0]
var contact := [false, false, false, false]; var cpoint: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, Vector3.ZERO]; var cnormal: Array[Vector3] = [Vector3.UP, Vector3.UP, Vector3.UP, Vector3.UP]
var surface := ["road", "road", "road", "road"]
var grounded := 4; var air_t := 0.0
var drift := false; var drift_dir := 0.0; var drift_t := 0.0; var beta := 0.0
var nitro := 0.35; var nitro_on := 0; var nitro_cool := 0.0; var nitro_prev := false; var nitro_t := 0.0
var spin_t := 0.0; var odo := 0.0; static var wind := Vector3.ZERO
var g_lat := 0.0; var g_long := 0.0; var _pv := Vector3.ZERO
var wreck_t := 0.0; var ghost_t := 0.0
var grip_mul := 1.0; var power_mul := 1.0
var rev := false
# clutch and engine as a flywheel of its own; what the ears need to know about it
var locked := false; var cut_t := 0.0; var shift_up := true; var eng_load := 0.0; var ign_cut := false; var limiter := false; var _je := 0.16
var draft := 0.0; var btemp := [60.0, 60.0, 60.0, 60.0]; var _sa := [0.0, 0.0, 0.0, 0.0]; var _bn := [0.0, 0.0, 0.0, 0.0]; var _dt_n := 0
static var all: Array[Vehicle] = []; static var _rn1: FastNoiseLite; static var _rn2: FastNoiseLite
var pud := [0.0, 0.0, 0.0, 0.0]; var wat := [0.0, 0.0, 0.0, 0.0]; var grip := [1.0, 1.0, 1.0, 1.0]; var aqua := 0.0; var grip_avg := 1.0; var feel := 2; var soft := 1.0; static var _pn := PackedByteArray(); static var _pv_n := 0.5
## standing water under a wheel, 0..1: the same pattern the road shader paints
static func puddle(p: Vector3) -> float:
	if _pn.is_empty():
		var im: Image = (load("res://assets/tex/noise.png") as Texture2D).get_image(); if im.is_compressed(): im.decompress()
		im.convert(Image.FORMAT_RGB8); var d := im.get_data(); var n := im.get_width() * im.get_height(); _pn.resize(n); for i in n: _pn[i] = d[i * 3 + 1]
	if p.z < -903.0 and absf(p.x) < 250.0 and p.y < 53.0: return 0.0
	var a := _pn[(int(floorf(p.z * 6.144)) & 511) * 512 + (int(floorf(p.x * 6.144)) & 511)]; var b := _pn[(int(floorf(p.z * 56.32)) & 511) * 512 + (int(floorf(p.x * 56.32)) & 511)]
	_pv_n = (a * 0.7 + b * 0.3) / 255.0; return smoothstep(0.56, 0.72, _pv_n)
var _k := [0.0, 0.0]; var _c := [0.0, 0.0]; var _fs := [0.0, 0.0]; var _wp: Array[Vector3] = []; var _r := [0.34, 0.34, 0.34, 0.34]
var _q: Array[PhysicsRayQueryParameters3D] = []
var _tqm := 1.0; var _tqx: PackedFloat32Array; var _tqy: PackedFloat32Array
var _iw := 1.3; var abs_active := false; var tcs_active := false; var esc_active := false
var wheel_base := 2.6
var _spin_dir := 1.0
var last_dir := 1.0

# --- drive mode (see drive_mode.gd) and lamps
var dm := ""; var md := {}; var _front := 0.0; var _rmul := 1.0; var _k0 := [0.0, 0.0]; var _c0 := [0.0, 0.0]
var lamps := 0; var high := false; var hazard := false      # 0 by themselves when it gets dark, 1 off, 2 on
func modes() -> Array: return DriveMode.list(spec)
var sig := 0; var sig_t := 0.0      # turn signal: -1 left, 1 right, goes out by itself after the corner
# --- helpers for the driver
var launch := 0.0; var lc_t := 0.0; var cruise := 0.0      # launch control: 0..1 armed, seconds of help left ; cruise control m/s
# --- off-road gear: body height (m), tyre pressure step, winch
var hgt := 0.0; var hgt_i := 0; var psi := 0; var winch := Vector3.INF; var winch_l := 0.0; var winch_f := 0.0
const HGT := [0.0, 0.085, -0.045]
const PSI := [[1.0, 1.0, 0.0], [0.955, 1.13, 0.010], [0.89, 1.25, 0.024]]      # grip on tarmac, grip on loose ground, extra rolling resistance  (2.4 / 1.6 / 1.0 bar)
func offroad() -> bool: return float(spec.get("trv", 0.0)) > 0.15
# --- mechanical damage (can be switched off in the settings)
signal broke(part: String)
var dmg_on := false; var dmg_k := 1.0; var dmg_eng := 0.0; var dmg_pull := 0.0; var dmg_t := [0.0, 0.0, 0.0, 0.0]; var dmg_s := [0.0, 0.0, 0.0, 0.0]
## where the car is drawn: between two steps of the physics while driving, exactly on its place while a recording is shown
var raw := 0
func shown() -> Transform3D: return global_transform if physics_interpolation_mode == PHYSICS_INTERPOLATION_MODE_OFF or Engine.get_process_frames() <= raw else get_global_transform_interpolated()
func fix() -> void: dmg_eng = 0.0; dmg_pull = 0.0; dmg_t = [0.0, 0.0, 0.0, 0.0]; dmg_s = [0.0, 0.0, 0.0, 0.0]
func damaged() -> bool: return dmg_eng > 0.12 or dmg_t.max() > 0.5 or dmg_s.max() > 0.2
func _damage(st: float, p: Vector3) -> void:
	if not dmg_on or st < 5.5 or ghost_t > 0.0: return
	var sv := clampf((st - 5.5) / 24.0, 0.0, 1.0) * (0.35 if ai else dmg_k); var q := to_local(p); var L: float = vis.meta.size[1]; var W: float = vis.meta.size[0]
	if q.z < -L * 0.28: dmg_eng = minf(dmg_eng + sv * 0.62, 1.0); if dmg_eng > 0.35 and dmg_eng - sv * 0.62 <= 0.35: broke.emit("eng")
	if absf(q.x) > W * 0.27:
		var k := (0 if q.z < 0.0 else 2) + (0 if q.x < 0.0 else 1); dmg_s[k] = minf(dmg_s[k] + sv * 0.70, 1.0); if k < 2: dmg_pull = clampf(dmg_pull + signf(q.x) * sv * 0.05, -0.05, 0.05)
		if sv > 0.42 and dmg_t[k] < 0.5 and not ai: dmg_t[k] = 1.0; broke.emit("tyre")
func set_mode(k: String) -> bool:
	if not DriveMode.M.has(k): return false
	if (k == "low" or dm == "low") and absf(speed) > 50.0 / 3.6 and dm != "" and k != dm and k == "low": mode_changed.emit(k, false); return false      # the low range only goes in at walking pace
	dm = k; md = DriveMode.M[k]; _front = DriveMode.front(md, spec.front); _rmul = float(md.get("ratio", 1.0)); var q := float(md.get("stiff", 1.0))
	for a in 2: _k[a] = _k0[a] * q; _c[a] = _c0[a] * sqrt(q)
	locked = false; mode_changed.emit(k, true); return true
func next_mode() -> void:
	var l := modes(); var i := l.find(dm); var k: String = l[(i + 1) % l.size()]
	if k == "low" and absf(speed) > 50.0 / 3.6: mode_changed.emit(k, false); k = l[0]; if k == dm: return
	set_mode(k)
var _rv := 0.0; var _dif := 0.0; var _bal := 0.62
var _tv := 0.13   # how far a wheel can drop: long legs on the off-roaders
func _enter_tree() -> void: if not all.has(self): all.append(self)
func _exit_tree() -> void: all.erase(self)
## height error of a real road: long waves that move the body, short ones that work the dampers (metres)
static func rough(p: Vector3, sf: String) -> float:
	if _rn1 == null:
		_rn1 = FastNoiseLite.new(); _rn1.noise_type = FastNoiseLite.TYPE_SIMPLEX; _rn1.frequency = 0.045; _rn1.fractal_octaves = 2; _rn1.seed = 11
		_rn2 = FastNoiseLite.new(); _rn2.noise_type = FastNoiseLite.TYPE_VALUE; _rn2.frequency = 0.42; _rn2.fractal_type = FastNoiseLite.FRACTAL_NONE; _rn2.seed = 5
	var t: Array = Tyre.at(sf); var a: float = t[5]; var b: float = t[6]
	return _rn1.get_noise_2d(p.x, p.z) * a + _rn2.get_noise_2d(p.x, p.z) * b
func setup(id: String, opts := {}) -> Vehicle:
	spec = CarLibrary.tuned(id, opts.get("up", [])); var tn: Dictionary = opts.get("tune", {}); _dif = float(tn.get("dif", 0.0)); _bal = float(tn.get("bal", 0.62))
	if not tn.is_empty(): spec = spec.duplicate(); spec.final = float(spec.final) * float(tn.get("fin", 1.0)); spec.vmax = float(spec.vmax) * minf(1.0, 1.06 / float(tn.get("fin", 1.0))) if float(tn.get("fin", 1.0)) > 1.06 else float(spec.vmax); spec.sus = float(spec.get("sus", 2.0)) * sqrt(float(tn.get("spr", 1.0))); spec.lock = float(spec.lock) * float(tn.get("str", 1.0))
	vis = CarVisual.new(); vis.setup(id, {"paint": opts.get("paint", spec.paint), "finish": opts.get("finish", spec.finish), "rims": opts.get("rims", Color(0.62, 0.63, 0.65))})
	add_child(vis); _tv = float(spec.get("trv", 0.13))
	mass = spec.mass; var s: Array = vis.meta.size
	_wp = vis.wheel_pos; for i in 4: _r[i] = vis.radii[i]
	var zf := (_wp[0].z + _wp[1].z) * 0.5; var zr := (_wp[2].z + _wp[3].z) * 0.5; wheel_base = zr - zf
	var cgz := lerpf(zr, zf, spec.wd)
	center_of_mass_mode = RigidBody3D.CENTER_OF_MASS_MODE_CUSTOM; center_of_mass = Vector3(0, spec.cg, cgz)
	var L: float = s[1]; var W := minf(s[0], 2.05); var Hh: float = s[2]
	inertia = Vector3(mass * (L * L + Hh * Hh) / 12.0 * 1.05, mass * (L * L + W * W) / 12.0 * 1.05, mass * (W * W + Hh * Hh) / 12.0 * 1.25)
	var pm := PhysicsMaterial.new(); pm.friction = 0.17; pm.bounce = 0.10; physics_material_override = pm
	linear_damp_mode = RigidBody3D.DAMP_MODE_REPLACE; angular_damp_mode = RigidBody3D.DAMP_MODE_REPLACE; linear_damp = 0.0; angular_damp = 0.05; can_sleep = false; continuous_cd = true; contact_monitor = true; max_contacts_reported = 4; collision_layer = 4; collision_mask = SOLID
	var c1 := CollisionShape3D.new(); var hull := ConvexPolygonShape3D.new(); var y0 := 0.20; var y1 := Hh * 0.56; var hw := W * 0.5; var hl := L * 0.5; var b := 0.22
	hull.points = PackedVector3Array([Vector3(-hw + b, y0, -hl), Vector3(hw - b, y0, -hl), Vector3(-hw, y0, -hl + b * 2), Vector3(hw, y0, -hl + b * 2), Vector3(-hw, y0, hl - b), Vector3(hw, y0, hl - b), Vector3(-hw + b, y0, hl), Vector3(hw - b, y0, hl), Vector3(-hw + b, y1 * 0.8, -hl + 0.1), Vector3(hw - b, y1 * 0.8, -hl + 0.1), Vector3(-hw, y1, -hl * 0.4), Vector3(hw, y1, -hl * 0.4), Vector3(-hw, y1, hl - b), Vector3(hw, y1, hl - b)])
	c1.shape = hull; add_child(c1)
	var c2 := CollisionShape3D.new(); var bx := BoxShape3D.new(); bx.size = Vector3(W * 0.66, Hh * 0.42, L * 0.42); c2.shape = bx; c2.position = Vector3(0, Hh * 0.77, L * 0.04); add_child(c2)
	var ff: float = spec.wd * mass * 9.81 * 0.5; var fr: float = (1.0 - spec.wd) * mass * 9.81 * 0.5; _fs = [ff, fr]
	for a in 2:
		var ms: float = _fs[a] / 9.81; var f: float = spec.get("sus", 2.0) * (1.0 if a == 0 else 1.08); _k[a] = ms * pow(TAU * f, 2.0); _c[a] = 2.0 * sqrt(_k[a] * ms)
	_k0 = _k.duplicate(); _c0 = _c.duplicate(); _front = spec.front
	for i in 4:
		var q := PhysicsRayQueryParameters3D.new(); q.collision_mask = MASK; q.exclude = [get_rid()]; q.hit_back_faces = false; _q.append(q)
	_tqx = PackedFloat32Array(); _tqy = PackedFloat32Array()
	for p in spec.tq: _tqx.append(p[0]); _tqy.append(p[1]); _tqm = maxf(_tqm, p[1])
	_je = 0.10 + _tqm * 0.00011
	body_entered.connect(_on_body)
	return self

func torque_at(r: float) -> float:
	var n := _tqx.size()
	if r <= _tqx[0]: return _tqy[0]
	for i in range(1, n):
		if r <= _tqx[i]: return lerpf(_tqy[i - 1], _tqy[i], (r - _tqx[i - 1]) / (_tqx[i] - _tqx[i - 1]))
	return _tqy[n - 1] * maxf(0.0, 1.0 - (r - _tqx[n - 1]) / 400.0)

func ratio() -> float:
	if rev: return -spec.gears[0] * spec.final * _rmul
	return spec.gears[gear - 1] * spec.final * _rmul

func place(t: Transform3D, v := 0.0) -> void:
	global_transform = t; linear_velocity = -t.basis.z * v; angular_velocity = Vector3.ZERO; reset_physics_interpolation()
	for i in 4: omega[i] = v / _r[i]; comp[i] = 0.0; vcomp[i] = 0.0
	drift = false; spin_t = 0.0; wreck_t = 0.0; air_t = 0.0; _pv = linear_velocity; rev = false; gear = 1; locked = false; shift_t = 0.0; cut_t = 0.0; rpm = spec.idle; _sa = [0.0, 0.0, 0.0, 0.0]
	if auto_gear or ai:
		while gear < spec.gears.size() and v / _r[2] * spec.gears[gear - 1] * spec.final * 9.549 > spec.red * 0.8: gear += 1

func _physics_process(dt_: float) -> void: var t0_ := Time.get_ticks_usec(); _phys(dt_); Prof.add("vehicle.p", t0_)
## a ton and a half of steel: blows turn into sliding and spinning, hardly into height
func _heavy(lv: Vector3, av: Vector3, up: Vector3, top: float) -> void:
	if lv.y > top: linear_velocity.y = top
	var y := av.dot(Vector3.UP); var rest := av - Vector3.UP * y; angular_velocity = Vector3.UP * clampf(y, -4.2, 4.2) + rest.limit_length(3.0)
	if get_contact_count() > 0 and up.y < 0.75: var k := minf(get_physics_process_delta_time() * 1.6, 0.2); linear_velocity.x *= 1.0 - k; linear_velocity.z *= 1.0 - k      # metal scraping over the road
func _phys(dt: float) -> void:
	if spec.is_empty(): return
	if linear_velocity.y > 12.0: linear_velocity.y = 12.0
	if angular_velocity.length_squared() > 196.0: angular_velocity = angular_velocity.normalized() * 14.0
	var xf := global_transform; var bs := xf.basis; var up := bs.y; var fwd := -bs.z; var right := bs.x
	var com := xf * center_of_mass; var lv := linear_velocity; var av := angular_velocity
	speed = lv.dot(fwd); var vabs := lv.length(); var vlat := lv.dot(right)
	var acc := (lv - _pv) / dt; _pv = lv; g_lat = lerpf(g_lat, acc.dot(right) / 9.81, 0.15); g_long = lerpf(g_long, acc.dot(fwd) / 9.81, 0.15)
	ghost_t = maxf(ghost_t - dt, 0.0); odo += speed * dt
	if dmg_eng > 0.0 and (ai or dmg_k < 0.9): dmg_eng = maxf(dmg_eng - dt * (0.012 if ai else 0.006), 0.0)      # on the light setting the engine gets over it by and by
	if wreck_t > 0.0:
		wreck_t -= dt; _heavy(lv, av, up, 2.0)
	elif up.y < 0.55 and air_t > 0.0: _heavy(lv, av, up, 2.6)
	elif arcade and fwd.y > 0.30 and grounded < 4 and grounded > 0:      # the nose comes up: weight pulls it down again, no car stands on its tail
		var pr := av.dot(right); if pr > 0.0: angular_velocity -= right * pr * (1.0 - exp(-dt * 16.0))
		apply_torque(-right * inertia.x * smoothstep(0.30, 0.62, fwd.y) * 26.0)
	var ctl := enabled and wreck_t <= 0.0
	var thr := in_throttle if ctl else 0.0; var brk := in_brake if ctl else (0.6 if wreck_t <= 0.0 else 0.0); var st := clampf(in_steer, -1.0, 1.0) if ctl else 0.0; var hand := in_hand and ctl
	# --- reverse logic for automatic gearbox
	if not ctl and rev: rev = false; gear = 1
	if (auto_gear or ai) and ctl:
		if rev:
			_rv = _rv + dt if thr > 0.1 else 0.0
			if thr > 0.1 and (speed > -1.5 or _rv > 0.7): rev = false; gear = 1; _rv = 0.0      # sliding backwards down a hill: first gear pulls it round
			else: var t := thr; thr = brk; brk = t
		elif brk > 0.1 and speed < 1.2 and thr < 0.1: rev = true; thr = brk; brk = 0.0
	# launch control: full throttle against the brake holds the best revs, letting go of the brake sends the car off with the tyres just biting
	if ctl and not ai and not rev and speed < 1.0 and thr > 0.85 and brk > 0.6: launch = minf(launch + dt * 2.5, 1.0); lc_t = 0.0
	elif launch > 0.6 and thr > 0.6 and brk < 0.4: lc_t = 2.6; launch = 0.0; boost = 1.0; throttle = 1.0
	elif enabled: launch = 0.0
	lc_t = maxf(lc_t - dt, 0.0) if thr > 0.5 else 0.0
	if cruise > 0.0:
		if brk > 0.05 or not ctl or rev or hand or grounded < 2: cruise = 0.0; mode_changed.emit("cruise_off", true)
		elif thr < 0.05: thr = clampf((cruise - speed) * 0.35 + 0.18, 0.0, 1.0); if speed > cruise + 2.5: brk = clampf((speed - cruise - 2.5) * 0.10, 0.0, 0.35)
	if sig != 0:      # the lever falls back once the wheel comes round again
		if signf(in_steer) == float(sig) and absf(in_steer) > 0.45 and absf(speed) > 2.0: sig_t += dt
		elif sig_t > 0.35 and absf(in_steer) < 0.12: sig = 0; sig_t = 0.0
	if md.has("hill") and thr < 0.05 and brk < 0.05 and grounded > 2 and speed > 3.2 and fwd.y < -0.05: brk = clampf((speed - 3.2) * 0.16, 0.0, 0.55)      # low range: the car walks downhill by itself
	# --- steering
	var lock := deg_to_rad(spec.lock); var sp := absf(speed)
	soft = 0.0 if not arcade else (1.0 if ai or feel >= 2 else 0.42); var ay: float = lerpf(11.0, 17.0, soft) * spec.mu * lerpf(1.0, grip_avg, 0.7)
	var lim := minf(lock, atan(wheel_base * ay / maxf(sp * sp, 1.0)) + deg_to_rad(5.0 if arcade else 7.5))
	var target := -st * lim - dmg_pull * clampf(sp * 0.1, 0.0, 1.0)
	if not arcade and sp > 6.0: target += clampf(atan2(vlat, sp), -0.5, 0.5) * -0.35   # caster self-alignment / counter steer help
	if drift: target = clampf(atan2(vlat, maxf(sp, 1.0)) * -0.9 + target * 0.35, -lock, lock)
	steer = move_toward(steer, target, dt * (lerpf(5.5, 2.6, clampf(sp / 70.0, 0.0, 1.0)) if arcade else 3.6) * float(md.get("steer", 1.0)))
	if hgt != HGT[hgt_i]: hgt = move_toward(hgt, HGT[hgt_i], dt * 0.075)
	# --- suspension rays
	var space := get_world_3d().direct_space_state; grounded = 0; var nx := [0.0, 0.0, 0.0, 0.0]
	for i in 4:
		var a := 0 if i < 2 else 1; var hp := xf * (_wp[i] + Vector3(0, 0.42, 0)); var q := _q[i]; q.from = hp; q.to = hp - up * (0.42 + _r[i] + 0.13 + maxf(hgt, 0.0))
		var h := space.intersect_ray(q)
		if h.is_empty():
			contact[i] = false; pud[i] = 0.0; wat[i] = 0.0; comp[i] = move_toward(comp[i], -_tv, dt * 1.6); vcomp[i] = 0.0; load_n[i] = 0.0; continue
		var d: float = (hp - h.position).length() - rough(h.position, surface[i]); var x := clampf(0.42 + _r[i] - d + hgt - 0.035 * float(dmg_t[i]) - 0.02 * float(dmg_s[i]), -_tv, 0.22 + (_tv - 0.13) * 0.4); var vx: float = clampf((x - comp[i]) / dt, -4.0, 4.0) if contact[i] else 0.0
		var over: float = 0.42 + _r[i] - d - 0.19
		if over > 0.0 and wreck_t <= 0.0: # hard bump stop: never let the chassis sink through steep ramps
			var rp: Vector3 = h.position - xf.origin; var pv: float = (lv + av.cross(rp - xf.basis * center_of_mass)).dot(h.normal); var need := minf(over * 9.0, 1.4) - pv
			if need > 0.0: apply_impulse(h.normal * need * mass * 0.26, rp)
		comp[i] = x; vcomp[i] = vx; contact[i] = true; cpoint[i] = h.position; cnormal[i] = h.normal; grounded += 1; nx[i] = x
		surface[i] = h.collider.get_meta("surface", "road") if h.collider else "road"
		if surface[i] == "ground": surface[i] = Tyre.ground.call(h.position) if Tyre.ground.is_valid() else "grass"
		if Tyre.cold > 0.5:      # the same ice that the eye sees
			if surface[i] in ["road", "walk", "gravel"]: puddle(h.position); surface[i] = ("ice" if _pv_n > 0.585 else "pack") if not (h.collider and h.collider.has_meta("dry")) and not _covered(h.position) else surface[i]
			elif surface[i] != "rock": surface[i] = "snow"
		pud[i] = lerpf(pud[i], puddle(h.position), minf(1.0, dt * 40.0)) if _wet > 0.05 and (surface[i] == "road" or surface[i] == "gravel") else 0.0
		wat[i] = Tyre.film(h.position, _wet, pud[i], _pv_n) * (0.55 if i >= 2 and absf(beta) < 0.06 and speed > 5.0 else 1.0) if surface[i] == "road" or surface[i] == "walk" else 0.0      # the rear wheels follow in the track that the front ones have cleared
	if grounded == 0 and up.y > 0.2:   # safety net: a chassis that got below the road surface is put back on it
		var qs := PhysicsRayQueryParameters3D.create(xf.origin + Vector3.UP * 2.4, xf.origin + Vector3.UP * 0.05, MASK, [get_rid()]); qs.hit_back_faces = false; var hs := space.intersect_ray(qs)
		if not hs.is_empty() and hs.normal.y > 0.5: global_position.y = hs.position.y + 0.06; linear_velocity.y = maxf(linear_velocity.y, 0.0)
	if air_t > 0.25 and grounded > 0: land_t = 0.45
	if land_t > 0.0 and wreck_t <= 0.0:   # dampers swallow the landing: no second hop
		land_t -= dt; var nn := Vector3.ZERO
		for i in 4:
			if contact[i]: nn += cnormal[i]
		if grounded > 0:
			nn = nn.normalized(); var vn := linear_velocity.dot(nn)
			if vn > 0.35: apply_central_impulse(-nn * (vn - 0.35) * mass * (1.0 - exp(-dt * 45.0)))
	var FZ := [0.0, 0.0, 0.0, 0.0]; var ride: float = 0.6 * vabs * vabs * (spec.df * 1.1 + (0.9 if arcade else 0.0)) * 0.25 * 0.80   # ride-height control carries most of the downforce
	for i in 4:
		if not contact[i]: continue
		var a := 0 if i < 2 else 1; var o := i ^ 1; var F: float = _fs[a] + _k[a] * comp[i] + _c[a] * vcomp[i] * (0.34 if vcomp[i] > 0.0 else 0.62)
		F += _k[a] * (0.55 if a == 0 else 0.40) * (comp[i] - comp[o]) * 0.5 + ride * clampf(1.0 + comp[i] * 8.0, 0.0, 1.0)
		if comp[i] > _tv * 0.54: F += _k[a] * 0.42 * pow((comp[i] - _tv * 0.54) / (_tv * 0.69), 2.0) + (_c[a] * 1.1 * vcomp[i] if vcomp[i] > 0.0 else 0.0)
		FZ[i] = clampf(F, 0.0, _fs[a] * 9.0); load_n[i] = FZ[i]
		apply_force(cnormal[i] * FZ[i], cpoint[i] + up * 0.1 - xf.origin)
	# --- aero
	var q2 := 0.6 * vabs * vabs
	_dt_n += 1
	if _dt_n % 8 == 0:   # running in the hole that another car punches into the air
		var dr := 0.0
		if vabs > 25.0:
			for o in all:
				if o == self or not is_instance_valid(o) or o.wreck_t > 0.0: continue
				var q: Vector3 = o.global_position - xf.origin; var al := q.dot(fwd)
				if al > 2.0 and al < 32.0 and o.linear_velocity.dot(fwd) > 15.0: dr = maxf(dr, (1.0 - smoothstep(9.0, 32.0, al)) * (1.0 - smoothstep(0.9, 2.3, absf(q.dot(right)))))
		draft = lerpf(draft, dr, 0.25)
	if wind != Vector3.ZERO and not freeze: apply_central_force(wind * mass * (1.0 if grounded > 0 else 1.6)); apply_torque(Vector3.UP * wind.dot(global_basis.x) * mass * 0.045)
	if vabs > 1.0: apply_central_force(-lv / vabs * q2 * spec.cda * (1.0 - 0.42 * draft))
	if grounded > 0: apply_force(-up * q2 * (spec.df * 1.1 + (0.9 if arcade else 0.0)), com + bs.z * (spec.wd - 0.5) * wheel_base * -0.3 - xf.origin)
	# --- drivetrain
	var rt := ratio(); var r2: float = _r[2]; var fshare: float = _front
	if md.has("auto"):      # the centre clutch sends the torque to the axle that still holds
		_front = lerpf(_front, clampf(float(spec.front) + (maxf(slip_long[2], slip_long[3]) - maxf(slip_long[0], slip_long[1])) * 0.22, 0.12, 0.72), 1.0 - exp(-dt * 9.0)); fshare = _front
	var wd: float = (omega[0] + omega[1]) * 0.5 * fshare + (omega[2] + omega[3]) * 0.5 * (1.0 - fshare)
	var tr := absf(wd * rt) * 9.549; var red: float = spec.red; var idle: float = spec.idle; var Tm := 0.0; ign_cut = false; limiter = false; var ie := 0.0
	throttle = move_toward(throttle, thr, dt * (float(md.get("rate", 9.0)) if thr > throttle else 9.0)); cut_t = maxf(cut_t - dt, 0.0)
	boost = move_toward(boost, throttle if cut_t <= 0.0 else 0.4, dt * (2.4 if boost < throttle else 5.0) * clampf(rpm / 4000.0, 0.3, 1.2))
	var pk: float = (1.0 - spec.turbo * (1.0 - boost) * 0.75) * power_mul * lerpf(1.0, 1.22, soft) * float(md.get("power", 1.0)) * (1.0 - 0.48 * dmg_eng)
	if idle <= 0.0:      # electric: one fixed gear, torque at once
		if shift_t > 0.0: shift_t -= dt
		rpm = lerpf(rpm, tr, 1.0 - exp(-dt * 40.0)); Tm = torque_at(tr) * throttle * pk - (0.10 * _tqm * minf(tr / 1500.0, 1.0) * (1.0 - throttle) if grounded > 0 else 0.0) * signf(wd * rt)
		if tr > red: Tm = minf(Tm, 0.0)
		eng_load = throttle; ie = 0.4 * 4.0
	else:
		var th := throttle; var sh := shift_t > 0.0
		if not enabled and wreck_t <= 0.0 and not ai: th = in_throttle      # playing with the throttle on the grid
		if sh:
			shift_t -= dt
			if shift_up: th = 0.0; ign_cut = true
			else: th = 0.75 if rpm < tr * 0.99 else 0.0      # heel and toe blip
		var top := red + 80.0 if enabled else red * 0.70
		if launch > 0.05: top = red * 0.56; th = 1.0
		if rpm > top: cut_t = 0.055; _lim = 0.16
		_lim = maxf(_lim - dt, 0.0); limiter = _lim > 0.0
		if cut_t > 0.0: th = 0.0; ign_cut = true
		var fr := _tqm * (0.035 + 0.085 * rpm / red); var Te := torque_at(rpm) * th * pk - fr * (1.0 - th)
		eng_load = th
		var back_ := wd * rt < -0.5; var trs := -tr if back_ else tr      # rolling against the gear: the clutch has to pull the car round first
		if locked and (sh or back_ or tr < idle * 1.12): locked = false
		if locked:      # clutch closed: crank and gearbox turn as one
			rpm = tr; Tm = Te * (signf(wd * rt) if th <= 0.0 else 1.0); ie = minf(_je * rt * rt * 0.92, 62.0)
			if tr > red * 1.02: Tm = minf(Tm, -0.10 * _tqm)
		else:
			var cl := 0.0; var bite := idle * 1.12; var cap := _tqm * pk * 1.45 + 60.0
			if not sh and ctl and launch < 0.05: cl = 1.0 if trs > red * 0.34 else clampf((rpm - bite) / (red * (0.40 + 0.12 * thr) - bite), 0.0, 1.0)
			if sh: rpm = lerpf(rpm, maxf(tr, idle), 1.0 - exp(-dt * 3.4 / maxf(spec.shift, 0.03)))
			var Tc := cap * cl * clampf((rpm - trs) / 140.0, -1.0, 1.0)
			if rpm < idle: Te += (idle - rpm) * _tqm * 0.004
			var nr := rpm + (Te - Tc) / _je * 9.549 * dt
			if cl > 0.0 and not back_ and (rpm - tr) * (nr - tr) <= 0.0: nr = tr
			rpm = clampf(nr, idle * 0.72, red + 260.0); Tm = Tc
			if not sh and not back_ and cl > 0.0 and absf(rpm - tr) < 70.0 and tr > idle * 1.15: locked = true
	if speed * 3.6 > minf(spec.vmax * (1.02 if nitro_on == 0 else 1.3), float(md.get("vmax", 999.0))): Tm = minf(Tm, 0.0)
	tcs_active = false
	if (tcs_on or lc_t > 0.0) and thr > 0.0:
		var ms := 0.0
		for i in 4:
			if (i < 2 and fshare > 0.05) or (i >= 2 and fshare < 0.95): ms = maxf(ms, slip_long[i])
		var tk := (0.92 if lc_t > 0.0 else 1.25) * float(md.get("tcs", 1.0))
		if ms > tk: Tm *= clampf(1.0 - (ms - tk) * (0.9 if arcade else 0.75), 0.12 / (_rmul * _rmul), 1.0); tcs_active = true
	var Tax := Tm * rt * 0.92 * float(md.get("eff", 1.0)); var lkd: float = md.get("lock", 0.0); var Tcm := (380.0 + minf(absf(Tax), 9000.0) * 0.40) * lkd; var Tcc := clampf((omega[0] + omega[1] - omega[2] - omega[3]) * 0.5 * 26.0, -Tcm, Tcm) * 0.5
	if auto_gear or ai: _auto_shift(tr, thr)
	_grip()
	# --- tyres, sub-stepped wheel dynamics with implicit spin integration
	var bt: float = spec.brake * mass * 9.81 * r2 * (0.78 if arcade else 0.62); var h := dt / SUBS; abs_active = false
	ie *= 0.25
	for i in 4:
		var a := 0 if i < 2 else 1; var r: float = _r[i]; var share := fshare * 0.5 if a == 0 else (1.0 - fshare) * 0.5; var T := Tax * share
		if share > 0.0:
			var dw: float = omega[i] - omega[i ^ 1]; T -= clampf(dw * 45.0, -1.0, 1.0) * (60.0 + absf(Tax * share) * (0.55 + 0.45 * _dif)) if lkd < 0.5 and not (md.has("lock2") and a == 1) else clampf(dw * 24.0, -4200.0, 4200.0)
			T -= Tcc if a == 0 else -Tcc
		var B := bt * brk * (_bal if a == 0 else 1.0 - _bal) * 0.5 * 2.0 * (1.0 - 0.35 * float(dmg_s[i]))
		if a == 1 and hand: B += mass * 9.81 * r * (0.35 if arcade else 0.8)
		btemp[i] = clampf(btemp[i] + minf(B, mu_lim() * mass * 0.25 * r) * absf(omega[i]) * dt * 0.00016 - (btemp[i] - 40.0) * (0.05 + vabs * 0.0045) * dt, 20.0, 950.0)
		var I: float = _iw + (ie * share * 2.0)
		if not contact[i]:
			omega[i] += T / I * dt; omega[i] = move_toward(omega[i], 0.0, (B / I + 0.4) * dt); slip[i] = 0.0; slip_long[i] = 0.0; continue
		var n := cnormal[i]; var wf := fwd
		if i < 2: wf = fwd.rotated(up, steer)
		wf = (wf - n * wf.dot(n)).normalized(); var ws := wf.cross(n)      # right
		var pv := lv + av.cross(cpoint[i] - com); var vx := pv.dot(wf); var vy := pv.dot(ws)
		var mu: float = spec.mu * grip_mul * lerpf(1.0, 1.32, soft) * float(grip[i]); var ts: Array = Tyre.at(surface[i]); var fz: float = FZ[i]; mu *= 1.0 - 0.10 * clampf(fz / _fs[a] - 1.0, -0.6, 1.6)
		mu *= 1.0 - 0.10 * clampf(absf(temp[i] - 88.0) / 60.0, 0.0, 1.0)
		var fy_scale := 1.0
		if drift and arcade: fy_scale = lerpf(0.72, 0.42, soft) if a == 1 else lerpf(0.80, 0.55, soft)
		var kp: float = 0.105 * ts[2]; var ap: float = (0.145 if a == 0 else 0.132) * ts[2]; var cs: float = ts[3]; var bs_ := Tyre.shape_b(cs); var roll: float = ts[4]; var vr := maxf(absf(vx), 3.0); var Fx := 0.0; var Fy := 0.0; var FD := mu * fz; var w: float = omega[i]; var sfx := 0.0; var sfy := 0.0; var ss := 0.0; var lk := 0.0
		_sa[i] += (-vy / vr - _sa[i]) * minf(1.0, maxf(absf(vx), 2.0) * dt / 0.38); var sa: float = _sa[i]      # a tyre needs about a third of a metre to build up side force
		for k in SUBS:
			lk = (w * r - vx) / vr; var sx := lk / kp; var sy := sa / ap; ss = sqrt(sx * sx + sy * sy) + 1e-6
			var m := sin(cs * atan(bs_ * ss)); Fx = FD * m * sx / ss; Fy = FD * m * sy / ss * fy_scale
			var stiff := FD * 2.6 / (kp * vr) * r * minf(1.0, 1.0 / ss)
			var bb := B
			if abs_on and brk > 0.0 and lk < -0.10 and absf(vx) > 3.0 and not (hand and a == 1): bb *= clampf(1.0 + (lk + 0.10) * 7.0, 0.15, 1.0); abs_active = true
			w += h * (T - Fx * r - roll * fz * r * signf(w)) / (I + h * stiff * r)
			var db := h * bb / (I + h * stiff * r); w = move_toward(w, 0.0, db)
			sfx += Fx; sfy += Fy
		omega[i] = w; Fx = sfx / SUBS; Fy = sfy / SUBS; slip_long[i] = absf(lk) / kp; slip[i] = ss
		if psi > 0 or dmg_t[i] > 0.5: Fx -= signf(vx) * fz * (float(PSI[psi][2]) + (0.075 if dmg_t[i] > 0.5 else 0.0)) * minf(absf(vx), 1.0)      # soft or flat tyres roll hard
		temp[i] = clampf(temp[i] + (absf(lk * vr) * absf(Fx) + absf(vy * Fy)) * 0.000022 * dt * 6.0 - (temp[i] - 55.0) * (0.010 + vabs * 0.0006) * dt, 25.0, 170.0)
		if pud[i] > 0.02 and vabs > 3.0: Fx -= signf(vx) * minf(float(pud[i]) * 0.62 * vx * vx * (1.0 if a == 0 else 0.45), 2600.0) * (0.7 if arcade else 1.0)      # ploughing through standing water: a tug at the wheel
		if ts[7] > 0.0 and vabs > 1.0: var dg: float = ts[7] * fz * 0.16 * minf(vabs / 12.0, 1.0) * (1.0 + 1.6 * absf(sa)); Fx -= signf(vx) * dg      # loose ground piles up in front of the wheel
		apply_force(wf * Fx + ws * Fy, cpoint[i] + up * (spec.cg * (0.40 if arcade else 0.12)) - xf.origin)
	# --- electronic / arcade yaw control
	beta = atan2(vlat, maxf(sp, 0.5)) if sp > 3.0 else 0.0
	if grounded >= 3 and wreck_t <= 0.0:
		air_landing()
		if arcade: _arcade_yaw(dt, st, hand, brk, thr, up, right, fwd, lv, av, sp, vlat)
		elif esc_on and sp > 8.0:
			var yt := speed / wheel_base * tan(steer); yt = clampf(yt, -mu_lim() / sp, mu_lim() / sp); var yr := av.dot(up); esc_active = absf(yt - yr) > 0.18
			apply_torque(up * (yt - yr) * inertia.y * 2.2)
	else:
		drift = false
		if grounded == 0 and arcade and air_t < 0.3 and lv.y > 6.8 and wreck_t <= 0.0: linear_velocity.y = move_toward(lv.y, 6.8, dt * 60.0)   # keep jumps long but believable
		if arcade and grounded > 0 and wreck_t <= 0.0: var tilt := up.cross(Vector3.UP); apply_torque((tilt * 7.0 - fwd * av.dot(fwd)) * inertia.y * 6.0)   # half a car on a ramp must not roll it over
		air_t += dt
		if wreck_t <= 0.0 and grounded == 0: _air(dt, st, up, fwd, lv, av)
	_nitro(dt, fwd, sp, ctl); _scrape(dt); _pull(dt)
	var flip := up.y < 0.55 or wreck_t > 0.0
	if flip != _flip and ghost_t <= 0.0: _flip = flip; collision_mask = (SOLID | 1) if flip else SOLID
	# keep the cars from tumbling forever
	if arcade and wreck_t <= 0.0 and up.y < 0.5: apply_torque(up.cross(Vector3.UP) * inertia.z * 9.0 - av * inertia.z * 1.5)

## winch: a steel cable to a tree, a rock or a ground anchor pulls the car out
func winch_to(p: Vector3) -> void: winch = p; winch_l = global_position.distance_to(p); winch_f = 0.0
func winch_off() -> void: winch = Vector3.INF; winch_f = 0.0
func winch_eye() -> Vector3: return global_transform * Vector3(0, 0.55, -float(vis.meta.size[1]) * 0.5 + 0.05)
func _pull(dt: float) -> void:
	if winch == Vector3.INF: return
	var e := winch_eye(); var d := winch - e; var l := d.length()
	if l < 2.6 or l > 60.0 or wreck_t > 0.0: winch_off(); mode_changed.emit("winch_off", true); return
	winch_l = maxf(winch_l - dt * 1.7, 2.0); var st := l - winch_l; if st <= 0.0: winch_f = move_toward(winch_f, 0.0, dt * 40000.0); winch_l = minf(winch_l, l); return
	winch_l = maxf(winch_l, l - 1.1); var u := d / l; winch_f = clampf(st * 42000.0 - linear_velocity.dot(u) * 5200.0, 0.0, mass * 17.0); apply_force(u * winch_f, e - global_position)
## metal along metal: where the body rubs against a wall or another car, and how fast
var scr_v := 0.0; var scr_p := Vector3.ZERO; var scr_d := Vector3.ZERO; var scr_n := Vector3.UP
func _scrape(dt: float) -> void:
	scr_v = maxf(scr_v - dt * 90.0, 0.0)
	if get_contact_count() == 0: return
	var st := PhysicsServer3D.body_get_direct_state(get_rid())
	if st == null: return
	for i in st.get_contact_count():
		var n := st.get_contact_local_normal(i); var p := st.get_contact_collider_position(i); var r := linear_velocity + angular_velocity.cross(p - to_global(center_of_mass)) - st.get_contact_collider_velocity_at_position(i); var t := r - n * r.dot(n); var l := t.length()
		if l > scr_v and l > 2.0: scr_v = l; scr_p = p; scr_d = t / l; scr_n = n
		if wreck_t > 0.0: continue
		var o := st.get_contact_collider_object(i) as RigidBody3D
		if o and o.collision_layer & 12:   # bumper to bumper: cars shove each other aside, they do not climb on top of each other
			var rn := _road(); _lid(rn, 0.8); var av := angular_velocity; var yaw := av.dot(Vector3.UP); angular_velocity = Vector3.UP * yaw + (av - Vector3.UP * yaw) * exp(-dt * 14.0)
			if n.y > 0.35:
				var side := global_position - o.global_position; side.y = 0.0; var od := o.global_basis.x if absf(side.dot(o.global_basis.x)) * 2.0 > absf(side.dot(o.global_basis.z)) else o.global_basis.z; od.y = 0.0; od = od.normalized() * (1.0 if side.dot(od) >= 0.0 else -1.0)
				linear_velocity += od * dt * 22.0; _lid(rn, 0.2)
## the lie of the road under the wheels, and a lid on the speed away from it: measured against the road, because on a climb every car moves upwards
var _rn := Vector3.UP
func _road() -> Vector3:
	var s := Vector3.ZERO
	for k in 4:
		if contact[k]: s += cnormal[k]
	if s.length_squared() > 0.5: _rn = s.normalized()
	return _rn
func _lid(n: Vector3, m: float) -> void:
	var u := linear_velocity.dot(n)
	if u > m: linear_velocity -= n * (u - m)
func mu_lim() -> float: return 9.81 * spec.mu * grip_mul
var land_t := 0.0; var _wet := 0.0; var _dh := 1.0; var _flip := false; var _since := 0.0; var _hold := 0.0; var _lim := 0.0; var _hp := Vector3.ZERO; var _hn := Vector3.ZERO; var _hs := 0.0
static var roofed := Callable()
func _covered(p: Vector3) -> bool: return roofed.is_valid() and roofed.call(p)
func set_wet(v: float) -> void: _wet = v
## what every tyre can hold right now
func _grip() -> void:
	var s := 0.0; var n := 0; aqua = 0.0; var v := absf(speed)
	for i in 4:
		if not contact[i]: grip[i] = 1.0; continue
		grip[i] = Tyre.mu(surface[i], _wet, wat[i], v, soft) * (1.0 if surface[i] == "road" or surface[i] == "walk" or surface[i] == "rock" else 1.0 + float(spec.get("at", 0.0)));
		if surface[i] != "road" and surface[i] != "walk" and grip[i] > 0.8: grip[i] = 0.8 + 0.13 * (1.0 - exp(-(grip[i] - 0.8) / 0.13))      # block treads help, but loose ground never holds like asphalt
		if wat[i] > 0.08: grip[i] *= 1.0 - float(spec.get("slick", 0.0)) * minf(wat[i] / 0.4, 1.0)      # slicks have no grooves to move the water
		var loose: bool = surface[i] != "road" and surface[i] != "walk" and surface[i] != "rock"
		if psi > 0: grip[i] = minf(grip[i] * float(PSI[psi][1 if loose else 0]), 1.0 if not loose else 0.99)
		if dmg_t[i] > 0.5: grip[i] *= 0.52
		elif dmg_s[i] > 0.1: grip[i] *= 1.0 - 0.14 * float(dmg_s[i])
		s += grip[i]; n += 1; aqua = maxf(aqua, 1.0 - Tyre.aqua(wat[i], v))
	grip_avg = lerpf(grip_avg, s / n if n > 0 else 1.0, 0.25)

func _auto_shift(tr: float, thr: float) -> void:
	var dt := get_physics_process_delta_time(); _since += dt; _hold = 1.4 if in_brake > 0.35 else maxf(_hold - dt, 0.0)      # keep the gear for the way out of the corner
	if rev or shift_t > 0.0 or grounded < 2 or _since < 0.35: return
	var g: Array = spec.gears; var red: float = spec.red
	var upr := red * (0.955 if _hold > 0.0 or (md.has("hold") and throttle > 0.25) else (lerpf(0.50, 0.74, throttle) if md.has("early") else lerpf(0.62, 0.955, throttle))); var ds := red * lerpf(0.26, 0.56, throttle)
	var lim := red * lerpf(0.62, 0.80, throttle)
	if tr > upr and gear < g.size() and slip_long[2] < 2.5 and absf(speed / _r[2] * ratio()) * 9.549 > upr * 0.62: _shift(gear + 1)      # not on wheels that only spin
	elif gear > 1 and tr < ds and tr * g[gear - 2] / g[gear - 1] < lim:
		var n := gear - 1
		while throttle > 0.7 and n > 1 and tr * g[n - 2] / g[gear - 1] < lim * 0.9: n -= 1      # kick-down: straight into the right gear
		_shift(n)
	elif gear > 1 and in_brake > 0.35 and speed > 5.0:      # braking: down through the box, each gear with a blip, ready for the way out
		if tr * g[gear - 2] / g[gear - 1] < red * 0.80: _shift(gear - 1)
func shift(d: int) -> void:
	if shift_t > 0.0: return
	if d > 0:
		if rev: rev = false; gear = 1; shifted.emit(true); return
		if gear < spec.gears.size(): _shift(gear + 1)
	elif gear > 1: _shift(gear - 1)
	elif speed < 2.0: rev = true; shifted.emit(false)
func _shift(n: int) -> void:
	var u := n > gear; shift_up = u; gear = n; _since = 0.0; shift_t = spec.shift * float(md.get("shift", 1.0)); shifted.emit(u)

func _arcade_yaw(dt: float, st: float, hand: bool, brk: float, thr: float, up: Vector3, right: Vector3, fwd: Vector3, lv: Vector3, av: Vector3, sp: float, vlat: float) -> void:
	var yr := av.dot(up); var b := beta      # b > 0 : nose points left of the velocity
	if not drift:
		if sp > 13.0 and (hand or (brk > 0.4 and thr < 0.2 and not ai)) and absf(st) > 0.25: drift = true; drift_dir = -signf(st); drift_t = 0.0; _dh = 1.0
		elif md.has("slide") and sp > 9.0 and thr > 0.85 and absf(st) > 0.75 and nitro_on == 0 and grip_avg < (1.2 if md.has("cut") else 0.9): drift = true; drift_dir = -signf(st); drift_t = 0.0; _dh = 1.0      # on the throttle, without the handbrake
		elif sp > 16.0 and absf(b) > 0.30 and not ai: drift = true; drift_dir = signf(b); drift_t = 0.0; _dh = 1.0
	if drift:
		drift_t += dt
		var into := -st * drift_dir       # +1 steering into the drift, -1 counter steering
		var hold := 1.0 if absf(st) > 0.18 or hand else 0.0; _dh = move_toward(_dh, hold, dt * (6.0 if hold > 0.5 else 2.4))
		var bt := drift_dir * clampf(deg_to_rad(25.0 + 17.0 * into + (6.0 if hand else 0.0)), 0.0, deg_to_rad(48.0)) * smoothstep(0.0, 0.35, drift_t + 0.1) * _dh
		var turn := drift_dir * clampf(0.60 + 0.52 * into, 0.0, 1.12) * maxf(_dh, 0.25) * minf(17.5 * spec.mu * grip_mul * grip_avg * lerpf(0.80, 1.0, soft), sp * 1.5)     # path acceleration
		var wv := turn / maxf(sp, 6.0); var yt := wv + (bt - b) * 4.2
		apply_torque(up * (yt - yr) * inertia.y * 10.0)
		var vd := lv - up * lv.dot(up); var vl := vd.length()
		if vl > 2.0: apply_central_force(up.cross(vd / vl) * turn * mass * 0.80); apply_central_force(vd / vl * mass * (thr * 4.4 - 1.0 - brk * 3.5))
		var gain := absf(b) * 0.20 * dt * float(spec.get("nitro", 1.0))
		if nitro_on == 0: nitro = minf(nitro + gain, 1.0)
		if sp < 9.0 or (drift_t > 0.35 and absf(b) < 0.12 and (into < 0.15 or _dh < 0.5)) or (nitro_on > 0 and drift_t > 0.3 and into < 0.3): drift = false
	else:
		var ymax: float = float(md.get("yaw", 1.0)) * lerpf(13.0, 17.0, soft) * spec.mu * grip_mul * grip_avg / maxf(sp, 5.0); var yt := clampf(speed / wheel_base * tan(steer), -ymax, ymax)
		apply_torque(up * (yt - yr) * inertia.y * lerpf(3.4, 7.0, soft) * lerpf(0.55, 1.0, grip_avg) * float(md.get("yaw", 1.0)))
		if sp > 5.0: apply_central_force(-right * vlat * mass * lerpf(0.9, 3.2, soft) * grip_avg * grip_avg)

func air_landing() -> void:
	if air_t > 0.25:
		var s := 0.0
		for i in 4: s = maxf(s, load_n[i] / _fs[0 if i < 2 else 1])
		landed.emit(s, air_t)
	air_t = 0.0; spin_t = 0.0

func _air(dt: float, st: float, up: Vector3, fwd: Vector3, lv: Vector3, av: Vector3) -> void:
	var I := inertia.y
	if not arcade:
		apply_torque(-av * I * 0.4); return
	if in_hand and spin_t <= 0.0 and air_t < 0.35 and lv.length() > 15.0: spin_t = 0.95; _spin_dir = -signf(st) if absf(st) > 0.1 else 1.0
	var want := Vector3.ZERO; var flat := lv; flat.y *= 0.45
	if flat.length() > 4.0 and spin_t <= 0.0: want += fwd.cross(flat.normalized()) * 3.0
	want += up.cross(Vector3.UP) * 4.0
	var t := (want - av) * 5.0
	if spin_t > 0.0:
		spin_t -= dt; t = (up.cross(Vector3.UP) * 5.0 - (av - up * av.dot(up))) * 5.0 + up * (_spin_dir * TAU / 0.92 - av.dot(up)) * 14.0; nitro = minf(nitro + 0.20 * dt, 1.0)
	apply_torque(t * I)

## Nitro levels: 1 normal, 2 perfect (second press in the sweet spot), 3 overdrive (full bar, double press)
func _nitro(dt: float, fwd: Vector3, sp: float, ctl: bool) -> void:
	var p := in_nitro and ctl; var edge := p and not nitro_prev; nitro_prev = p; nitro_cool = maxf(nitro_cool - dt, 0.0)
	if edge and nitro > 0.08:
		if nitro_on == 0: nitro_on = 1; nitro_t = 0.0; nitro_level.emit(1); drift = false
		elif nitro_on == 1:
			if nitro_t < 0.45 and nitro > 0.93: nitro_on = 3; nitro_level.emit(3)
			elif nitro_t > 0.55 and nitro_t < 1.15: nitro_on = 2; nitro_level.emit(2)
			else: nitro_on = 0; nitro_level.emit(0)
		elif nitro_on == 2: nitro_on = 0; nitro_level.emit(0)
	if nitro_on > 0 and in_brake > 0.5 and ctl and nitro_t > 0.1: nitro_on = 0; nitro_level.emit(0)
	if nitro_on > 0:
		nitro_t += dt; nitro -= dt * ([0.0, 0.17, 0.14, 0.30][nitro_on]) / float(spec.get("nitro", 1.0))
		if nitro <= 0.0 or not ctl: nitro = maxf(nitro, 0.0); nitro_on = 0; nitro_level.emit(0); return
		var vm: float = spec.vmax / 3.6 * ([1.0, 1.10, 1.17, 1.27][nitro_on]); var a: float = [0.0, 6.5, 9.0, 13.0][nitro_on]
		if grounded > 0: apply_central_force(fwd * mass * a * clampf((vm - sp) / 8.0, 0.0, 1.0))

func wreck(impulse := Vector3.ZERO) -> void:
	if wreck_t > 0.0 or ghost_t > 0.0: return
	wreck_t = 2.4; nitro_on = 0; drift = false; nitro_level.emit(0)
	# the blow turns the car about the point that was hit: it spins, the crumpling nose lifts the tail a little; only the really hard hits by another car roll it over
	var rel := clampf(_hs, 9.0, 34.0); var arm := (_hp - to_global(center_of_mass)) if _hp != Vector3.ZERO and _hp.distance_to(global_position) < 5.0 else -global_transform.basis.z * 1.8 + global_transform.basis.x * randf_range(-0.8, 0.8); var n := _hn if _hn != Vector3.ZERO else -linear_velocity.normalized(); n.y = maxf(n.y, 0.0)
	var sev := smoothstep(13.0, 31.0, rel) * (1.0 if impulse != Vector3.ZERO else 0.30); var w := (arm + Vector3.DOWN * 0.35).cross(n * rel) * mass * 0.30 / inertia.y; var yaw := clampf(w.y, -3.4, 3.4); var tilt := Vector3(w.x, 0.0, w.z).limit_length(0.4 + 2.2 * sev) * (0.30 + 0.60 * sev)
	apply_central_impulse(impulse + (Vector3.UP * (0.15 + 1.35 * sev) + n * rel * 0.05) * mass); apply_torque_impulse((tilt + Vector3.UP * yaw + Vector3(randf_range(-1, 1), 0.0, randf_range(-1, 1)) * 0.25 * sev) * inertia.y); wrecked.emit()

func _on_body(o: Node) -> void:
	var st := PhysicsServer3D.body_get_direct_state(get_rid())
	if st == null: return
	for i in st.get_contact_count():
		if st.get_contact_collider_object(i) == o:
			var imp := st.get_contact_impulse(i).length() / mass; var rel := (linear_velocity - st.get_contact_collider_velocity_at_position(i)).dot(st.get_contact_local_normal(i))
			_hp = st.get_contact_collider_position(i); _hn = st.get_contact_local_normal(i); _hs = maxf(imp, absf(rel)); _damage(_hs, _hp); hit.emit(_hs, _hp, o); return

func _process(dt_: float) -> void: var t0_ := Time.get_ticks_usec(); _frame(dt_); Prof.add("vehicle.f", t0_)
func _frame(dt: float) -> void:
	if vis == null: return
	vis.air = -1.0
	if grounded == 0 and global_basis.y.y > 0.3:   # in a jump the shadow stays down on the road and grows faint
		var o := global_position; var q := PhysicsRayQueryParameters3D.create(o + Vector3.UP * 0.6, o + Vector3.DOWN * 9.0, 1, [get_rid()]); var r := get_world_3d().direct_space_state.intersect_ray(q)
		vis.air = 20.0 if r.is_empty() else maxf(o.y - r.position.y, 0.0); vis.air_n = Vector3.UP if r.is_empty() else r.normal
	vis.animate(dt, steer, omega, [comp[0] - hgt, comp[1] - hgt, comp[2] - hgt, comp[3] - hgt]); vis.lean(dt, g_lat if grounded > 1 else 0.0, g_long if grounded > 1 else 0.0)
