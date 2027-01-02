extends Node
## Game flow: boot, menu backdrop, garage, races, pause, photo mode and results.
var ui: UIRoot; var world: World; var race: Race; var cam: ChaseCam; var show_room: Showroom; var hud: Hud; var pin: PlayerInput; var mb: MotionBlur; var comp: Compositor; var rain: Rain; var mirror: RoadMirror; var attrs := CameraAttributesPractical.new()
var mode := "boot"; var ph := {"blur": 0.45, "exp": 1.0, "fov": 46.0}; var last_menu := "career"; var last_e := {}; var busy := false; var stage: Node3D; var mcar: CarVisual; var shot := 0; var shot_t := 0.0; var spot := 0; var amb: Ambience; var under := 0.0; var utick := 0; var paud: CarAudio; var base_exp := 1.0; var storms: Storms; var winter: Winter; var fin := false; var tun_t := 0.0; var dofk := 0.0; var dyn_scale := 0.0; var dyn_t := 0.0; var dyn_n := 0; var dyn_up := 0; var dyn_wait := 4.0; var bolt := 0.0; var bolt_t := 9.0
## track, sample index, lateral offset, heading offset, time of day, rain
const SPOTS := [["marina", 0.115, 0.0, 0.35, "golden", false], ["marina", 0.30, 0.0, -0.3, "dusk", true], ["skybridge", 0.42, 0.0, 0.3, "golden", false], ["downtown", 0.35, 0.0, 0.3, "night", true]]
const SHOTS := [[Vector3(-3.2, 0.75, -5.4), Vector3(-1.6, 0.62, -5.9), Vector3(-1.1, 0.62, 0.0), 34.0, 9.0], [Vector3(4.6, 1.1, 5.2), Vector3(3.4, 0.8, 6.2), Vector3(-1.0, 0.62, 0.0), 32.0, 9.0], [Vector3(-3.0, 0.42, -2.9), Vector3(-3.3, 0.46, -1.6), Vector3(-1.0, 0.48, 0.2), 30.0, 8.0], [Vector3(-7.5, 2.7, 8.5), Vector3(-6.0, 3.6, 9.5), Vector3(-1.5, 1.8, -6.0), 46.0, 10.0]]
func _ready() -> void:
	add_to_group("main"); process_mode = Node.PROCESS_MODE_ALWAYS; process_priority = 20; ui = UIRoot.new(); add_child(ui); ui.setup(self); ui.open("loading", ["res://assets/ui/poster0.jpg"]); await get_tree().process_frame; await get_tree().process_frame
	region = OS.get_environment("MR_REGION") if OS.get_environment("MR_REGION") != "" else String(Game.d.get("region", "city")); await _load_region(0.96)
	cam = ChaseCam.new(); cam.cull_mask &= ~16; add_child(cam); cam.process_mode = Node.PROCESS_MODE_PAUSABLE; cam.attributes = attrs; cam.current = true; comp = Compositor.new(); mb = MotionBlur.new(); lstep = LightStep.new(); comp.compositor_effects = [lstep, mb]; cam.compositor = comp; rain = Rain.new(); rain.cam = cam; rain.emitting = false; add_child(rain); mirror = RoadMirror.new(); mirror.main = self; add_child(mirror)
	show_room = Showroom.new(); add_child(show_room); show_room.visible = false; amb = Ambience.new(); add_child(amb); amb.setup(world); amb.flash.connect(func(a): bolt = a; bolt_t = 0.0)
	Snd.warm(); apply_quality(); if ui.bar: ui.bar.v = 1.0
	if OS.get_environment("MR_TEST") != "" and ResourceLoader.exists("res://tests/auto.gd"): var t = load("res://tests/auto.gd").new(); t.main = self; add_child(t); return
	if Bench.wanted() != "": _menu_scene(); mode = "menu"; var b := Bench.new(); b.name = "Bench"; add_child(b); b.run(self, Bench.wanted()); return
	await ui.fade.to(1.0, 0.35); _menu_scene(); ui.open("splash", [], false); Snd.music("menu"); ui.fade.to(0.0, 0.8)
