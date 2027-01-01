class_name Climate
extends Node
## Weather and daylight that change while the race is on: clouds close in, rain starts and ends, the road dries;
## the day runs from noon over the evening into the night. The change of light happens under a passing cloud.
const DAY := ["day", "golden", "dusk", "night"]
var main; var world: World; var wx := false; var flow := false; var t := 0.0; var rng := RandomNumberGenerator.new()
var lvl := 0.0; var rain := 0.0; var lo := 0.0; var want := 0.0; var next := 0.0; var idx := 0; var t_day := 0.0; var phase := 0.0; var stage := 105.0; var th: Thread; var ek := 1.0; var ek0 := 1.0; var sky2: ShaderMaterial; var seen := Vector3(-1, -1, -1); var ai_i := 0; var ai_w := 0.0; var old_pano: Texture2D; var old_e := 1.0; var old_k := 0.0; var swapping := false
func setup(m, c: Dictionary) -> Climate:
	main = m; world = m.world; wx = bool(c.get("wx", false)); flow = bool(c.get("flow", false)) and DAY.has(world.env.cur); rng.seed = int(c.get("seed", 1)) * 7 + 3; stage = float(c.get("stage", 105.0)); lvl = world.env.lvl; rain = 1.0 if world.env.rain else 0.0; want = rain; lo = lvl; next = rng.randf_range(18.0, 42.0); idx = maxi(DAY.find(world.env.cur), 0); process_mode = Node.PROCESS_MODE_PAUSABLE; return self
func _exit_tree() -> void:
	if main and main.lstep: main.lstep.stop()
	if th: th.wait_to_finish(); th = null
func _process(dt: float) -> void:
	if main.race == null or main.race.rec and main.race.rec.mode != Recorder.OFF or main.race.state < Race.S.RUN: return
	t += dt; if dt > 0.3: dt = 0.3
	if wx: _weather(dt)
	var sun := 1.0
	if flow:
		sun = _daylight(dt); var vl := lerpf(0.46, 1.0, (sun - 0.10) / 0.90)
		if absf(vl - veil) > 0.004 or vl > 0.999 and veil < 1.0: veil = vl; (world.env.env.sky.sky_material as ShaderMaterial).set_shader_parameter("veil", vl)
	var k := Vector3(lvl, rain, sun)
	if k.distance_squared_to(seen) > 0.00012: seen = k; world.weather(lvl, rain, sun); _tell()
	main.rain.emitting = rain > 0.03; main.rain.amount = rain
func _weather(dt: float) -> void:
	next -= dt
	if next <= 0.0: want = 0.0 if want > 0.5 else 1.0; next = rng.randf_range(38.0, 80.0) if want > 0.5 else rng.randf_range(55.0, 120.0); main.race.event.emit("aid", {"k": "wx_rain" if want > 0.5 else "wx_dry"})
	rain = move_toward(rain, want, dt / 14.0)
	if rain > 0.15: lvl = move_toward(lvl, 1.0, dt / 22.0 * rain)
	else: lvl = move_toward(lvl, 0.0, dt / (32.0 if lvl > 0.5 else 75.0))      # standing water runs off quickly, the last damp patches stay
