extends Node
## Global state: settings, save game, career data, quality presets.
signal settings_changed
const SAVE := "user://save.json"
const Q := [
	{"scale": 0.60, "up": 1, "aa": 3, "shadows": 1, "ssao": 0, "ssr": 0, "gi": 0, "probe": 0, "glow": 1, "vfog": 0, "detail": 0, "lod": 170.0, "lodpx": 4.0, "mblur": 1, "dof": 0, "aniso": 1, "lights": 0, "grass": 0, "phys": 60},
	{"scale": 0.77, "up": 1, "aa": 3, "shadows": 1, "ssao": 1, "ssr": 0, "gi": 0, "probe": 1, "glow": 1, "vfog": 0, "detail": 1, "lod": 230.0, "lodpx": 2.0, "mblur": 1, "dof": 1, "aniso": 3, "lights": 0, "grass": 1, "phys": 60},
	{"scale": 1.0, "up": 0, "aa": 3, "shadows": 2, "ssao": 2, "ssr": 2, "gi": 0, "probe": 1, "glow": 1, "vfog": 1, "detail": 2, "lod": 340.0, "lodpx": 1.0, "mblur": 1, "dof": 1, "aniso": 4, "lights": 2, "grass": 2, "phys": 120},
	{"scale": 1.0, "up": 2, "aa": 3, "shadows": 3, "ssao": 3, "ssr": 3, "gi": 1, "probe": 2, "glow": 1, "vfog": 2, "detail": 3, "lod": 800.0, "lodpx": 0.5, "mblur": 1, "dof": 1, "aniso": 4, "lights": 3, "grass": 3, "phys": 120},
]
const QN := ["low", "medium", "high", "ultra"]
const VER := "5.2.0"
var s := {"ver": "", "lang": "", "preset": -1, "g": {}, "vsync": 1, "fps": 0, "full": 1, "showfps": 0, "v_master": 0.9, "v_music": 0.55, "v_engine": 0.85, "v_sfx": 0.9, "arcade": 1, "autogear": 1, "abs": 1, "tcs": 1, "esc": 1, "units": 0, "shake": 0.8, "fov": 62.0, "kocam": 1, "mb_amt": 0.7, "dyn": 1, "ghost": 1, "mdmg": 1, "keys": {}, "pads": {}, "wh_sens": 1.0, "wh_dead": 0.06}
var d := {"money": 6000, "xp": 0, "car": "kestrel", "cars": {"kestrel": {"up": [0, 0, 0, 0]}}, "stars": {}, "best": {}, "seen": false, "races": 0}
var career: Array = []; var gpu := ""; var dirty := false
func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS; _load(); _actions(); Binds.remember(); Binds.apply(); _career(); gpu = RenderingServer.get_video_adapter_name(); add_child(Phone.new())
	if s.lang == "": var l := OS.get_locale_language(); s.lang = l if l in Loc.LANGS else ("ru" if l in ["be", "uk", "kk"] else "en")
	Loc.lang = s.lang
	if int(s.preset) < 0 or s.g.is_empty(): set_preset(detect())
	if str(s.ver) != VER: s.ver = VER; set_preset(int(s.preset) if int(s.preset) in [0, 1, 2, 3] else detect())   # graphics presets changed with this version: start from the new values
	apply_window()
func detect() -> int:
	var n := gpu.to_lower(); var ty := RenderingServer.get_video_adapter_type()
	if ty == RenderingDevice.DEVICE_TYPE_INTEGRATED_GPU or ty == RenderingDevice.DEVICE_TYPE_CPU: return 1 if n.contains("780m") or n.contains("890m") or n.contains("880m") or n.contains("680m") else 0
	for k in ["4090", "4080", "4070", "5090", "5080", "5070", "7900", "7800", "9070", "3090", "3080"]: if n.contains(k): return 3
	for k in ["1050", "1030", "mx", "rx 550", "rx 560", "940", "960", "950", "750"]: if n.contains(k): return 1
	return 2
func set_preset(i: int) -> void: s.preset = i; s.g = Q[i].duplicate(); save()
func g(k: String): return s.g.get(k, Q[1][k])
func apply_window() -> void:
	if DisplayServer.get_name() == "headless": return
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_MAILBOX if s.vsync else DisplayServer.VSYNC_DISABLED); Engine.max_fps = [maxi(int(ceil(DisplayServer.screen_get_refresh_rate())), 60) if s.vsync else 0, 30, 60, 90, 120, 144][int(s.fps)]
	if OS.has_feature("template"): var m := DisplayServer.window_get_mode(); var w := DisplayServer.WINDOW_MODE_FULLSCREEN if s.full else DisplayServer.WINDOW_MODE_WINDOWED; if m != w: DisplayServer.window_set_mode(w)