## two worlds: the city and the highlands. Only one of them is in memory.
var region := "city"
func _load_region(top: float) -> void:
	if region != "city": Land.KEY = region; Land.DIR = "res://world/%s/" % region
	world = Canyon.new() if region == "canyon" else (Land.new() if region == "land" else World.new()); world.process_mode = Node.PROCESS_MODE_PAUSABLE; add_child(world); world.loading.connect(func(p): if ui.bar: ui.bar.v = p * top); await world.load_all(); var sc := Secrets.new(); world.add_child(sc); sc.setup(world); world.extra_ways = sc._ways(); var gt := Gates.new(); world.add_child(gt); gt.setup(world, region)
static func region_of(tid: String) -> String: var t: Dictionary = Track.all().get(tid, {}); return String(t.get("region", "land" if t.get("land", false) else "city"))
func to_region(r: String) -> void:
	if r == region: return
	region = r; Game.d.region = r; var o := world; if o is Land: (o as Land).unbind()
	amb.world = null; world = null; remove_child(o); o.queue_free(); await get_tree().process_frame; await get_tree().process_frame; await _load_region(0.9); amb.world = world; apply_quality()
func apply_quality() -> void:
	dyn_scale = 0.0; dyn_up = 0; var q := Game.quality(); world.apply_quality(q); mirror.quality(int(Game.s.preset)); show_room.quality(int(Game.s.preset)); Game.apply_view(get_viewport()); mb.strength = float(Game.s.mb_amt) if int(q.mblur) else 0.0; mb.enabled = int(q.mblur) == 1; mb.samples = [9, 12, 16, 20, 12][int(Game.s.preset)]; RenderingServer.camera_attributes_set_dof_blur_quality([RenderingServer.DOF_BLUR_QUALITY_LOW, RenderingServer.DOF_BLUR_QUALITY_LOW, RenderingServer.DOF_BLUR_QUALITY_MEDIUM, RenderingServer.DOF_BLUR_QUALITY_HIGH, RenderingServer.DOF_BLUR_QUALITY_MEDIUM][int(Game.s.preset)], false); RenderingServer.camera_attributes_set_dof_blur_bokeh_shape(RenderingServer.DOF_BOKEH_HEXAGON); _studio_env()
func _studio_env() -> void: if cam and show_room: cam.environment = show_room.env if show_room.visible else null
func apply_input() -> void:
	if pin: pin.apply()
	if race and race.player and not race.player.ai: race.player.arcade = bool(Game.s.arcade); race.player.feel = int(Game.s.arcade)
# ------------------------------------------------------------------ menu
func after_splash() -> void:
	if not Game.d.seen: ui.open("lang", [], false)
	else: to_menu()
func to_menu(target := "main") -> void:
	if busy: return
	busy = true; await ui.fade.to(1.0, 0.22); get_tree().paused = false; if race: _clear_race()
	if stage == null or show_room.ready_: _menu_scene()
	mode = "menu"; Snd.music("menu"); ui.close(); ui.open("main"); if target == "garage": ui.gsel = Game.d.car; ui.open("garage"); _studio(true)
	busy = false; ui.fade.to(0.0, 0.4)
func on_screen(n: String) -> void:
	if show_room.ready_ and mode == "menu":      # all menus live in the garage: the camera walks over, nothing is loaded
		var v: String = {"garage": {"up": "rear", "paint": "front"}.get(ui.gtab, "garage"), "main": "main"}.get(n, "side"); if show_room.vw != v: show_room.view(v)
		if n == "main" and show_room.id != Game.d.car: show_room.show_car(Game.d.car, Game.car_opts(Game.d.car))
		return
	var g := n == "garage"; if show_room.visible == g: return
	ui.fade.color.a = 1.0; _studio(g); await get_tree().process_frame; await get_tree().process_frame; ui.fade.to(0.0, 0.45)
func _studio(on: bool) -> void:
	world.studio = on; show_room.visible = on; world.visible = not on; if stage: stage.visible = not on
	hs = 0.0; _hall_scale(0.0) if on and show_room.ready_ else get_viewport().set("scaling_3d_scale", float(Game.g("scale")))
	if on: show_room.bind()
	else: world.bind_gi()
	_studio_env()
