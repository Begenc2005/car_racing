class_name CarAudio
extends Node3D
## Everything a car can be heard doing. The player's engine runs through the phase-locked mixer (engine_mix.gd), rivals
## use the same recordings on positional players; tyres, wind, turbo, body and road have layers of their own.
const MIX := preload("res://scripts/car/engine_mix.gd")
const OVR := {"i4t": [0.36, 4235], "v8m": [0.7, 3713], "v12n": [0.55, 4455], "v8f": [0.4, 4895], "v8tt": [0.3, 4345], "i6t": [0.4, 4125]}      # share and rpm of the uneven part of the overrun
## per engine: loudness dB, rpm scale of the recording, loudness off the throttle, how much it crackles on the overrun, turbo whistle, blow-off
const E := {"i4t": [0.0, 1.0, 0.9, 0.9, 0.055, 0.55], "i6t": [0.0, 1.0, 1.0, 0.9, 0.050, 0.60], "v8m": [-1.0, 0.96, 1.0, 0.55, 0.0, 0.0], "v12l": [0.0, 0.95, 1.0, 0.35, 0.0, 0.0], "v10n": [0.5, 1.05, 1.0, 0.8, 0.0, 0.0], "v10c": [0.5, 1.09, 1.0, 0.75, 0.02, 0.25], "v8tt": [0.0, 1.0, 1.0, 1.0, 0.035, 0.40], "v12n": [0.0, 1.05, 1.0, 1.0, 0.0, 0.0], "v8f": [0.0, 1.02, 1.0, 0.9, 0.02, 0.25], "evm": [-3.0, 1.0, 1.0, 0.0, 0.0, 0.0]}
var spl_t := 0.0; var pud0 := 0.0; var pm0 := 0.0; var v: Vehicle; var pl := true; var id := ""; var pr: Array; var ev := false; var wet := 0.0; var tun := 0.0; var scr := 0.0; var view := 0      # view: 0 chase, 1 bonnet / bumper, 2 cockpit
var mix; var out: AudioStreamPlayer; var P := {}; var boost_pk := 0.0; var bov_t := 0.0; var pop_t := 0.0; var over := 0.0; var ld := 0.0; var bump_t := 0.0; var sq := [0.0, 0.0, 0.0]; var rays := 0; var wl := 40.0; var wr := 40.0; var wt := 40.0; var wlp := 40.0; var wrp := 40.0; var pillar := 0.0; var was_air := 0.0; var lim_t := 0.0; var kerb := ""
# rivals
var rl: Array = []; var ph := 0.0; var rp := 1000.0; var tb: Dictionary; var near := true
func _mk(s: AudioStream, b := "SFX") -> AudioStreamPlayer: var p := AudioStreamPlayer.new(); p.stream = s; p.bus = b; p.volume_db = -80.0; add_child(p); p.play(randf() * 0.8); return p
func setup(car: Vehicle, player: bool) -> CarAudio:
	v = car; pl = player; car.add_child(self); id = v.spec.snd; pr = E[id]; ev = v.spec.idle <= 0.0
	if pl: _setup_player()
	else: _setup_rival()
	return self
func _setup_player() -> void:
	mix = MIX.new(); out = AudioStreamPlayer.new(); out.bus = "Engine"; out.volume_db = pr[0]; out.stream = mix.setup(id, pr[1], pr[2]); add_child(out)
	if pr[4] > 0.0: mix.aux("turbo", Snd.st("engine/turbo.wav").duplicate())
	if not ev and Snd.has("pro/eng/evm_on_8.wav"): mix.aux("gear", Snd.st("pro/eng/evm_on_8.wav").duplicate())
	for n in ["sq_light", "sq_hard", "sq_drift", "gravel", "roll_fast", "roll_slow", "roll_rough", "roll_wet", "scrape_a", "scrape_b", "wind", "cabin", "jet"]: P[n] = _mk(Snd.fxloop(n))
	if OVR.has(MIX.pick(id)) and Snd.has("pro/eng/ovr_%s.wav" % id): mix.aux("ovr", Snd.st("pro/eng/ovr_%s.wav" % id).duplicate()); mix.ov = Vector2(OVR[id][0], OVR[id][1] * pr[1])
	mix.t_rpm = maxf(v.rpm, 600.0); out.play(); mix.start(out.get_stream_playback())
	v.shifted.connect(_shift); v.landed.connect(_land); v.nitro_level.connect(func(l): if l > 0: Snd.play("pro/fx/ignite.wav", -6.0 + l * 1.5, 1.05 - l * 0.08))
