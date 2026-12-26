extends Node
## Audio buses, room acoustics, one-shot sounds with variations, music playlist.
var mus: AudioStreamPlayer; var list: Array = []; var idx := -1; var pool: Array[AudioStreamPlayer] = []; var pool3: Array[AudioStreamPlayer3D] = []; var cache := {}; var duck := 0.0; var mood := ""; var last := {}; signal track(title: String, by: String)
const PD := "Punch Deck"; const AP := "Alex-Productions"
const INFO := {"race1": ["Shockwave Drift", AP], "race2": ["Phonk Execution", AP], "race3": ["Racing", AP], "race4": ["Acceleration", "FSM Team"], "race5": ["Fury", AP], "race6": ["Redline", PD], "race7": ["Ultra Lag", AP], "race8": ["No Chance", "Rexlambo"], "race9": ["Metaphonk", AP], "race10": ["Kinetic", PD], "race11": ["Fight", AP], "race12": ["Phxntxm", "Mehul Choudhary"], "race13": ["Bass Technology", AP], "race14": ["Carbon Fiber", PD], "race15": ["Incident", "Rexlambo"], "race16": ["Cyberpunk Renaissance", PD], "menu": ["Night Drive", AP], "menu2": ["Digital World", AP], "menu3": ["Reality", "ASHUTOSH"]}
## families of one-shots: how many recordings there are, and what the public source build (without the licensed recordings) plays instead
const FAM := {"crash_h": [6, "sfx/crash1.wav"], "crash_m": [8, "sfx/crash3.wav"], "glass": [4, "sfx/glass.wav"], "hit_metal": [8, "sfx/crash4.wav"], "hit_soft": [4, "sfx/crash4.wav"], "debris": [6, ""], "pop": [12, "engine/pop1.wav"], "burble": [4, ""], "bang": [4, "engine/pop3.wav"], "bov": [6, "engine/bov.wav"], "shift": [5, "sfx/gear.wav"], "bump": [6, ""], "pass": [3, ""], "passwet": [3, ""], "splash": [5, ""], "thunder": [5, "sfx/thunder.wav"]}
const ALT := {"hover": "hover", "click": "click", "back": "click", "sel": "click", "buy": "buy", "count": "count", "go": "go", "pickup": "pickup", "lap": "whoosh", "whoosh": "whoosh", "takedown": "boom", "result": "boom", "wipe": "whoosh", "nitro1": "nitro", "nitro2": "nitro", "nitro3": "nitro", "elim": "boom", "slow": "whoosh"}
const LOOP := {"sq_light": "sfx/skid.wav", "sq_hard": "sfx/skid.wav", "sq_drift": "sfx/skid.wav", "gravel": "sfx/road.wav", "roll_fast": "sfx/road.wav", "roll_slow": "sfx/road.wav", "roll_rough": "sfx/road.wav", "roll_wet": "sfx/road.wav", "scrape_a": "sfx/scrape.wav", "scrape_b": "sfx/scrape.wav", "wind": "sfx/wind.wav", "cabin": "sfx/wind.wav", "jet": "sfx/jet.wav"}
func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for b in ["Music", "World", "Engine", "SFX", "UI"]: AudioServer.add_bus(); var i := AudioServer.bus_count - 1; AudioServer.set_bus_name(i, b); AudioServer.set_bus_send(i, "World" if b in ["Engine", "SFX"] else "Master")
	var cp := AudioEffectCompressor.new(); cp.threshold = -8.0; cp.ratio = 3.0; cp.attack_us = 900.0; cp.release_ms = 160.0; AudioServer.add_bus_effect(0, cp); var li := AudioEffectHardLimiter.new(); li.ceiling_db = -0.6; AudioServer.add_bus_effect(0, li)
	var w := bus("World"); var dl := AudioEffectDelay.new(); dl.dry = 1.0; dl.tap1_active = true; dl.tap1_delay_ms = 62.0; dl.tap1_level_db = -60.0; dl.tap1_pan = -0.55; dl.tap2_active = true; dl.tap2_delay_ms = 97.0; dl.tap2_level_db = -60.0; dl.tap2_pan = 0.55; dl.feedback_active = false; AudioServer.add_bus_effect(w, dl)
	var rv := AudioEffectReverb.new(); rv.room_size = 0.35; rv.wet = 0.0; rv.dry = 1.0; rv.damping = 0.6; rv.hipass = 0.12; rv.predelay_msec = 24.0; AudioServer.add_bus_effect(w, rv)
	var e := bus("Engine"); var lp := AudioEffectLowPassFilter.new(); lp.cutoff_hz = 20000; lp.db = AudioEffectFilter.FILTER_12DB; AudioServer.add_bus_effect(e, lp); var eq := AudioEffectEQ6.new(); AudioServer.add_bus_effect(e, eq)
	var sp := AudioEffectLowPassFilter.new(); sp.cutoff_hz = 20000; AudioServer.add_bus_effect(bus("SFX"), sp)
	var sc := AudioEffectCompressor.new(); sc.sidechain = "World"; sc.threshold = -22.0; sc.ratio = 1.7; sc.attack_us = 20000.0; sc.release_ms = 400.0; AudioServer.add_bus_effect(bus("Music"), sc)
	var ml := AudioEffectLowPassFilter.new(); ml.cutoff_hz = 20000.0; AudioServer.add_bus_effect(bus("Music"), ml)
	mus = AudioStreamPlayer.new(); mus.bus = "Music"; add_child(mus); mus.finished.connect(_next)
	for i in 20: var p := AudioStreamPlayer.new(); add_child(p); pool.append(p)
	for i in 14: var p := AudioStreamPlayer3D.new(); p.unit_size = 9.0; p.max_distance = 260.0; p.attenuation_filter_cutoff_hz = 6500.0; p.process_mode = Node.PROCESS_MODE_PAUSABLE; add_child(p); pool3.append(p)
	volumes()