func _menu_scene() -> void:
	mode = "menu"; if stage: stage.queue_free(); stage = null
	if show_room.ready_: mcar = null; cam.v = null; cam.special = ""; rain.emitting = false; show_room.show_car(Game.d.car, Game.car_opts(Game.d.car)); show_room.view("main", true); _studio(true); return
	_studio(false)
	stage = Node3D.new(); add_child(stage); stage.process_mode = Node.PROCESS_MODE_PAUSABLE; spot = randi() % SPOTS.size() if OS.get_environment("SPOT") == "" else int(OS.get_environment("SPOT")); var s: Array = SPOTS[spot]; var t := Track.make(s[0]); var f: float = t.n * s[1]; var x := t.xf(f, s[2], 0.0); x.basis = x.basis.rotated(Vector3.UP, s[3]); mcar = CarVisual.new(); mcar.setup(Game.d.car, Game.car_opts(Game.d.car)); stage.add_child(mcar); mcar.global_transform = x; world.set_time(s[4], s[5]); base_exp = world.env.exp0; mcar.set_lights(1.0, 0.15, false, 0); _menu_lamp(); _settle(); world.follow = mcar; world._pp = Vector3(1e9, 0, 0); world.traffic.focus = mcar; world.traffic.racers = []; var ed := {}; for j in t.raw.junc: ed[int(j[1])] = true; ed[int(j[3])] = true
	world.shadow_region(Rect2(x.origin.x - 260.0, x.origin.z - 260.0, 520.0, 520.0))
	world.life.start(null); world.traffic.close_lanes([mcar.global_position]); world.traffic.set_route(ed); world.traffic.near = 60.0; world.traffic.populate(10); world.traffic.reset(); rain.emitting = s[5]; rain.visible = s[5]; shot = 0; shot_t = 0.0; cam.v = null
## stand the car on the real road surface: height and tilt from what is under its four tyres
func _settle() -> void:
	for k in 2: await get_tree().physics_frame
	if mcar == null or not is_instance_valid(mcar) or not mcar.is_inside_tree(): return
	var x := mcar.global_transform; var h: Array[Vector3] = []; var sp := world.get_world_3d().direct_space_state
	for p in mcar.wheel_pos:
		var q := PhysicsRayQueryParameters3D.create(x * Vector3(p.x, 1.5, p.z), x * Vector3(p.x, -1.5, p.z), 3); var r := sp.intersect_ray(q)
		if r.is_empty(): return
		h.append(r.position)
	var n := (h[3] - h[0]).cross(h[2] - h[1]).normalized(); if n.y < 0.0: n = -n
	if n.y < 0.9: return
	var z := (h[2] + h[3] - h[0] - h[1]).normalized(); z = (z - n * z.dot(n)).normalized(); var w := mcar.wheel_pos; var c := (h[0] + h[1] + h[2] + h[3]) * 0.25; mcar.global_transform = Transform3D(Basis(n.cross(z), n, z), c - z * (w[0].z + w[2].z) * 0.5)
func _menu_lamp() -> void:
	var n: float = SkyEnv.P[SPOTS[spot][4]].night; if n < 0.3: return
	var l := OmniLight3D.new(); l.omni_range = 9.0; l.omni_attenuation = 0.6; l.light_color = Color(1.0, 0.74, 0.48); l.light_cull_mask = 2; l.light_energy = 1.3 * n; mcar.add_child(l); l.position = Vector3(-2.4, 4.4, -2.2)
func menu_car() -> void:
	if show_room.ready_ and mode == "menu": show_room.show_car(Game.d.car, Game.car_opts(Game.d.car)); return
	if stage == null: return
	var x := mcar.global_transform; mcar.queue_free(); mcar = CarVisual.new(); mcar.setup(Game.d.car, Game.car_opts(Game.d.car)); stage.add_child(mcar); mcar.global_transform = x; mcar.set_lights(1.0, 0.15, false, 0); _menu_lamp(); world.follow = mcar; world.traffic.focus = mcar
func quit() -> void: await ui.fade.to(1.0, 0.3); get_tree().quit()
# ------------------------------------------------------------------ race
func _clear_race() -> void:
	_rp.clear()
	for n in [hud, pin, race]: if n and is_instance_valid(n): n.queue_free()
	_perf_save(); world.env.env.background_energy_multiplier = 1.0; if is_instance_valid(storms): storms.queue_free()
	storms = null; world.storm_sun = 1.0; if is_instance_valid(winter): winter.stop(); winter.queue_free()
	winter = null; bolt_t = 9.0; hud = null; pin = null; race = null; paud = null; cam.leave(); cam.v = null; cam.special = ""; Engine.time_scale = 1.0; cam.process_mode = Node.PROCESS_MODE_PAUSABLE
