class_name Ambience
extends Node3D
## The sound of the place: city, park at night, surf, harbour, hills, tunnels, rain on the road or on the roof, thunder,
## and the air that other cars push past the player.
const PK := [1.72, 1.60, 1.37]; const PKW := [2.10, 3.94, 4.92]      # moment of the closest point inside the pass-by recordings
var B := {}; var world: World; var under := 0.0; var wet := false; var menu := true; var mute := false; var cockpit := false; var th := 12.0; var fl := []; var done := {}; signal flash(a: float)
func setup(w: World) -> void:
	world = w; process_mode = Node.PROCESS_MODE_ALWAYS
	for n in ["city", "far", "night", "sea", "harbour", "hill", "tunnel", "rain", "rain_in", "wind"]:
		var p := AudioStreamPlayer.new(); p.bus = "SFX"; p.volume_db = -80.0; var s: AudioStream
		if Snd.has("pro/amb/%s.ogg" % n): s = load("res://assets/audio/pro/amb/%s.ogg" % n); s.loop = true
		elif n in ["city", "rain"]: s = Snd.loop("sfx/%s.wav" % n)
		elif n == "wind": s = Snd.loop("desert/wind.wav")
		if s == null: continue
		p.stream = s; add_child(p); p.play(randf() * 20.0 if s is AudioStreamOggVorbis else 0.0); B[n] = p
	for i in 4: var q := AudioStreamPlayer3D.new(); q.unit_size = 11.0; q.max_distance = 120.0; q.bus = "SFX"; q.attenuation_filter_cutoff_hz = 20000.0; q.process_mode = Node.PROCESS_MODE_PAUSABLE; add_child(q); fl.append([q, null])
var _lt := 0.0; var _lw := 0.0
func _v(n: String, t: float, dt: float) -> void:
	if not B.has(n): return
	var p: AudioStreamPlayer = B[n]; var c := db_to_linear(p.volume_db); c = lerpf(c, 0.0 if mute else t, 1.0 - exp(-dt * 2.5)); p.volume_db = linear_to_db(maxf(c, 0.0001)); var on := c > 0.0012
	if p.stream_paused == on: p.stream_paused = not on
func _process(dt_: float) -> void: var t0_ := Time.get_ticks_usec(); _frame(dt_); Prof.add("ambience.f", t0_)
func _frame(dt: float) -> void:
	if world == null or not world.ready_ok: return
	var cam := get_viewport().get_camera_3d(); if cam == null: return
	var p := cam.global_position; var nt: float = SkyEnv.P[world.env.cur].night if world.env.cur != "" else 0.0; var open := 1.0 - under; var k := 1.0 if menu else 0.72
	var edge := smoothstep(470.0, 760.0, maxf(absf(p.x), -p.z)); var sea := smoothstep(215.0, 400.0, p.z); var city := (1.0 - edge) * (1.0 - 0.65 * sea); var rn := 0.55 if wet else 1.0; var wind := 0.0
	if world is Land:      # open country: surf only where water is near, wind on the heights, in the desert hardly anything else
		_lt -= dt
		if _lt <= 0.0:
			_lt = 0.4; var n := 0.0; for i in 8: var a := TAU * i / 8.0; n += (1.0 if (world as Land).height(p.x + cos(a) * 60.0, p.z + sin(a) * 60.0) < 0.0 else 0.0) + (0.6 if (world as Land).height(p.x + cos(a) * 190.0, p.z + sin(a) * 190.0) < 0.0 else 0.0)
			_lw = n / 12.8
		var dry := world is Canyon; sea = 0.0 if dry else _lw; city = 0.0; edge = 0.25 if dry else 1.0; wind = (0.35 + 0.65 * smoothstep(150.0, 620.0, p.y)) if dry else 0.0
	_v("city", city * (1.0 - 0.75 * nt) * 0.55 * k * lerpf(0.35, 1.0, open) * rn, dt); _v("far", (0.06 if world is Land else 0.35 + 0.35 * city) * k * open * (1.0 - 0.3 * nt), dt); _v("night", nt * 0.75 * k * open * rn, dt)
	_v("sea", sea * 0.60 * k * open, dt); _v("harbour", sea * (0.0 if world is Land else 0.45) * k * open, dt); _v("wind", wind * 0.75 * k * open, dt); _v("hill", edge * (1.0 - sea) * 0.7 * k * open, dt); _v("tunnel", under * 0.8 * k, dt)
	_v("rain", (0.85 * open if wet and not cockpit else (0.30 * open if wet else 0.0)), dt); _v("rain_in", 0.75 * open if wet and cockpit else 0.0, dt)
	if wet and not mute and not get_tree().paused:
		th -= dt
		if th <= 0.0: th = randf_range(14.0, 42.0); var far := randf(); flash.emit(1.0 - far * 0.7); get_tree().create_timer(0.25 + far * 3.2, false).timeout.connect(func(): Snd.any("thunder", lerpf(1.0, -13.0, far), lerpf(1.0, 0.8, far)))
	if not menu and not get_tree().paused: _passes()
## traffic that comes past close and fast
func _passes() -> void:
	if not is_instance_valid(world.follow) or not (world.follow is Vehicle): return
	var f: Vehicle = world.follow
	var o: Vector3 = f.global_position; var vel: Vector3 = f.linear_velocity; var now := Time.get_ticks_msec() * 0.001
	for e in fl:
		if e[0].playing and e[1] != null and is_instance_valid(e[1]): e[0].global_position = (e[1] as Node3D).global_position + Vector3.UP * 0.6
	for c in world.traffic.cars:
		if not c.active or c.dead > 0.0: continue
		var q: Vector3 = c.body.global_position - o; if q.length_squared() > 22500.0: continue
		var rv: Vector3 = -c.body.global_transform.basis.z * c.v - vel; var sp := rv.length(); if sp < 15.0: continue
		var tc := -q.dot(rv) / (sp * sp); if tc <= 0.02 or tc > 1.2 or now - float(done.get(c, -9.0)) < 4.0: continue
		var miss := (q + rv * tc).length(); if miss > 8.5: continue
		done[c] = now; var i := randi() % (PKW.size() if wet else PK.size()); var fam := "passwet" if wet else "pass"; var path := "pro/fx/%s%d.wav" % [fam, i]; if not Snd.has(path): return
		var pt := clampf(0.85 + sp / 110.0, 0.9, 1.6) * (0.82 if c.len > 6.0 else 1.0); var from := maxf((PKW[i] if wet else PK[i]) - tc * pt, 0.0)
		for e in fl:
			if e[0].playing: continue
			var a: AudioStreamPlayer3D = e[0]; e[1] = c.body; a.stream = Snd.st(path); a.pitch_scale = pt; a.volume_db = linear_to_db(clampf(sp / 55.0, 0.15, 1.0) * clampf(1.4 - miss / 9.0, 0.3, 1.0)) + (4.0 if c.len > 6.0 else 1.0); a.global_position = c.body.global_position; a.play(from); break