func apply_view(vp: Viewport) -> void:
	Engine.physics_ticks_per_second = int(g("phys")); Engine.max_physics_steps_per_frame = 4 if int(g("phys")) <= 60 else 8; RenderingServer.viewport_set_measure_render_time(vp.get_viewport_rid(), true)
	vp.scaling_3d_mode = [Viewport.SCALING_3D_MODE_BILINEAR, Viewport.SCALING_3D_MODE_FSR, Viewport.SCALING_3D_MODE_FSR2][int(g("up"))]; vp.scaling_3d_scale = float(g("scale")); vp.fsr_sharpness = 0.35
	var a := int(g("aa")); vp.msaa_3d = Viewport.MSAA_DISABLED; vp.screen_space_aa = [Viewport.SCREEN_SPACE_AA_DISABLED, Viewport.SCREEN_SPACE_AA_FXAA, Viewport.SCREEN_SPACE_AA_SMAA, Viewport.SCREEN_SPACE_AA_DISABLED][a]; vp.use_taa = a == 3 and int(g("up")) != 2
	vp.mesh_lod_threshold = float(g("lodpx")); vp.anisotropic_filtering_level = [Viewport.ANISOTROPY_DISABLED, Viewport.ANISOTROPY_2X, Viewport.ANISOTROPY_4X, Viewport.ANISOTROPY_8X, Viewport.ANISOTROPY_16X][int(g("aniso"))]; vp.positional_shadow_atlas_size = [0, 0, 2048, 4096][int(g("shadows"))]; vp.use_debanding = a > 1
func quality() -> Dictionary: var r: Dictionary = Q[1].duplicate(); r.merge(s.g, true); r.probe_d = [40.0, 26.0, 9.0][clampi(int(r.probe), 0, 2)]; return r
## picture of a track: a second one, taken in the dark, for the late events
func pic(track: String, time: String) -> String:
	var t := track.trim_suffix("_r"); var p := "res://assets/ui/tr_%s_n.jpg" % t; return p if time in ["dusk", "night"] and ResourceLoader.exists(p) else "res://assets/ui/tr_%s.jpg" % t
func save() -> void:
	var f := FileAccess.open(SAVE, FileAccess.WRITE); if f: f.store_string(JSON.stringify({"v": 1, "s": s, "d": d}))
func _load() -> void:
	if not FileAccess.file_exists(SAVE): return
	var j = JSON.parse_string(FileAccess.get_file_as_string(SAVE))
	if j is Dictionary and j.has("s"): s.merge(j.s, true); d.merge(j.d, true)
	if int(d.get("xp", 0)) == 0 and int(d.get("races", 0)) > 0: d.xp = int(d.races) * 700 + stars_total() * 600      # drivers from before levels existed
func reset_progress() -> void: d = {"money": 6000, "xp": 0, "car": "kestrel", "cars": {"kestrel": {"up": [0, 0, 0, 0]}}, "stars": {}, "best": {}, "seen": true}; save()
func car_opts(id: String) -> Dictionary:
	var c: Dictionary = d.cars.get(id, {}); var L: Dictionary = CarLibrary.CARS[id]; var o := {"id": id, "up": c.get("up", [0, 0, 0, 0]), "paint": Color(c.paint) if c.has("paint") else L.paint, "finish": int(c.get("finish", L.finish)), "tune": c.get("tune", {}), "rims": Color(c.rims) if c.has("rims") else Color(0.62, 0.63, 0.65)}; return o
## driver level and the share of the way to the next one
func level() -> Array:
	var x := float(d.get("xp", 0)); var l := int(sqrt(x / 1200.0)); return [l + 1, clampf((x - 1200.0 * l * l) / (1200.0 * (2 * l + 1)), 0.0, 1.0)]
func stars_total() -> int:
	var n := 0
	for k in d.stars: n += int(d.stars[k])
	return n
## cars that cannot be bought: they appear once enough stars are collected. Gives back the new one, or ""
func secret() -> String:
	for id in CarLibrary.ORDER: if CarLibrary.CARS[id].has("secret") and not d.cars.has(id) and stars_total() >= int(CarLibrary.CARS[id].secret): return win(id)
	return ""
