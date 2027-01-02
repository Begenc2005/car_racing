class_name AIDriver
extends RefCounted
## Opponent brain: racing-line pursuit, corner speed planning, overtaking, nitro and rubber banding.
var v: Vehicle; var t: Track; var f := 0.0; var prof: PackedFloat32Array; var skill := 0.8
var off := 0.0; var off_t := 0.0; var stuck := 0.0; var rnd := RandomNumberGenerator.new(); var bias := 0.0; var mistake := 0.0; var nt := 0.0; var ramps: Array = []
var style := 0.0; var dr_t := 0.0; var back := 0.0; var back_s := 1.0; var tries := 0; var dr_cool := 0.0
func _init(car: Vehicle, track: Track, sk: float, sd: int) -> void:
	v = car; t = track; skill = sk; rnd.seed = sd; bias = rnd.randf_range(-0.9, 0.9)
	nt = rnd.randf_range(2.0, 6.0); style = clampf(rnd.randf_range(-0.25, 0.75) + sk * 0.5, 0.0, 1.0)
## the fastest speed that still leaves room behind a car in front: gap, its speed, how fast we close in, how far we have to move over
func _room(gap: float, vo: float, closing: float, over: float) -> float:
	if over / 4.6 < maxf(gap, 0.0) / closing * 0.92: return 1e9
	return vo + sqrt(2.0 * 8.5 * maxf(gap - 0.3, 0.0))
## corner speeds and braking points from what this car can really do on this surface
func plan() -> void:
	var wet: float = v._wet; var ab: float = v.spec.brake * 9.81 * 0.78 * lerpf(0.60, 0.86, skill) * (1.0 - 0.12 * wet) * (1.0 - 0.42 * Tyre.cold)
	prof = t.speed_profile(lerpf(8.6, 12.8, skill) * v.spec.mu * (1.0 - 0.20 * wet) * (1.0 - 0.46 * Tyre.cold), ab, v.spec.vmax / 3.6 * lerpf(0.86, 1.0, skill))
	for r in ramps:   # no brakes in the air: arrive at the ramp slow enough for the landing
		var a := int(r[0]) - 4; var lo := 1e9
		for q in range(44, -1, -1): var j := posmod(a + q, t.n); lo = minf(lo, prof[j]); prof[j] = lo
	if ramps.size():
		for q in 2:
			for i in range(t.n - 1, -1, -1): prof[i] = minf(prof[i], sqrt(prof[(i + 1) % t.n] * prof[(i + 1) % t.n] + 2.0 * ab * t.step))
