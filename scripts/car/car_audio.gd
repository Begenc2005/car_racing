class_name CarAudio
extends Node3D
## Layered engine sound (on / off throttle loops cross-faded over rpm) plus tyres, wind, turbo, nitro, rain.
const RPMS := {"i4": [900, 2250, 3100, 4100, 5200, 6200, 7150], "v8": [800, 2000, 2850, 3650, 4300, 5200, 6230], "v10": [1000, 2750, 3700, 4800, 6000, 7200, 8500], "v12": [1000, 2300, 3300, 4500, 5850, 7000, 8550], "v6t": [1250, 3420, 4200, 5100, 6100, 7100, 8100], "v8t": [900, 2100, 3300, 4300, 5000, 6400, 8500], "ev": [1500, 4000, 7000, 10000, 13000, 15500]}
var v: Vehicle; var pl := true; var on: Array = []; var off: Array = []; var r: Array; var skid; var wind; var jet; var turbo; var road; var rain; var scrape; var load_s := 0.0; var last_boost := 0.0; var wet := 0.0; var tun := 0.0; var scr := 0.0; var rp := 1000.0
func _mk(s: AudioStream, bus: String) -> Node:
	var p
	if pl: p = AudioStreamPlayer.new()
	else: p = AudioStreamPlayer3D.new(); p.unit_size = 7.0; p.max_distance = 160.0; p.attenuation_filter_cutoff_hz = 7000.0; p.doppler_tracking = AudioStreamPlayer3D.DOPPLER_TRACKING_PHYSICS_STEP
	p.stream = s; p.bus = bus; p.volume_db = -80.0; add_child(p); return p
func setup(car: Vehicle, player: bool) -> CarAudio:
	v = car; pl = player; car.add_child(self); var k: String = v.spec.snd; r = RPMS[k]
	for i in r.size():
		if not pl and i not in [1, 3, 5]: on.append(null); off.append(null); continue
		on.append(_mk(Snd.loop("engine/%s_on_%d.wav" % [k, i]), "Engine")); off.append(_mk(Snd.loop("engine/%s_off_%d.wav" % [k, i]), "Engine") if pl else null)
	if pl:
		skid = _mk(Snd.loop("sfx/skid.wav"), "SFX"); wind = _mk(Snd.loop("sfx/wind.wav"), "SFX"); jet = _mk(Snd.loop("sfx/jet.wav"), "SFX"); road = _mk(Snd.loop("sfx/road.wav"), "SFX"); turbo = _mk(Snd.loop("engine/turbo.wav"), "Engine"); rain = _mk(Snd.loop("sfx/rain.wav"), "SFX"); scrape = _mk(Snd.loop("sfx/scrape.wav"), "SFX")
		for p in [skid, wind, jet, road, turbo, rain, scrape]: p.play()
		v.shifted.connect(func(u): Snd.play("sfx/gear.wav", -13.0, randf_range(1.2, 1.4)); if u and v.spec.turbo > 0.0 and last_boost > 0.5: Snd.play("engine/bov.wav", -9.0, randf_range(0.95, 1.1), "Engine"))
	for p in on: if p: p.play()
	for p in off: if p: p.play()
	return self
func _sv(p, vol: float, pitch: float) -> void:
	if p == null: return
	p.volume_db = linear_to_db(maxf(vol, 0.0001)); p.pitch_scale = clampf(pitch, 0.25, 3.0)
func _process(dt_: float) -> void: var t0_ := Time.get_ticks_usec(); _frame(dt_); Prof.add("car_audio.f", t0_)
func _frame(dt: float) -> void:
	if v == null: return
	var rm := maxf(v.rpm, r[0] * 0.8 if v.spec.snd != "ev" else 300.0); if v.shift_t > 0.0 and v.throttle > 0.5: rm *= 0.94
	rp = lerpf(rp, rm, 1.0 - exp(-dt * 24.0)); load_s = lerpf(load_s, v.throttle if v.shift_t <= 0.0 else 0.15, 1.0 - exp(-dt * 12.0)); var idx: Array = range(r.size()) if pl else [1, 3, 5]
	var vol := lerpf(0.42, 0.95, load_s) * lerpf(0.65, 1.0, clampf(rp / r[-1], 0.0, 1.0))
	if v.spec.snd == "ev": vol *= clampf(absf(v.speed) / 12.0, 0.0, 1.0) * 0.7
	for n in idx.size():
		var i: int = idx[n]; var a: float = r[i]; var lo: float = r[idx[n - 1]] if n > 0 else 0.0; var hi: float = r[idx[n + 1]] if n < idx.size() - 1 else 1e9; var w := 0.0
		if rp <= a: w = clampf((rp - lo) / (a - lo), 0.0, 1.0) if n > 0 else 1.0
		else: w = clampf((hi - rp) / (hi - a), 0.0, 1.0) if n < idx.size() - 1 else 1.0
		w = sqrt(w); _sv(on[i], w * vol * (sqrt(load_s) if pl else 0.8), rp / a); if pl: _sv(off[i], w * vol * sqrt(1.0 - load_s) * 1.15, rp / a)
	if not pl: return
	var s := v.linear_velocity.length(); var sl := 0.0
	for i in 4: if v.contact[i]: sl = maxf(sl, clampf((v.slip[i] - 1.25) * 0.6, 0.0, 1.0))
	if v.drift: sl = maxf(sl, 0.8)
	sl *= clampf(s / 7.0, 0.0, 1.0) * (0.35 if wet > 0.5 else 1.0); _sv(skid, move_toward(db_to_linear(skid.volume_db), sl * 0.55, dt * 3.5), 0.85 + clampf(s / 90.0, 0.0, 0.35)); _sv(wind, pow(clampf(s / 85.0, 0.0, 1.0), 1.7) * 0.55, 0.8 + s * 0.006); _sv(road, clampf(s / 45.0, 0.0, 1.0) * (0.22 if v.grounded > 0 else 0.0), 0.6 + s * 0.011)
	_sv(jet, move_toward(db_to_linear(jet.volume_db), [0.0, 0.42, 0.55, 0.75][v.nitro_on], dt * 4.0), [1.0, 1.0, 1.15, 1.3][v.nitro_on]); var tb: float = v.boost * clampf(rp / 5000.0, 0.0, 1.0) * (0.16 if v.spec.turbo > 0.0 else 0.0); _sv(turbo, tb, 0.6 + 0.6 * v.boost); last_boost = v.boost
	_sv(rain, wet * 0.5, 1.0); scr = move_toward(scr, 0.0, dt * 3.0); _sv(scrape, scr * 0.5, 1.0)
	var e := AudioServer.get_bus_index("Engine"); var rv: AudioEffectReverb = AudioServer.get_bus_effect(e, 1); rv.wet = lerpf(rv.wet, 0.34 * tun + 0.03, dt * 3.0); var lp: AudioEffectLowPassFilter = AudioServer.get_bus_effect(e, 0); lp.cutoff_hz = lerpf(lp.cutoff_hz, 2600.0 if Engine.time_scale < 0.7 else 20000.0, dt * 5.0)