func win(id: String) -> String: d.cars[id] = {"up": [0, 0, 0, 0]}; save(); return id
func hidden(id: String) -> bool: return CarLibrary.CARS[id].has("secret") and not d.cars.has(id)
func _key(a: String, keys: Array, joy := [], ax := []) -> void:
	if not InputMap.has_action(a): InputMap.add_action(a, 0.15)
	for k in keys: var e := InputEventKey.new(); e.physical_keycode = k; InputMap.action_add_event(a, e)
	for b in joy: var e := InputEventJoypadButton.new(); e.button_index = b; InputMap.action_add_event(a, e)
	for x in ax: var e := InputEventJoypadMotion.new(); e.axis = x[0]; e.axis_value = x[1]; InputMap.action_add_event(a, e)
func _actions() -> void:
	_key("acc", [KEY_W, KEY_UP], [], [[JOY_AXIS_TRIGGER_RIGHT, 1.0]]); _key("brk", [KEY_S, KEY_DOWN], [], [[JOY_AXIS_TRIGGER_LEFT, 1.0]]); _key("left", [KEY_A, KEY_LEFT], [], [[JOY_AXIS_LEFT_X, -1.0]]); _key("right", [KEY_D, KEY_RIGHT], [], [[JOY_AXIS_LEFT_X, 1.0]])
	_key("drift", [KEY_SPACE], [JOY_BUTTON_X, JOY_BUTTON_RIGHT_SHOULDER]); _key("nitro", [KEY_SHIFT, KEY_N], [JOY_BUTTON_A]); _key("cam", [KEY_C], [JOY_BUTTON_Y]); _key("look", [KEY_B], [JOY_BUTTON_RIGHT_STICK]); _key("reset", [KEY_R], [JOY_BUTTON_BACK]); _key("gup", [KEY_E], [JOY_BUTTON_DPAD_UP]); _key("gdn", [KEY_Q], [JOY_BUTTON_DPAD_DOWN]); _key("pause", [KEY_ESCAPE], [JOY_BUTTON_START]); _key("photo", [KEY_P], [JOY_BUTTON_TOUCHPAD]); _key("horn", [KEY_H], [JOY_BUTTON_LEFT_STICK]); _key("mode", [KEY_M], [JOY_BUTTON_DPAD_RIGHT]); _key("lamps", [KEY_L], [JOY_BUTTON_DPAD_LEFT]); _key("beam", [KEY_K], [JOY_BUTTON_PADDLE1]); _key("hazard", [KEY_J], [JOY_BUTTON_PADDLE2]); _key("sig_l", [KEY_Z], [JOY_BUTTON_PADDLE3]); _key("sig_r", [KEY_X], [JOY_BUTTON_PADDLE4]); _key("cruise", [KEY_U], [JOY_BUTTON_MISC1]); _key("cr_up", [KEY_PAGEUP], []); _key("cr_dn", [KEY_PAGEDOWN], []); _key("height", [KEY_Y], []); _key("air", [KEY_I], []); _key("winch", [KEY_V], []); _key("wiper", [KEY_O], []); _key("lk_l", [], [], [[JOY_AXIS_RIGHT_X, -1.0]]); _key("lk_r", [], [], [[JOY_AXIS_RIGHT_X, 1.0]]); _key("lk_u", [], [], [[JOY_AXIS_RIGHT_Y, -1.0]]); _key("lk_d", [], [], [[JOY_AXIS_RIGHT_Y, 1.0]]); _key("rewind", [KEY_BACKSPACE, KEY_T], [JOY_BUTTON_LEFT_SHOULDER])