func free_drive(r := "") -> void: start_race({"mode": "free", "track": {"land": "coast", "canyon": "skyway"}.get(r if r != "" else region, "marina"), "time": ["day", "golden", "dusk", "night"][randi() % 4], "wet": randf() < 0.25, "opponents": 0, "traffic": 26, "laps": 1, "reward": 0})
func restart() -> void: start_race(last_e)
func start_race(e: Dictionary) -> void:
	if busy: return
	busy = true; last_e = e; fin = false; await ui.fade.to(1.0, 0.22); get_tree().paused = false; if race: _clear_race()
	if stage: stage.queue_free(); stage = null; mcar = null
	_studio(false); mode = "load"; var tid := String(e.track).trim_suffix("_r"); var free: bool = e.mode == "free"; ui.close(); ui.open("loading", [Game.pic(tid, e.time) if not free else "res://assets/ui/%s.jpg" % {"land": "poster1", "canyon": "poster2"}.get(String(e.get("region", region)), "poster0"), Loc.t("t_" + tid) if not free else Loc.t("r_" + String(e.get("region", region))), "%s   ·   %s   ·   %s" % [Loc.t("m_" + e.mode) if not free else Loc.t("free"), Loc.t(Game.hour(e)), Loc.t(Game.sky(e))]], false); ui.fade.to(0.0, 0.25); var t0 := Time.get_ticks_msec(); await get_tree().create_timer(0.35).timeout; if ui.bar: ui.bar.v = 0.5
	await get_tree().process_frame; await to_region(String(e.get("region", region_of(String(e.track)))))
	var c := e.duplicate(); c.car = Game.car_opts(Game.d.car); c.arcade = bool(Game.s.arcade); c.cinematic = bool(Game.s.kocam); c.intro = 5.2
	race = Race.new(); race.process_mode = Node.PROCESS_MODE_PAUSABLE; add_child(race); hud = Hud.new(); ui.hudbox.add_child(hud); race.setup(world, c, cam); base_exp = world.env.exp0; hud.setup(race); hud.modulate.a = 1.0 if free else 0.0; pin = PlayerInput.new(); pin.process_mode = Node.PROCESS_MODE_PAUSABLE; add_child(pin); pin.setup(race, cam); paud = CarAudio.new(); paud.setup(race.player, true); paud.pop.connect(race.fxs[race.racers.find(race.player)].pop_now); paud.wet = world.env.lvl
	for r in race.racers: if r != race.player: var ra := CarAudio.new(); ra.setup(r, false); ra.wet = paud.wet
	race.event.connect(_rev); race.finished.connect(_finished); rain.emitting = e.get("wet", false); rain.amount = 1.0; rain.visible = rain.emitting; if is_instance_valid(storms): storms.queue_free(); storms = null
	world.storm_sun = 1.0; if e.get("storm", "") == "any": e = e.duplicate(); var sk := Storms.kinds(Land.KEY if world is Land else "city"); e.storm = sk[randi() % sk.size()]
	if e.get("storm", "") != "": storms = Storms.new(); add_child(storms); storms.setup(self, e)
	if is_instance_valid(winter): winter.stop(); winter.queue_free()
	winter = null; if world is Land and (world as Land).trk: (world as Land).trk.clear_all()
	if e.get("winter", false) and Winter.can(world): winter = Winter.new(); add_child(winter); winter.setup(self, e)
	if e.get("wx", false) or e.get("flow", false) or e.get("storm", "") != "": climate = Climate.new(); race.add_child(climate); climate.setup(self, e)
	mb.reset = true; mb.car_ext = Vector3(race.player.vis.meta.size[0] * 0.5 + 0.15, race.player.vis.meta.size[2] * 0.5 + 0.05, race.player.vis.meta.size[1] * 0.5 + 0.2); mb.car_ctr = Vector3(0, race.player.vis.meta.size[2] * 0.5 + 0.09, 0); if ui.bar: ui.bar.v = 1.0
	var lo := Vector2(1e9, 1e9); var hi := -lo
	for q in race.track.c: lo = lo.min(Vector2(q.x, q.z)); hi = hi.max(Vector2(q.x, q.z))
	if free: lo = Vector2(-820, -820); hi = Vector2(820, 820)
	await world.shadow_region(Rect2(lo - Vector2(45, 45), hi - lo + Vector2(90, 90)))
	while Time.get_ticks_msec() - t0 < 1900: await get_tree().process_frame
	await ui.fade.to(1.0, 0.2); race.t_state = 0.0; ui.close(); mode = "race"; busy = false; Snd.music("race"); ui.fade.to(0.0, 0.5)