func _setup_rival() -> void:
	var k: String = MIX.pick(id); tb = MIX.table()[k]; var q: Dictionary = tb.on; var n: int = q.rpm.size(); var st := maxi(1, int(round(n / 7.0)))
	for i in range(1, n, st):
		var p := AudioStreamPlayer3D.new(); p.unit_size = 6.5; p.max_distance = 230.0; p.attenuation_filter_cutoff_hz = 5000.0; p.attenuation_filter_db = -18.0; p.bus = "Engine"; p.doppler_tracking = AudioStreamPlayer3D.DOPPLER_TRACKING_PHYSICS_STEP; p.stream = MIX.stream(tb, k, "on", i); p.volume_db = -80.0; add_child(p); rl.append([p, float(q.rpm[i]) * pr[1], float(q.cyc[i]), float(q.n[i]) / p.stream.mix_rate, db_to_linear(clampf(float(q.db[i]) * 0.35, -8.0, 2.0))])
	for n2 in ["sq_drift", "roll_fast", "roll_wet"]: var p := AudioStreamPlayer3D.new(); p.unit_size = 4.0; p.max_distance = 90.0; p.bus = "SFX"; p.stream = Snd.fxloop(n2); p.volume_db = -80.0; add_child(p); p.play(randf() * 3.0); P[n2] = p
func _exit_tree() -> void: if mix: mix.stop(); mix = null
func _sv(n: String, vol: float, pitch := 1.0) -> void:
	var p = P[n]; p.volume_db = linear_to_db(maxf(vol, 0.0001)); p.pitch_scale = clampf(pitch, 0.3, 2.6); var on := vol > 0.0008
	if p.stream_paused == on: p.stream_paused = not on
func _process(dt_: float) -> void: var t0_ := Time.get_ticks_usec(); _frame(dt_); Prof.add("car_audio.f", t0_)
func _frame(dt: float) -> void:
	if v == null or dt <= 0.0: return
	if pl: _player(dt)
	else: _rival(dt)
# ------------------------------------------------------------------ player
func _shift(up: bool) -> void:
	if ev: return
	Snd.any("shift", -15.0 if view < 2 else -9.0, randf_range(1.05, 1.25), "Engine")
	if up and v.throttle > 0.75 and pr[3] > 0.6 and randf() < pr[3]: Snd.any("bang", -9.0 + pr[3] * 2.0, randf_range(0.95, 1.15), "Engine")
	elif not up and v.rpm > v.spec.red * 0.45 and randf() < pr[3] * 0.8: Snd.any("burble", -12.0, randf_range(0.95, 1.15), "Engine")
	if up and pr[5] > 0.0 and boost_pk > 0.6 and bov_t <= 0.0: _bov(0.8)
func _bov(a: float) -> void: bov_t = 0.8; Snd.any("bov", linear_to_db(pr[5] * a) - 4.0, randf_range(0.96, 1.12), "Engine"); boost_pk = 0.0
func _land(s: float, air: float) -> void:
	var a := clampf(air * 0.7 + s * 0.12, 0.05, 1.2); Snd.play("pro/fx/slam.wav", linear_to_db(a) - 1.0, randf_range(0.9, 1.05)); Snd.any("bump", linear_to_db(a), 0.8)
	if air > 0.7: Snd.any("debris", -20.0, 1.2); sq[1] = 0.9