func bus(n: String) -> int: return AudioServer.get_bus_index(n)
func volumes() -> void:
	AudioServer.set_bus_volume_db(0, linear_to_db(maxf(Game.s.v_master, 0.0001)))
	for a in [["Music", Game.s.v_music], ["Engine", Game.s.v_engine], ["SFX", Game.s.v_sfx], ["UI", Game.s.v_sfx]]: AudioServer.set_bus_volume_db(bus(a[0]), linear_to_db(maxf(a[1], 0.0001)))
## the music sinks behind the menu when the game is paused, and during slow motion
func _process(dt: float) -> void:
	var ml: AudioEffectLowPassFilter = AudioServer.get_bus_effect(bus("Music"), 1); var t := 420.0 if get_tree().paused else (900.0 if Engine.time_scale < 0.7 else 20000.0); if absf(ml.cutoff_hz - t) > 1.0: ml.cutoff_hz = lerpf(ml.cutoff_hz, t, 1.0 - exp(-minf(dt, 0.05) / maxf(Engine.time_scale, 0.1) * 7.0))
## acoustics round the listener: walls left / right (0..1), how closed the place is overhead (0..1), inside a cabin (0..1)
var a_l := 0.0; var a_r := 0.0; var a_top := 0.0
func room(l: float, r: float, top: float, dt: float) -> void:
	var k := 1.0 - exp(-dt * 5.0); a_l = lerpf(a_l, l, k); a_r = lerpf(a_r, r, k); a_top = lerpf(a_top, top, k); var w := bus("World"); var dl: AudioEffectDelay = AudioServer.get_bus_effect(w, 0); var rv: AudioEffectReverb = AudioServer.get_bus_effect(w, 1)
	dl.tap1_level_db = linear_to_db(0.0008 + 0.17 * a_l + 0.10 * a_top); dl.tap2_level_db = linear_to_db(0.0008 + 0.17 * a_r + 0.10 * a_top)
	rv.wet = 0.02 + 0.055 * (a_l + a_r) + 0.24 * a_top; rv.room_size = 0.28 + 0.12 * (a_l + a_r) + 0.34 * a_top; rv.damping = 0.62 - 0.25 * a_top
func has(p: String) -> bool: return ResourceLoader.exists("res://assets/audio/" + p)
func st(p: String) -> AudioStream:
	if not cache.has(p): Prof.mark("load " + p); cache[p] = load("res://assets/audio/" + p) if has(p) else null
	return cache[p]