func _rev(k: String, d: Dictionary) -> void:
	match k:
		"count_start": var t := hud.create_tween(); t.tween_property(hud, "modulate:a", 1.0, 0.4); mb.reset = true
		"respawn": mb.reset = true
		"hit": if paud and d.s < 7.0 and race.player.linear_velocity.length() > 6.0: paud.scr = minf(paud.scr + 0.5 + d.s * 0.08, 1.0)
func _finished(r: Dictionary) -> void:
	fin = true; var e := last_e; var st := Game.grade(e, r) if e.has("id") else _qgrade(e, r); var old := int(Game.d.stars.get(e.get("id", ""), 0)); var pay := int(float(e.reward) * [0.2, 0.45, 0.7, 1.0][st] + maxi(st - old, 0) * float(e.reward) * (0.4 if e.has("id") else 0.0) + r.knock * 250 + r.score * 0.04); pay = int(pay / 10.0) * 10
	if e.has("id") and st > old: Game.d.stars[e.id] = st
	Game.d.xp = int(Game.d.get("xp", 0)) + 300 + 350 * int(st) + mini(int(r.score) / 12, 1200); Game.d.money = int(Game.d.money) + pay; if float(r.best) > 0.0: var b := float(Game.d.best.get(e.track, 0.0)); if b == 0.0 or r.best < b: Game.d.best[e.track] = r.best
	Game.save(); Snd.ui("go", -4.0, 0.8); var me := race; var tw := hud.create_tween(); tw.tween_property(hud, "modulate:a", 0.0, 0.6); await get_tree().create_timer(2.6, true, false, true).timeout
	if race == me and me != null: race.rec.on = false; ui.open("results", [r, {"stars": st, "money": pay}], false)
func _qgrade(e: Dictionary, r: Dictionary) -> int: return Game.grade(e, r)
## ------------------------------------------------------------------ replay
var rp: Replay; var res_args := []
var climate: Climate; var lstep: LightStep
func track_box() -> Rect2:
	var a := Vector2(1e9, 1e9); var b := -a
	for q in race.track.c: a = a.min(Vector2(q.x, q.z)); b = b.max(Vector2(q.x, q.z))
	if race.cfg.mode == "free": a = Vector2(-820, -820); b = Vector2(820, 820)
	return Rect2(a - Vector2(45, 45), b - a + Vector2(90, 90))
func cut_camera() -> void: mb.reset = true
func replay() -> void:
	if race == null or race.rec.F.size() < 60 or rp: return
	res_args = ui.args; await ui.fade.to(1.0, 0.2); race.rec.play_start(); race.td_t = 0.0; race.slow_t = 0.0; Engine.time_scale = 1.0; hud.visible = false; rp = Replay.new(); race.add_child(rp); rp.setup(race, cam); ui.open("replay", [], false); _mute(false)
	ui.fade.to(0.0, 0.3)
func replay_end() -> void:
	if rp == null: return
	await ui.fade.to(1.0, 0.2); rp.stop(); rp.queue_free(); rp = null; race.rec.hold = true; race.rec.cur = race.rec.F.size() - 2.0; cam.start_special("finish")
	ui.open("results", res_args, false); ui.fade.to(0.0, 0.3)
func next() -> void: to_menu(); last_menu = "career" if last_e.has("id") else "quick"
func pause() -> void:
	if mode != "race" or busy or fin or get_tree().paused: return
	get_tree().paused = true; ui.hist.clear(); ui.open("pause", [], false); hud.visible = false; _mute(true)
func resume() -> void: ui.close(); hud.visible = true; get_tree().paused = false; _mute(false); mb.reset = true
func _mute(on: bool) -> void: for b in ["Engine", "SFX"]: AudioServer.set_bus_mute(AudioServer.get_bus_index(b), on)
func reset_car() -> void:
	resume()
	if race.cfg.mode == "free": race.respawn_free(race.player)
	else: race.respawn(race.player)
func photo() -> void:
	get_tree().paused = true; hud.visible = false; _mute(true); cam.process_mode = Node.PROCESS_MODE_ALWAYS; cam.start_special("photo"); cam.orbit = Vector2(race.player.global_rotation.y + 2.6, 0.12); cam.orbit_d = 6.2; ph.exp = 1.0; ph.fov = 46.0; ui.open("photo", [], false)