func _player(dt: float) -> void:
	var red: float = v.spec.red; var s := v.linear_velocity.length(); var rm := v.rpm; bov_t = maxf(bov_t - dt, 0.0); pop_t = maxf(pop_t - dt, 0.0); bump_t = maxf(bump_t - dt, 0.0)
	var slowm := Engine.time_scale < 0.7
	if ev: rm = maxf(rm, 300.0)
	# --- engine
	var load_t: float = v.eng_load * (0.86 if v.tcs_active else 1.0) + (0.12 if v.nitro_on > 0 else 0.0); ld = lerpf(ld, load_t, 1.0 - exp(-dt * 30.0))
	if v.limiter: load_t = 0.55
	mix.t_rpm = rm; mix.t_load = clampf(load_t, 0.0, 1.0); mix.t_cut = 1.0 if v.ign_cut else 0.0; mix.t_pitch = 0.62 if slowm else 1.0
	var vol := 0.62 + 0.38 * clampf(rm / red, 0.0, 1.0)
	if ev: vol = clampf(absf(v.speed) / 10.0, 0.0, 1.0) * (0.45 + 0.55 * v.throttle)
	if v.wreck_t > 0.0 and v.wreck_t < 1.9: vol *= 0.35
	mix.t_vol = vol
	if v.throttle > 0.6: boost_pk = lerpf(boost_pk, v.boost * clampf(rm / (red * 0.45), 0.0, 1.0), 1.0 - exp(-dt * 6.0))
	if mix.AX.has("turbo"): mix.AX.turbo.v = pr[4] * v.boost * clampf(rm / (red * 0.5), 0.0, 1.0) * (0.35 + 0.65 * v.throttle) * (1.6 if view == 2 else 1.0); mix.AX.turbo.f = 0.45 + 0.85 * v.boost * clampf(rm / red, 0.2, 1.0)
	if mix.AX.has("gear"): mix.AX.gear.v = 0.030 * clampf(s / 45.0, 0.0, 1.0) * (1.0 + float(view)) * (0.6 + 0.4 * v.throttle); mix.AX.gear.f = 0.25 + s * 0.0115 * (1.0 + 0.10 * (v.spec.gears.size() - v.gear))
	if pr[5] > 0.0 and v.throttle < 0.3 and boost_pk > 0.55 and bov_t <= 0.0 and v.shift_t <= 0.0: _bov(1.0)
	if v.throttle < 0.3: boost_pk = move_toward(boost_pk, 0.0, dt * 1.5)
	# overrun: unburnt fuel goes off in the hot pipes while the revs fall
	over = lerpf(over, 1.0 if v.throttle > 0.8 and rm > red * 0.6 else 0.0, dt * (1.6 if v.throttle > 0.8 else 0.55))
	if not ev and v.throttle < 0.2 and v.shift_t <= 0.0 and over > 0.25 and rm > red * 0.38 and pop_t <= 0.0:
		pop_t = randf_range(0.04, 0.30) / maxf(pr[3] + 0.2, 0.3)
		if randf() < pr[3]: pop.emit(over); Snd.any("pop", lerpf(-19.0, -8.0, over * randf()), randf_range(0.85, 1.25), "Engine")
	if v.limiter: lim_t -= dt; if lim_t <= 0.0: lim_t = randf_range(0.07, 0.16); if randf() < pr[3] * 0.6: pop.emit(0.6); Snd.any("pop", randf_range(-17.0, -11.0), randf_range(0.9, 1.3), "Engine")
	# --- tyres
	var g := float(v.grounded) / 4.0; var sl := 0.0; var lk := 0.0; var gr := 0.0; var rg := 0.0
	for i in 4:
		if not v.contact[i]: continue
		var x := clampf((v.slip[i] - 1.08) * 0.62, 0.0, 1.0); var sf: String = v.surface[i]
		if sf != "road" and sf != "walk": gr += [0.25, 0.32][int(sf in ["gravel", "scree"])] * (1.0 + 0.8 * x); continue
		if sf == "walk": rg += 0.25
		sl = maxf(sl, x); if v.slip_long[i] > 1.2: lk = maxf(lk, clampf((v.slip_long[i] - 1.1) * 0.9, 0.0, 1.0))
	var mv := clampf(s / 9.0, 0.0, 1.0); var dry := 1.0 - 0.72 * wet; var spin := clampf(maxf(absf(v.omega[2]), absf(v.omega[3])) * 0.34 / 14.0, 0.0, 1.0) * lk
	var tg := [sl * mv * 0.42 * dry * (1.0 - 0.7 * lk), maxf(lk * mv, spin) * 0.55 * dry, (0.62 if v.drift else 0.0) * mv * dry * clampf(absf(v.beta) * 2.2, 0.2, 1.0)]
	for i in 3: sq[i] = lerpf(sq[i], tg[i], 1.0 - exp(-dt * (16.0 if tg[i] > sq[i] else 7.0)))
	var ps := 0.86 + clampf(s / 95.0, 0.0, 0.34); _sv("sq_light", sq[0], ps * (1.04 + 0.10 * sl)); _sv("sq_hard", sq[1], 0.88 + 0.22 * lk + clampf(s / 200.0, 0.0, 0.16)); _sv("sq_drift", sq[2], ps * (0.94 + 0.16 * clampf(absf(v.beta), 0.0, 0.8)))
	_sv("gravel", gr * clampf(s / 16.0, 0.0, 1.0) * 0.55, 0.7 + s * 0.011)
	var vb := 0.9 if view < 2 else 0.75; _sv("roll_slow", g * smoothstep(1.5, 16.0, s) * (1.0 - 0.75 * smoothstep(20.0, 50.0, s)) * 0.30 * vb, 0.72 + s * 0.016); _sv("roll_fast", g * smoothstep(12.0, 62.0, s) * 0.42 * vb * (1.0 - 0.4 * wet), 0.72 + s * 0.0065)
	var vc := 0.0
	for i in 4: vc = maxf(vc, absf(v.vcomp[i]))
	_sv("roll_rough", (rg * 0.5 + clampf(vc - 0.12, 0.0, 0.5) * 0.35) * clampf(s / 18.0, 0.0, 1.0) * g, 0.75 + s * 0.008); _sv("roll_wet", wet * g * clampf(s / 34.0, 0.0, 1.0) * (0.44 + 0.34 * pm0), 0.78 + s * 0.006)
	var pm := maxf(v.pud[0], v.pud[1]); spl_t -= dt
	if pm > 0.45 and pud0 <= 0.45 and spl_t <= 0.0 and s > 7.0: spl_t = 0.28; Snd.any("splash", linear_to_db(clampf(s / 42.0, 0.12, 1.0) * pm) - 5.0, randf_range(0.88, 1.14))      # into a puddle
	pud0 = pm; pm0 = lerpf(pm0, pm, 1.0 - exp(-dt * 9.0))
	if bump_t <= 0.0 and s > 4.0 and vc > 0.55 and v.air_t <= 0.0: bump_t = 0.16; Snd.any("bump", linear_to_db(clampf((vc - 0.35) * 0.55, 0.05, 0.9)) - 3.0, randf_range(0.85, 1.15) * (1.0 + 0.1 * clampf(s / 60.0, 0.0, 1.0)))
	scr = move_toward(scr, clampf(v.scr_v / 14.0, 0.0, 1.0) if v.scr_v > 2.0 else 0.0, dt * (14.0 if v.scr_v > 2.0 else 6.0)); _sv("scrape_a", scr * clampf(s / 25.0, 0.0, 1.0) * 0.50, 0.85 + s * 0.005); _sv("scrape_b", scr * scr * clampf(s / 45.0, 0.0, 1.0) * 0.35, 0.9 + s * 0.003)
	# --- air, nitro
	var wd := pow(clampf(s / 88.0, 0.0, 1.15), 1.9); _sv("wind", wd * [0.62, 0.80, 0.28][view] * (1.0 - 0.45 * v.draft), 0.82 + s * 0.0042); _sv("cabin", (0.42 * clampf(s / 40.0, 0.15, 1.0) if view == 2 else 0.0), 0.9 + s * 0.002)
	var jt: float = [0.0, 0.40, 0.52, 0.72][v.nitro_on]; var jc := db_to_linear(P.jet.volume_db); _sv("jet", move_toward(jc, jt, dt * 3.6), [0.86, 0.92, 1.0, 1.12][v.nitro_on])
	_room(dt, s)
	var lp: AudioEffectLowPassFilter = AudioServer.get_bus_effect(Snd.bus("Engine"), 0); lp.cutoff_hz = lerpf(lp.cutoff_hz, 1900.0 if slowm else [18000.0, 15000.0, 4200.0][view], 1.0 - exp(-dt * 7.0)); var lq: AudioEffectLowPassFilter = AudioServer.get_bus_effect(Snd.bus("SFX"), 0); lq.cutoff_hz = lerpf(lq.cutoff_hz, 2600.0 if slowm else [20000.0, 20000.0, 6000.0][view], 1.0 - exp(-dt * 7.0))
	var eq: AudioEffectEQ6 = AudioServer.get_bus_effect(Snd.bus("Engine"), 1); eq.set_band_gain_db(1, [0.0, -1.0, 4.0][view]); eq.set_band_gain_db(3, [0.0, 2.0, -1.0][view]); eq.set_band_gain_db(4, [0.0, 2.5, -3.0][view]); out.volume_db = pr[0] + [-1.5, 0.5, -1.0][view]