## read every short effect from disk before the race, so the first crash never waits for the drive
func warm() -> void:
	for f in FAM: for i in FAM[f][0]: st("pro/%s/%s%d.%s" % ["amb" if f == "thunder" else "fx", f, i, "ogg" if f == "thunder" else "wav"])
	for n in ALT: st("pro/ui/" + n + ".wav")
	for n in ["slam", "groan", "ignite", "start"]: st("pro/fx/" + n + ".wav")
func loop(p: String) -> AudioStream:
	var a: AudioStreamWAV = st(p).duplicate(); a.loop_mode = AudioStreamWAV.LOOP_FORWARD; a.loop_begin = 0; a.loop_end = int(a.get_length() * a.mix_rate + 0.5); return a
func fxloop(n: String) -> AudioStream: return loop("pro/fx/" + n + ".wav" if has("pro/fx/" + n + ".wav") else LOOP[n])
func ui(n: String, vol := 0.0, pitch := 1.0) -> void:
	if has("pro/ui/" + n + ".wav"): play("pro/ui/" + n + ".wav", vol, pitch, "UI")
	else: play("sfx/" + String(ALT.get(n, n)) + ".wav", vol, pitch, "UI")
func play(p: String, vol := 0.0, pitch := 1.0, b := "SFX", from := 0.0) -> AudioStreamPlayer:
	var s := st(p); if s == null: return null
	for x in pool: if not x.playing: x.stream = s; x.bus = b; x.volume_db = vol; x.pitch_scale = pitch; x.play(from); return x
	return null
## one of the recordings of a family, never the same one twice in a row
func pick(f: String) -> String:
	var q: Array = FAM[f]; var d := "amb" if f == "thunder" else "fx"; var x := "ogg" if f == "thunder" else "wav"
	if not has("pro/%s/%s0.%s" % [d, f, x]): return q[1]
	var i := randi() % int(q[0]); if i == int(last.get(f, -1)): i = (i + 1) % int(q[0])
	last[f] = i; return "pro/%s/%s%d.%s" % [d, f, i, x]
func any(f: String, vol := 0.0, pitch := 1.0, b := "SFX", from := 0.0) -> AudioStreamPlayer: var p := pick(f); return play(p, vol, pitch, b, from) if p != "" else null
func at(f: String, pos: Vector3, vol := 0.0, pitch := 1.0) -> AudioStreamPlayer3D:
	var p := pick(f) if FAM.has(f) else "pro/fx/" + f + ".wav"; var s := st(p) if p != "" else null
	if s == null: return null
	for x in pool3: if not x.playing: x.stream = s; x.bus = "SFX"; x.volume_db = vol; x.pitch_scale = pitch; x.global_position = pos; x.play(); return x
	return null
## a collision, layered by how hard it is (relative speed in m/s): body blow, sheet metal, glass, parts falling
func crash(s: float, kind := "car", pos = null) -> void:
	var v := linear_to_db(clampf(s / 15.0, 0.06, 1.0)); var pt := randf_range(0.92, 1.1); var go := func(f: String, vol: float, p: float): if pos == null: any(f, vol, p) else: at(f, pos, vol + 5.0, p)
	if s < 3.2: go.call("hit_soft" if randf() < 0.4 else "hit_metal", v + 1.0, pt * 1.05); return
	if s < 11.0: go.call("crash_m", v + 1.5, pt); go.call("bump", v, 0.9)
	else: go.call("crash_h", v + 1.0, pt); go.call("crash_m", v - 3.0, pt * 0.9)
	if s > 8.0 or (kind == "glass"): go.call("glass", v - 4.0, pt)
	if s > 6.5: go.call("debris", v - 7.0, pt)
func music(m: String) -> void:
	if mood == m: return
	mood = m; list = ["menu", "menu2", "menu3"] if m == "menu" else INFO.keys().filter(func(k): return k.begins_with("race")); list.shuffle() if m != "menu" else null; idx = -1; var tw := create_tween(); tw.tween_property(mus, "volume_db", -40.0, 0.5); tw.tween_callback(_next); tw.tween_property(mus, "volume_db", 0.0, 0.6)
func _next() -> void: idx = (idx + 1) % list.size(); mus.stream = load("res://assets/audio/music/" + list[idx] + ".ogg"); mus.play(); track.emit(INFO[list[idx]][0], INFO[list[idx]][1])