func photo_end() -> void: cam.process_mode = Node.PROCESS_MODE_PAUSABLE; cam.end_special(); world.env.env.tonemap_exposure = base_exp * world.dazzle; ui.open("pause", [], false)
func photo_take() -> void:
	ui.visible = false; await get_tree().process_frame; await RenderingServer.frame_post_draw; var im := get_viewport().get_texture().get_image(); ui.visible = true; var d := OS.get_system_dir(OS.SYSTEM_DIR_PICTURES) + "/Meridian Rush"; DirAccess.make_dir_recursive_absolute(d); var p := d + "/MR_%s.png" % Time.get_datetime_string_from_system().replace(":", "-"); im.save_png(p); ui.fade.color = Color(1, 1, 1, 0.8); await ui.fade.to(0.0, 0.35); ui.fade.color = Color(0.01, 0.012, 0.018, 0.0); ui.say("%s %s" % [Loc.t("saved"), p])
func _notification(w: int) -> void: if w == NOTIFICATION_APPLICATION_FOCUS_OUT and not has_node("Bench") and mode == "race" and OS.has_feature("template"): pause()
func _unhandled_input(e: InputEvent) -> void:
	if mode != "race" or busy or race == null or get_tree().paused: return
	if e.is_action_pressed("pause"): get_viewport().set_input_as_handled(); pause()
	elif e.is_action_pressed("photo") and not fin: pause(); photo()
	elif race.state == Race.S.INTRO and (e.is_action_pressed("ui_accept") or e.is_action_pressed("acc")): race.start_now()