signal pop(a: float)
## feel for the walls round the car: one ray a frame in turn
func _room(dt: float, s: float) -> void:
	rays = (rays + 1) % 6; var x := v.global_transform; var o := x.origin + Vector3.UP * 1.2; var d: Vector3 = [-x.basis.x, x.basis.x, Vector3.UP, -x.basis.x + Vector3.UP * 0.5, x.basis.x + Vector3.UP * 0.5, Vector3.UP + x.basis.z * 0.5][rays]; d = d.normalized()
	var q := PhysicsRayQueryParameters3D.create(o, o + d * 34.0, 2 | 16); q.hit_back_faces = true; var h := v.get_world_3d().direct_space_state.intersect_ray(q); var l: float = 60.0 if h.is_empty() else (h.position as Vector3).distance_to(o)
	match rays:
		0: wlp = wl; wl = l
		1: wrp = wr; wr = l
		2, 5: wt = lerpf(wt, l, 0.5)
		3: wl = minf(wl, l * 1.2)
		4: wr = minf(wr, l * 1.2)
	# a pillar, a sign or a wall that starts close by chops the air
	pillar = maxf(pillar - dt, 0.0)
	if s > 24.0 and pillar <= 0.0 and ((rays == 0 and wl < 4.6 and wlp > 9.0) or (rays == 1 and wr < 4.6 and wrp > 9.0)): pillar = 0.13; Snd.play("pro/fx/pass1.wav", linear_to_db(clampf(s / 90.0, 0.1, 0.8)) - 9.0, 1.9, "SFX", 1.28)
	var top := maxf(clampf(1.0 - (wt - 5.0) / 14.0, 0.0, 1.0), tun); Snd.room(exp(-maxf(wl - 2.0, 0.0) / 11.0), exp(-maxf(wr - 2.0, 0.0) / 11.0), top, dt)
