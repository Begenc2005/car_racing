class_name AIDriver
extends RefCounted
## Opponent brain: racing-line pursuit, corner speed planning, overtaking, nitro and rubber banding.
var v: Vehicle; var t: Track; var f := 0.0; var prof: PackedFloat32Array; var skill := 0.8
var off := 0.0; var off_t := 0.0; var stuck := 0.0; var rnd := RandomNumberGenerator.new(); var bias := 0.0; var mistake := 0.0; var nt := 0.0; var ramps: Array = []
func _init(car: Vehicle, track: Track, sk: float, sd: int) -> void:
	v = car; t = track; skill = sk; rnd.seed = sd; bias = rnd.randf_range(-0.9, 0.9)
	prof = t.speed_profile(lerpf(9.5, 14.5, sk) * v.spec.mu, lerpf(7.5, 12.0, sk), v.spec.vmax / 3.6 * lerpf(0.86, 1.0, sk)); nt = rnd.randf_range(2.0, 6.0)
func tick(dt: float, others: Array, gap: float, obstacles: Array) -> void:
	var p := v.global_position; f = t.locate(p, f); var sp := maxf(v.speed, 0.0)
	var la := (6.5 + sp * 0.42) / t.step; var i := int(f)
	# --- avoidance
	var lat := t.lateral(p, f); var want := bias; var fwd := -v.global_transform.basis.z
	for e in others:
		if e == v: continue
		var q: Vector3 = e.global_position - p; var ah := q.dot(fwd)
		if ah > 0.0 and ah < 9.0 + sp * 0.55:
			var ol := t.lateral(e.global_position, f + ah / t.step); var closing: float = sp - e.speed
			if absf(ol - lat) < 2.5 and closing > -2.0: want = ol + (2.9 if (lat > ol if absf(lat - ol) > 0.3 else ol < 0.0) else -2.9) - t.o[(i + int(ah / t.step)) % t.n]
	for e in obstacles:
		var q: Vector3 = e.global_position - p; var ah := q.dot(fwd)
		if ah > -3.0 and ah < 16.0 + sp * 1.7:
			var ol := t.lateral(e.global_position, f + ah / t.step)
			if absf(ol - lat) < 3.3:
				var W2 := t.w[(i + int(ah / t.step)) % t.n] - 1.2; var sd := 1.0 if lat > ol else -1.0
				if ol + sd * 3.5 > W2 or ol + sd * 3.5 < -W2: sd = -sd
				want = ol + sd * 3.6 - t.o[(i + int(ah / t.step)) % t.n]
	for r in ramps:
		var ah := fposmod(float(r[0]) - f, float(t.n)) * t.step
		if ah < 110.0 or ah > t.length - 8.0:
			var rl: float = float(r[1]); var side := absf(lat - rl); var ro := t.o[int(r[0]) % t.n]
			if side < 4.9 or ah > 45.0: want = (rl if skill + bias * 0.2 > 0.35 else rl + (5.0 if rl <= 0.0 else -5.0)) - t.o[(i + int(ah / t.step)) % t.n]
	off = lerpf(off, want, 1.0 - exp(-dt * 3.4))
	var j := posmod(int(f + la), t.n); var W := t.w[j] - 1.15; var tl := clampf(t.o[j] + off, -W, W); var tgt := t.at(f + la, tl)
	var loc := v.global_transform.affine_inverse() * tgt; var dist := maxf(Vector2(loc.x, loc.z).length(), 1.0); var curv := 2.0 * loc.x / (dist * dist)
	var ang := atan(v.wheel_base * curv * 1.15); var lim := minf(deg_to_rad(v.spec.lock), atan(v.wheel_base * 17.0 * v.spec.mu / maxf(sp * sp, 1.0)) + deg_to_rad(5.0)); v.in_steer = clampf(ang / lim, -1.0, 1.0)
	# --- speed
	var band := clampf(gap / (160.0 if gap > 0.0 else lerpf(90.0, 190.0, skill)), -1.0, 1.0)            # + : AI is behind the player
	var ps := prof[(i + int(sp * 0.12 / t.step) + 1) % t.n] * (1.0 + (0.10 * band if band > 0.0 else lerpf(0.24, 0.07, skill) * band)) * (0.86 if absf(lat) > t.w[i] else 1.0)
	v.power_mul = 1.0 + 0.20 * maxf(band, 0.0) - lerpf(0.42, 0.14, skill) * maxf(-band, 0.0) - 0.10 * (1.0 - skill); v.grip_mul = 1.06 + 0.06 * maxf(band, 0.0)
	var e := ps - sp
	if e > 0.5: v.in_throttle = 1.0; v.in_brake = 0.0
	elif e > -1.0: v.in_throttle = 0.35; v.in_brake = 0.0
	else: v.in_throttle = 0.0; v.in_brake = clampf(-e * 0.16, 0.1, 1.0)
	# --- nitro
	nt -= dt; v.nitro = minf(v.nitro + dt * 0.022 * (1.0 + skill), 1.0); var straight := absf(t.k[(i + 12) % t.n]) < 0.004 and absf(t.k[(i + 30) % t.n]) < 0.006
	v.in_nitro = false
	if nt <= 0.0 and straight and v.nitro > 0.45 and sp > 25.0 and band > -0.75 and v.nitro_on == 0: v.in_nitro = true; nt = rnd.randf_range(4.0, 11.0)
	# --- stuck
	if absf(v.speed) < 2.0 and v.enabled and v.wreck_t <= 0.0: stuck += dt
	else: stuck = maxf(stuck - dt * 2.0, 0.0)