# ------------------------------------------------------------------ per frame
func _process(dt_: float) -> void: var t0_ := Time.get_ticks_usec(); _frame(dt_); Prof.add("main.f", t0_)
func _frame(dt: float) -> void:
	if world == null or cam == null: return
	var rd := dt / maxf(Engine.time_scale, 0.01); var dof := int(Game.g("dof")) == 1; attrs.dof_blur_near_enabled = false
	if show_room.visible:
		if show_room.ready_: _hall_scale(rd)
		mb.strength = 0.0; show_room.camera(cam); _dof(cam.global_position.distance_to(show_room.cfocus) + 3.0, 6.0, 0.012 if show_room.vw != "side" else 0.05, 9.0); attrs.dof_blur_near_enabled = false; rain.visible = false; amb.mute = true; return
	cam.night = float(SkyEnv.P[world.env.cur].night) if world.env.cur != "" else 0.0; cam.rain = rain.amount if rain.emitting and (mode != "race" or tun_t < 0.5) else 0.0
	rain.inside = cam.cab != null and cam.cab.on; rain.visible = rain.emitting; amb.mute = false; amb.menu = mode == "menu"; amb.wet = rain.emitting; amb.under = tun_t if mode == "race" else 0.0; amb.cockpit = cam.mode == ChaseCam.M.COCKPIT and mode == "race" and cam.special == ""
	if mode == "menu" and mcar:
		var s: Array = SHOTS[shot]; shot_t += rd; if shot_t > s[4]: shot = (shot + 1) % SHOTS.size(); shot_t = 0.0; s = SHOTS[shot]
		var u := shot_t / float(s[4]); var x := mcar.global_transform; var b := x.basis; cam.global_position = x.origin + b * (s[0] as Vector3).lerp(s[1], u) + Vector3.UP * 0.0; var tgt := x.origin + b * (s[2] as Vector3); cam.look_at(tgt, Vector3.UP); cam.fov = s[3]; cam.h_offset = 0.0; var side: float = [-1.35, 0.9, -0.8, -0.6][shot] * (1.0 if ui.name_ != "splash" else 0.0); cam.h_offset = -absf(side) * (1.0 if shot != 3 else 1.6); _dof(cam.global_position.distance_to(x.origin), 1.4, 0.07, 6.0); mb.car = null; mb.strength = 0.0; return
	if mode == "race" and not get_tree().paused:
		_dynres(rd); _perf(rd); bolt_t += rd; var lit := 0.0
		if bolt_t < 1.2: lit = bolt * (exp(-bolt_t * 16.0) + 0.8 * exp(-absf(bolt_t - 0.13) * 26.0) + 0.45 * exp(-absf(bolt_t - 0.31) * 14.0))   # lightning: two or three quick strokes light up the whole street
		world.env.env.tonemap_exposure = base_exp * world.dazzle * world.eye * (climate.ek if is_instance_valid(climate) else 1.0) * (1.0 + 2.6 * lit); world.env.env.background_energy_multiplier = 1.0 + 3.5 * lit
	if race and race.player:
		cam.h_offset = 0.0; var p := race.player; mb.car = p.vis; mb.car_xf = p.shown(); mb.strength = float(Game.s.mb_amt) * (0.34 if cam.special != "" else (0.74 if race.player.nitro_on > 0 else 0.50)) if not get_tree().paused else 0.0; mb.fps_scale = clampf((1.0 / 60.0) / maxf(rd, 0.001), 0.02, 1.2); _mb_rivals()
		if get_tree().paused:
			if ui.name_ == "photo": cam.fov = ph.fov; cam.near = 0.05; world.env.env.tonemap_exposure = base_exp * world.dazzle * ph.exp * world.eye; _dof(cam.global_position.distance_to(p.global_position), 1.5, ph.blur * 0.2, 5.0) if ph.blur > 0.01 else _nodof()
			return
		if rp: _dof(cam.global_position.distance_to(rp.look), 5.0 if cam.fov > 30.0 else 9.0, 0.03 if cam.fov > 30.0 else 0.05, 24.0) if dof and Replay.CAMS[rp.ci] in ["tv", "drone", "heli"] else _nodof()
		elif cam.special in ["finish", "takedown", "wreck", "orbit"] or race.state == Race.S.INTRO: _dof(cam.global_position.distance_to((cam.sp_target if cam.special == "takedown" and is_instance_valid(cam.sp_target) else p).global_position), 3.0, 0.05, 14.0) if dof else _nodof()
		elif dof: attrs.dof_blur_far_enabled = true; attrs.dof_blur_far_distance = 110.0; attrs.dof_blur_far_transition = 420.0; attrs.dof_blur_amount = 0.035
		else: _nodof()
		utick += 1
		if utick % 10 == 0:
			var q := PhysicsRayQueryParameters3D.create(cam.global_position, cam.global_position + Vector3.UP * 14.0, 2 | 16); q.hit_back_faces = true; under = 1.0 if not world.get_world_3d().direct_space_state.intersect_ray(q).is_empty() else 0.0; 
		rain.visible = rain.emitting and under < 0.5; tun_t = lerpf(tun_t, under, dt * 3.0); 
		if paud: paud.tun = tun_t; paud.view = 0 if cam.special != "" or cam.mode <= ChaseCam.M.FAR else (2 if cam.mode == ChaseCam.M.COCKPIT else 1)
		rain.lens = 0.0 if cam.mode == ChaseCam.M.COCKPIT else 1.0
var _rp := {}
func _mb_rivals() -> void:
	var L := []; var c := cam.global_position
	for r in race.racers:
		if r == race.player: continue
		var x: Transform3D = r.shown(); var d := x.origin.distance_squared_to(c); var pv: Vector3 = _rp.get(r, x.origin); _rp[r] = x.origin
		if d < 6400.0: var m := x.origin + x.basis.y * 0.65; var q := x.origin - pv; L.append([d, Vector4(m.x, m.y, m.z, r.vis.meta.size[1] * 0.5 + 0.15), Vector4(x.basis.x.x, x.basis.x.y, x.basis.x.z, 0), Vector4(x.basis.z.x, x.basis.z.y, x.basis.z.z, 0), Vector4(q.x, q.y, q.z, 0)])
	L.sort_custom(func(a, b): return a[0] < b[0]); var o := []
	for i in mini(L.size(), 6): o.append(L[i].slice(1))
	mb.rivals = o
## a small local diary next to the program: how smoothly every race ran on this computer (nothing is sent anywhere)
var pf := PackedFloat32Array(); var pg := 0.0; var pgn := 0
func _perf(rd: float) -> void:
	if race == null or race.state != Race.S.RUN or OS.get_environment("MR_TEST") != "": return
	if pf.size() < 60000: pf.append(rd); var g := RenderingServer.viewport_get_measured_render_time_gpu(get_viewport().get_viewport_rid()); if g > 0.1: pg += g; pgn += 1