# ------------------------------------------------------------------ rivals
func _rival(dt: float) -> void:
	var c := get_viewport().get_camera_3d(); var d := 999.0 if c == null else c.global_position.distance_to(v.global_position); var far := d > 190.0 or not v.visible
	if far:
		if near: near = false; for e in rl: e[0].stop(); for k in P: P[k].stream_paused = true
		return
	near = true; rp = lerpf(rp, maxf(v.rpm, 500.0), 1.0 - exp(-dt * 26.0)); ld = lerpf(ld, v.eng_load, 1.0 - exp(-dt * 14.0)); ph += rp / 120.0 * dt; var lr := log(rp); var n := rl.size(); var vol := (0.30 + 0.70 * ld) * (0.55 + 0.45 * clampf(rp / v.spec.red, 0.0, 1.0)) * (0.0 if v.wreck_t > 0.0 else 1.0)
	if ev: vol *= clampf(absf(v.speed) / 15.0, 0.0, 1.0) * 0.6
	for i in n:
		var e: Array = rl[i]; var a := log(e[1]); var w := 0.0
		if i == 0 and lr <= a or i == n - 1 and lr >= a: w = 1.0
		elif lr <= a and i > 0: var b := log(rl[i - 1][1]); w = clampf((lr - b) / (a - b), 0.0, 1.0)
		elif lr > a and i < n - 1: var b := log(rl[i + 1][1]); w = clampf((b - lr) / (b - a), 0.0, 1.0)
		var p: AudioStreamPlayer3D = e[0]; var g: float = pow(w, 0.7) * vol * e[4] * 1.15
		if g < 0.004:
			if p.playing: p.stop()
		else:
			if not p.playing: p.play(fposmod(ph, e[2]) / e[2] * e[3])
			p.volume_db = linear_to_db(g) + pr[0]; p.pitch_scale = clampf(rp / e[1], 0.3, 2.5)
	var s := v.linear_velocity.length(); var sl := 0.0
	for i in 4: if v.contact[i]: sl = maxf(sl, clampf((v.slip[i] - 1.1) * 0.6, 0.0, 1.0))
	sq[0] = lerpf(sq[0], sl * clampf(s / 10.0, 0.0, 1.0) * (1.0 - 0.7 * wet), 1.0 - exp(-dt * 9.0)); _sv("sq_drift", sq[0] * 0.8, 0.9 + s * 0.003); _sv("roll_fast", clampf(s / 60.0, 0.0, 1.0) * 0.5 * (1.0 if v.grounded > 0 else 0.0), 0.75 + s * 0.006); _sv("roll_wet", wet * clampf(s / 34.0, 0.0, 1.0) * (0.75 if v.grounded > 0 else 0.0), 0.80 + s * 0.006)