const REW := [3500, 6000, 9500, 16000, 26000]
func _career() -> void:
	var T := [["marina", "race", "golden", 0, 2], ["downtown", "race", "day", 0, 2], ["marina", "time", "day", 0, 2], ["oldtown", "elim", "golden", 0, 9], ["skybridge", "race", "golden", 0, 1],
		["downtown_r", "takedown", "dusk", 0, 9], ["tunnel", "race", "day", 0, 2], ["oldtown", "drift", "golden", 0, 9], ["marina_r", "race", "night", 0, 2], ["skybridge_r", "elim", "overcast", 1, 9],
		["grand", "race", "golden", 0, 1], ["downtown", "drift", "night", 1, 9], ["tunnel_r", "takedown", "dusk", 0, 9], ["oldtown_r", "race", "overcast", 1, 2], ["skybridge", "time", "dusk", 0, 2],
		["marina", "elim", "night", 1, 9], ["grand_r", "race", "dusk", 0, 1], ["downtown", "race", "night", 1, 3], ["oldtown", "takedown", "night", 1, 9], ["tunnel", "time", "night", 0, 2],
		["skybridge_r", "race", "night", 1, 2], ["downtown_r", "elim", "night", 0, 9], ["marina_r", "drift", "dusk", 1, 9], ["tunnel_r", "race", "overcast", 1, 3], ["grand", "race", "night", 1, 2]]
	var pools := [["kestrel", "vulcan", "toygar", "meltem"], ["vulcan", "sovereign", "toygar", "alabay", "kestrel", "meltem", "nocturne"], ["nocturne", "falcone", "toygar", "sovereign", "meltem", "vulcan"], ["falcone", "vesper", "nocturne", "basilisk"], ["vesper", "basilisk", "solaris", "akhal", "samum", "falcone"]]
	for i in T.size():
		var c := i / 5; var t: Array = T[i]; var len: float = Track.all()[t[0]].length; var e := {"id": "c%d" % i, "chapter": c, "track": t[0], "mode": t[1], "time": t[2], "wet": bool(t[3]), "laps": t[4], "opponents": 0 if t[1] in ["time", "drift"] else 7, "pool": pools[c], "skill": 0.18 + 0.032 * i, "ai_up": [c, c, 0, c], "traffic": [6, 10, 12, 14, 16][c] if t[1] != "drift" else 0, "reward": REW[c], "need": [0, 7, 16, 27, 40][c], "seed": i * 13 + 3}
		if t[1] == "time": e.limit = len * t[4] / (30.0 + c * 4.4); e.laps = t[4]
		if t[1] == "drift": e.limit = 90.0; e.target = 9000 + c * 3500
		if t[1] == "takedown": e.limit = 110.0; e.target = 3 + c
		career.append(e)
	_highlands(pools); _canyon(pools)
## name of the time of day of an event
static func hour(e: Dictionary) -> String: return "flow" if e.get("flow", false) else String(e.time)
## name of the weather of an event
static func sky(e: Dictionary) -> String: return "winter" if e.get("winter", false) else "storm" if e.get("storm", "") != "" else "change" if e.get("wx", false) else "rain" if e.get("wet", false) else ("damp" if e.get("damp", false) else "dry")
## the second half of the career: mountain, coast, forest and gravel.  weather: 0 dry, 1 damp, 2 rain
const PACE := {"lake": 37.0, "pinewood": 35.0, "coast": 42.0, "cliffs": 31.0, "serpentine": 29.0, "summit": 29.0, "dust": 32.0, "rally": 30.0, "highlands": 36.0, "swan": 38.0, "skyway": 44.0, "spiral": 32.0, "oldtrail": 24.0, "palerim": 27.0, "mine": 24.0}
func _highlands(pools: Array) -> void:
	var T := [["lake", "race", "day", 0], ["dust", "race", "golden", 0], ["pinewood", "race", "golden", 1], ["lake_r", "time", "day", 0], ["coast", "race", "day", 0],
		["serpentine", "race", "golden", 0], ["rally", "elim", "golden", 0], ["cliffs", "time", "golden", 0], ["lake", "race", "overcast", 2], ["pinewood_r", "takedown", "dusk", 0],
		["summit", "race", "golden", 1], ["serpentine", "drift", "day", 0], ["coast_r", "race", "dusk", 0], ["dust_r", "time", "overcast", 2], ["cliffs_r", "elim", "day", 1],
		["serpentine_r", "race", "night", 0], ["rally_r", "race", "overcast", 2], ["summit_r", "time", "dusk", 0], ["coast", "race", "night", 1], ["cliffs", "drift", "golden", 1],
		["highlands", "race", "golden", 0], ["cliffs", "race", "night", 2], ["summit", "elim", "dusk", 1], ["rally", "race", "night", 0], ["highlands_r", "race", "dusk", 1]]
	for i in T.size():
		var c := i / 5; var t: Array = T[i]; var len: float = Track.all()[t[0]].length; var solo: bool = t[1] in ["time", "drift"]; var e := {"id": "h%d" % i, "chapter": c, "track": t[0], "mode": t[1], "time": t[2], "wet": t[3] == 2, "damp": t[3] == 1, "laps": 1, "opponents": 0 if solo else 7, "pool": pools[c], "skill": 0.22 + 0.03 * i, "ai_up": [c, c, 0, c], "traffic": 0 if t[1] == "drift" else [3, 3, 4, 4, 5][c], "reward": int(REW[c] * (1.25 if len < 12000.0 else 1.6)), "need": [0, 8, 20, 34, 50][c], "seed": i * 17 + 5}
		if t[1] == "time": e.limit = len / (float(PACE[String(t[0]).trim_suffix("_r")]) * (0.80 + 0.045 * c))
		if t[1] == "drift": e.limit = 120.0; e.target = 11000 + c * 3500; e.laps = 9
		if t[1] == "takedown": e.limit = 130.0; e.target = 2 + c; e.laps = 9
		if t[1] == "elim": e.laps = 9; e.elim_every = 28.0
		if String(t[0]).begins_with("highlands"): e.flow = true; e.stage = len / float(PACE.highlands) / 2.5; e.wx = i == 24      # the longest road: evening falls on the way, and once the weather turns as well
		career.append(e)