func _perf_save() -> void:
	if pf.size() < 300: pf.clear(); return
	var a := pf.duplicate(); a.sort(); var n := a.size(); var sum := 0.0; for v in a: sum += v
	var k := maxi(n / 100, 1); var lo := 0.0; for i in k: lo += a[n - 1 - i]
	var h := 0; for v in a: h += int(v > 0.1)
	var line := "%s v%s %s | %s %s %s | preset %s scale %.2f | fps %.1f  1%%low %.1f  worst %.0f ms  hitches>100ms %d | gpu %.1f ms | ram %d MB vram %d MB" % [Time.get_datetime_string_from_system(false, true), Game.VER, Game.gpu, last_e.get("track", "?"), last_e.get("time", "?"), "wet" if last_e.get("wet", false) else "dry", Game.QN[int(Game.s.preset)] if int(Game.s.preset) < Game.QN.size() else "custom", get_viewport().scaling_3d_scale, n / maxf(sum, 0.01), k / maxf(lo, 0.001), a[n - 1] * 1000.0, h, pg / maxf(pgn, 1), OS.get_static_memory_usage() / 1048576, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED) / 1048576]
	pf.clear(); pg = 0.0; pgn = 0; var p := OS.get_executable_path().get_base_dir().path_join("performance.txt") if OS.has_feature("template") else "user://performance.txt"; var old := FileAccess.get_file_as_string(p).split("\n", false) if FileAccess.file_exists(p) else PackedStringArray()
	old.append(line); if old.size() > 40: old = old.slice(old.size() - 40)
	var f := FileAccess.open(p, FileAccess.WRITE); if f == null: f = FileAccess.open("user://performance.txt", FileAccess.WRITE)
	if f: f.store_string("\n".join(old) + "\n"); f.close()
## the garage is a light scene: drawn sharper than the city, as long as the computer keeps up
var hs := 0.0; var ht := 0.0; var hn := 0
func _hall_scale(rd: float) -> void:
	var base := float(Game.g("scale"))
	if hs <= 0.0: hs = maxf(base, 0.80); ht = -1.5; hn = 0
	ht += rd; hn += 1 if ht > 0.0 else 0
	if ht > 2.0 and OS.get_environment("MR_TEST") == "": var f := hn / ht; ht = 0.0; hn = 0; if f < 42.0 and RenderingServer.viewport_get_measured_render_time_gpu(get_viewport().get_viewport_rid()) > 18.0: hs = maxf(hs - 0.08, minf(base, 0.56))
	if absf(get_viewport().scaling_3d_scale - hs) > 0.004: get_viewport().scaling_3d_scale = hs
## keep the frame rate up by trading internal resolution, in small, rare steps
func _dynres(rd: float) -> void:
	if int(Game.s.dyn) == 0 or OS.get_environment("MR_TEST") != "": return
	if dyn_wait > 0.0: dyn_wait -= rd; dyn_t = 0.0; dyn_n = 0; return
	dyn_t += rd; dyn_n += 1
	if dyn_t < 2.5: return
	var fps := dyn_n / dyn_t; dyn_t = 0.0; dyn_n = 0; var gpu := RenderingServer.viewport_get_measured_render_time_gpu(get_viewport().get_viewport_rid()); var top := float(Game.g("scale")); var cur := dyn_scale if dyn_scale > 0.0 else top; var nw := cur
	if fps < 29.0 and gpu > 30.0: nw = maxf(cur - (0.08 if gpu > 40.0 else 0.04), 0.52)
	elif gpu < 22.0 and gpu > 0.1 and cur < top - 0.01 and dyn_up < 5: nw = minf(cur + 0.05, top); dyn_up += 1
	if absf(nw - cur) > 0.005: dyn_scale = nw; get_viewport().scaling_3d_mode = Viewport.SCALING_3D_MODE_FSR if int(Game.g("up")) < 2 else Viewport.SCALING_3D_MODE_FSR2; get_viewport().scaling_3d_scale = nw; dyn_wait = 1.5
func _dof(d: float, tr: float, amt: float, far: float) -> void: attrs.dof_blur_far_enabled = true; attrs.dof_blur_far_distance = d + 1.8; attrs.dof_blur_far_transition = far; attrs.dof_blur_near_enabled = d > 3.0; attrs.dof_blur_near_distance = maxf(d - 2.8, 0.2); attrs.dof_blur_near_transition = tr; attrs.dof_blur_amount = amt
func _nodof() -> void: attrs.dof_blur_far_enabled = false; attrs.dof_blur_near_enabled = false