func tick(dt: float, others: Array, gap: float, obstacles: Array) -> void:
	if prof.is_empty(): plan()
	var p := v.global_position; f = t.locate(p, f); var sp := maxf(v.speed, 0.0)
	var la := (6.5 + sp * 0.42) / t.step; var i := int(f)
	# --- avoidance
	var lat := t.lateral(p, f); var want := bias; var crowd := false; var safe := 1e9; var sideL := false; var sideR := false; var fwd := -v.global_transform.basis.z
	for e in others:
		if e == v: continue
		var q: Vector3 = e.global_position - p; var ah := q.dot(fwd); crowd = crowd or (ah > -5.5 and ah < 11.0 and q.length() < 11.0)
		if ah > 0.0 and ah < 9.0 + sp * 0.55:
			var ol := t.lateral(e.global_position, f + ah / t.step); var closing: float = sp - e.speed
			if absf(ol - lat) < 1.95 and closing > 1.2: safe = minf(safe, _room(ah - 5.2, e.speed, closing, 2.3 - absf(ol - lat)))      # no room to get round in time: brake and wait for it
			if absf(ol - lat) < 2.5 and closing > -2.0: want = ol + (2.9 if (lat > ol if absf(lat - ol) > 0.3 else ol < 0.0) else -2.9) - t.o[(i + int(ah / t.step)) % t.n]
		if ah > -5.2 and ah < 5.2 and q.length() < 6.5:
			var dl := t.lateral(e.global_position, f + ah / t.step) - lat
			if absf(dl) < 3.3: sideL = sideL or dl > 0.0; sideR = sideR or dl < 0.0
	for e in obstacles:
		var q: Vector3 = e.global_position - p; var ah := q.dot(fwd)
		if ah > -3.0 and ah < 14.0 + maxf(sp - (e.vel as Vector3).dot(fwd), 4.0) * 1.9:
			var ol := t.lateral(e.global_position, f + ah / t.step)
			var ve := (e.vel as Vector3).dot(fwd)
			if absf(ol - lat) < 2.2 and sp - ve > 0.5: safe = minf(safe, _room(ah - 5.4, maxf(ve, 0.0), sp - ve, 2.5 - absf(ol - lat)))
			if absf(ol - lat) < 3.3:
				var W2 := t.w[(i + int(ah / t.step)) % t.n] - 1.2; var sd := 1.0 if lat > ol else -1.0
				if ol + sd * 3.5 > W2 or ol + sd * 3.5 < -W2: sd = -sd
				want = ol + sd * 3.6 - t.o[(i + int(ah / t.step)) % t.n]
	var wl := want + t.o[i]      # somebody is alongside: stay in the own lane, do not lean on him
	if sideL and wl > lat - 0.2: want = lat - 0.35 - t.o[i]
	if sideR and wl < lat + 0.2: want = lat + 0.35 - t.o[i]
	if sideL and sideR: want = lat - t.o[i]
	var hold := false
	for r in ramps:   # take a ramp square on or leave it alone, never clip its edge
		var ah := fposmod(float(r[0]) - f, float(t.n)) * t.step
		if ah < 200.0 or ah > t.length - 8.0:
			var rl: float = float(r[1]); var ro := t.o[(i + int(ah / t.step)) % t.n]; var s2 := -1.0 if rl > 0.0 else 1.0; var d := (lat - rl) * s2      # s2: side with room to pass, d: how far over there
			var take := (skill + bias * 0.2 > 0.35 and sp > 14.0 and ah > 60.0) or (ah <= 60.0 and d < 3.0)
			if take and ah < 30.0: hold = true
			want = (rl if take else rl + s2 * 5.2) - ro
	off = lerpf(off, want, 1.0 - exp(-dt * 3.4))
	var j := posmod(int(f + la), t.n); var W := t.w[j] - 1.45; var tl := clampf(t.o[j] + off, -W, W)
	if hold: tl = lat
	if v.grounded == 0 and v.wreck_t <= 0.0:   # hold the road's line through a jump
		var lf := t.left(i); var tw := clampf(t.o[i] + off, 1.4 - t.w[i], t.w[i] - 1.4); v.apply_central_force(lf * clampf(((tw - lat) * 1.6 - v.linear_velocity.dot(lf)) * 3.0, -7.0, 7.0) * v.mass)
	var tgt := t.at(f + la, tl)
	var loc := v.global_transform.affine_inverse() * tgt; var dist := maxf(Vector2(loc.x, loc.z).length(), 1.0); var curv := 2.0 * loc.x / (dist * dist)
	var ang := atan(v.wheel_base * curv * 1.15); var lim := minf(deg_to_rad(v.spec.lock), atan(v.wheel_base * 17.0 * v.spec.mu * lerpf(1.0, v.grip_avg, 0.7) / maxf(sp * sp, 1.0)) + deg_to_rad(5.0)); v.in_steer = clampf(ang / lim, -1.0, 1.0)
	# --- drifting: the show-offs throw the car into the tight corners and hold it there on the throttle
	v.in_hand = false; dr_cool = maxf(dr_cool - dt, 0.0); dr_t = maxf(dr_t - dt, 0.0); var side := 1.0 if curv > 0.0 else -1.0
	if v.drift:
		var g := v.linear_velocity; g.y = 0.0; var to := tgt - p; to.y = 0.0; var A: float = 17.5 * v.spec.mu * v.grip_mul * v.grip_avg
		var need := -2.0 * g.cross(to).y / maxf(g.length() * to.length_squared(), 1.0) * sp * sp * 1.10      # sideways pull the line asks for, + to the right
		var into := (-need * v.drift_dir / A - 0.60) / 0.52; v.in_steer = clampf(-into * v.drift_dir, -1.0, 1.0) if into > -0.85 and v.drift_t < 2.8 else 0.0; dr_cool = 2.2
		if dr_t > 0.0 and v.grounded > 2: v.in_hand = true; v.in_steer = -v.drift_dir
	elif style > 0.45 and not crowd and dr_cool <= 0.0 and v.grounded == 4 and v.wreck_t <= 0.0 and sp > 16.0 and sp < 60.0 and absf(curv) > 1.0 / 75.0 and absf(curv) * sp * sp > 6.8 * v.spec.mu and absf(lat) < t.w[i] - 1.6:
		dr_t = 0.16; dr_cool = rnd.randf_range(2.0, 5.0); v.in_hand = true; v.in_steer = side
	# --- speed
	var band := clampf(gap / (160.0 if gap > 0.0 else lerpf(90.0, 190.0, skill)), -1.0, 1.0)            # + : AI is behind the player
	var ps := prof[(i + int(sp * 0.12 / t.step) + 1) % t.n] * (1.0 + (0.045 * band if band > 0.0 else lerpf(0.24, 0.07, skill) * band)) * (0.86 if absf(lat) > t.w[i] else 1.0)
	v.power_mul = 1.0 + 0.20 * maxf(band, 0.0) - lerpf(0.42, 0.14, skill) * maxf(-band, 0.0) - 0.10 * (1.0 - skill); v.grip_mul = 1.08 + 0.09 * maxf(band, 0.0)
	var e := minf(ps, safe) - sp
	if e > 0.5: v.in_throttle = 1.0; v.in_brake = 0.0
	elif e > -1.0: v.in_throttle = 0.35; v.in_brake = 0.0
	else: v.in_throttle = 0.0; v.in_brake = clampf(-e * 0.16, 0.1, 1.0)
	# --- nitro
	nt -= dt; v.nitro = minf(v.nitro + dt * 0.022 * (1.0 + skill), 1.0); var straight := true
	for q in [0.8, 1.6, 2.4]: straight = straight and prof[(i + int(sp * q / t.step)) % t.n] > sp + 5.0
	v.in_nitro = false
	if nt <= 0.0 and straight and v.nitro > 0.45 and sp > 25.0 and band > -0.75 and v.nitro_on == 0: v.in_nitro = true; nt = rnd.randf_range(4.0, 11.0)
	# --- stuck
	if absf(v.speed) < 2.0 and v.enabled and v.wreck_t <= 0.0: stuck += dt
	else: stuck = maxf(stuck - dt * (2.0 if back <= 0.0 else 0.5), 0.0)
	back = maxf(back - dt, 0.0)
	if stuck > 0.8 and back <= 0.0 and tries < 2: back = 1.5; tries += 1; back_s = -1.0 if loc.x > 0.0 else 1.0      # nose against something: back out and steer round it, as anyone would
	if back > 0.0: v.in_throttle = 0.0; v.in_brake = 0.9; v.in_steer = back_s; v.in_hand = false; v.in_nitro = false
	if sp > 9.0: tries = 0