## the third part: the canyon
func _canyon(pools: Array) -> void:
	var T := [["swan", "race", "day", 0], ["skyway", "race", "golden", 0], ["oldtrail", "race", "golden", 0], ["swan_r", "time", "day", 0], ["skyway_r", "elim", "day", 0],
		["palerim", "race", "golden", 0], ["swan", "drift", "golden", 0], ["skyway", "race", "dusk", 0], ["oldtrail", "time", "day", 0], ["spiral", "race", "day", 0],
		["skyway_r", "race", "overcast", 2], ["spiral_r", "time", "golden", 0], ["swan", "race", "night", 0], ["oldtrail_r", "race", "golden", 1], ["palerim", "elim", "day", 0],
		["spiral", "race", "dusk", 0], ["skyway", "takedown", "night", 0], ["swan_r", "race", "overcast", 1], ["palerim_r", "time", "golden", 0], ["skyway", "drift", "golden", 0],
		["spiral_r", "race", "night", 0], ["oldtrail", "race", "dusk", 0], ["palerim", "race", "overcast", 2], ["skyway", "race", "night", 1], ["spiral", "race", "golden", 0]]
	for i in T.size():
		var c := i / 5; var t: Array = T[i]; var len: float = Track.all()[t[0]].length; var solo: bool = t[1] in ["time", "drift"]; var e := {"id": "k%d" % i, "chapter": c, "track": t[0], "mode": t[1], "time": t[2], "wet": t[3] == 2, "damp": t[3] == 1, "laps": 1, "opponents": 0 if solo else (5 if String(t[0]).begins_with("oldtrail") else 7), "pool": pools[c], "skill": 0.24 + 0.03 * i, "ai_up": [c, c, 0, c], "traffic": 0 if t[1] == "drift" else [3, 3, 4, 4, 5][c], "reward": int(REW[c] * (1.35 if len < 14000.0 else 1.75)), "need": [0, 9, 22, 38, 56][c], "seed": i * 19 + 7}
		var pc: float = PACE[String(t[0]).trim_suffix("_r")]
		if t[1] == "time": e.limit = len / (pc * (0.80 + 0.045 * c))
		if t[1] == "drift": e.limit = 120.0; e.target = 11000 + c * 3500; e.laps = 9
		if t[1] == "takedown": e.limit = 130.0; e.target = 2 + c; e.laps = 9
		if t[1] == "elim": e.laps = 9; e.elim_every = 28.0
		if i == 24: e.flow = true; e.stage = len / pc / 2.5
		career.append(e)
## 0-3 stars for a finished event
func grade(e: Dictionary, r: Dictionary) -> int:
	match e.mode:
		"race", "elim": return 3 if r.place == 1 else (2 if r.place <= 3 else 1)
		"time": var x: float = r.time / float(e.limit); return 3 if x <= 1.0 else (2 if x <= 1.08 else (1 if x < 1.75 else 0))
		"drift": var x := float(r.score) / float(e.target); return 3 if x >= 1.0 else (2 if x >= 0.65 else (1 if x > 0.2 else 0))
		"takedown": var k := int(r.knock); return 3 if k >= int(e.target) else (2 if k >= int(e.target) - 1 else (1 if k > 0 else 0))
	return 0