var rate := 1.0; var veil := 1.0
func _daylight(dt: float) -> float:
	dt *= rate; t_day += dt
	if idx < DAY.size() - 1:
		if th == null and world.ready_gi.is_empty() and phase == 0.0 and t_day > stage - 22.0: th = Thread.new(); th.start(world.gi_images.bind(DAY[idx + 1]))
		if t_day > stage and th and not th.is_alive(): world.ready_gi = {DAY[idx + 1]: th.wait_to_finish()}; th = null; phase = 0.001; world.env.env.sky.process_mode = Sky.PROCESS_MODE_REALTIME
	if phase <= 0.0: return 1.0
	phase += dt
	if phase > 4.4 and phase < 6.0 and main.lstep.mode != LightStep.BEFORE: main.lstep.start(LightStep.BEFORE)
	if phase < 6.0: return lerpf(1.0, 0.10, smoothstep(0.0, 5.5, phase))
	if not swapping and phase < 90.0: phase = 100.0; _swap(); return 0.10
	age += 1; if age == 14: main.lstep.mode = LightStep.HOLD
	if swapping: return 0.10
	var u := clampf((phase - 100.0) / 9.0, 0.0, 1.0); var us := smoothstep(0.0, 1.0, u); ek = lerpf(ek0, 1.0, us); main.lstep.k = 1.0 - us; _blend(1.0 - us)
	if sky2: sky2.set_shader_parameter("mixk", 1.0 - smoothstep(0.0, 0.8, u))
	if u >= 1.0: phase = 0.0; ek = 1.0; main.lstep.stop(); if sky2: sky2.set_shader_parameter("mixk", 0.0); world.env.env.sky.process_mode = Sky.PROCESS_MODE_QUALITY; sky2 = null
	return lerpf(0.10, 1.0, smoothstep(0.1, 1.0, u))
func _swap() -> void:
	swapping = true; var e := world.env; var m: ShaderMaterial = e.env.sky.sky_material; old_pano = m.get_shader_parameter("pano"); old_e = m.get_shader_parameter("energy"); old_k = m.get_shader_parameter("knee"); var x0: float = main.base_exp; was = [DAY[idx], e.env.adjustment_saturation, e.env.tonemap_agx_contrast]; idx += 1; t_day = 0.0; age = 0; main.lstep.start(LightStep.AFTER)
	world.set_time(DAY[idx], env_wet(), false); sky2 = e.env.sky.sky_material; sky2.set_shader_parameter("pano2", old_pano); sky2.set_shader_parameter("energy2", old_e); sky2.set_shader_parameter("knee2", old_k); sky2.set_shader_parameter("mixk", 1.0); sky2.set_shader_parameter("veil", veil); e.env.sky.process_mode = Sky.PROCESS_MODE_REALTIME
	now = [e.env.adjustment_saturation, e.env.tonemap_agx_contrast]; gk = -1.0; _blend(1.0); ek0 = x0 / maxf(e.exp0, 0.01); ek = ek0; main.base_exp = e.exp0; seen = Vector3(-1, -1, -1); world.weather(lvl, rain, 0.10); _tell(); main.mb.reset = true
	if world is not Land: await world.shadow_region(main.track_box())
	phase = 100.0; swapping = false; main.race.event.emit("aid", {"k": "tod_" + DAY[idx]})
func env_wet() -> bool: return rain > 0.35
## the look of the film (contrast, colours) and the share of night follow the light gradually; k = share of the hour that is going
var was := []; var now := []; var gk := -1.0; var age := 0
func _blend(k: float) -> void:
	if was.is_empty() or now.is_empty(): return
	var e := world.env.env; e.adjustment_saturation = lerpf(now[0], was[1], k); e.tonemap_agx_contrast = lerpf(now[1], was[2], k); RenderingServer.global_shader_parameter_set("night", lerpf(SkyEnv.P[DAY[idx]].night, SkyEnv.P[was[0]].night, k))
	if absf(k - gk) > 0.03 or k == 0.0 and gk != 0.0: gk = k; e.adjustment_color_correction = SkyEnv.grade(DAY[idx], was[0], k)
## the cars, their tyres, lamps and drivers hear about it
func _tell() -> void:
	var R: Race = main.race; var n: float = SkyEnv.P[world.env.cur].night
	for f in R.fxs: f.set_env(n, lvl)
	if main.paud: main.paud.wet = lvl
	if absf(lvl - ai_w) > 0.12: ai_w = lvl; for d in R.ai: d.prof = PackedFloat32Array(); if R.auto_player: R.auto_player.prof = PackedFloat32Array()
