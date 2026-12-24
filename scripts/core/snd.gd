extends Node
## Audio buses, UI sounds, music playlist.
var mus: AudioStreamPlayer; var list: Array = []; var idx := -1; var pool: Array[AudioStreamPlayer] = []; var cache := {}; var duck := 0.0; var mood := ""; signal track(title: String, by: String)
const PD := "Punch Deck"; const AP := "Alex-Productions"
const INFO := {"menu": ["Neon Drive", PD], "menu2": ["Feel The Pulse", PD], "menu3": ["The Sound Consumes", PD], "race1": ["Redline", PD], "race2": ["Kinetic", PD], "race3": ["Carbon Fiber", PD], "race4": ["Cyberpunk Renaissance", PD], "race5": ["Brazilian Street Fight", PD], "race6": ["Neon Underworld", PD], "race7": ["Flash Point", PD], "race8": ["Code Switch", PD], "race9": ["Stardust", AP], "race10": ["DRIVE", AP]}
func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for b in ["Music", "Engine", "SFX", "UI"]: AudioServer.add_bus(); var i := AudioServer.bus_count - 1; AudioServer.set_bus_name(i, b); AudioServer.set_bus_send(i, "Master")
	var cp := AudioEffectCompressor.new(); cp.threshold = -10.0; cp.ratio = 4.0; AudioServer.add_bus_effect(0, cp); var li := AudioEffectHardLimiter.new(); AudioServer.add_bus_effect(0, li)
	var lp := AudioEffectLowPassFilter.new(); lp.cutoff_hz = 20000; AudioServer.add_bus_effect(AudioServer.get_bus_index("Engine"), lp); var rv := AudioEffectReverb.new(); rv.room_size = 0.35; rv.wet = 0.0; rv.dry = 1.0; rv.damping = 0.6; AudioServer.add_bus_effect(AudioServer.get_bus_index("Engine"), rv)
	mus = AudioStreamPlayer.new(); mus.bus = "Music"; add_child(mus); mus.finished.connect(_next)
	for i in 16: var p := AudioStreamPlayer.new(); add_child(p); pool.append(p)
	volumes()
func volumes() -> void:
	AudioServer.set_bus_volume_db(0, linear_to_db(maxf(Game.s.v_master, 0.0001)))
	for a in [["Music", Game.s.v_music], ["Engine", Game.s.v_engine], ["SFX", Game.s.v_sfx], ["UI", Game.s.v_sfx]]: AudioServer.set_bus_volume_db(AudioServer.get_bus_index(a[0]), linear_to_db(maxf(a[1], 0.0001)))
func st(p: String) -> AudioStream:
	if not cache.has(p): Prof.mark("load " + p); cache[p] = load("res://assets/audio/" + p)
	return cache[p]
## read every short effect from disk before the race, so the first crash never waits for the drive
func warm() -> void:
	for n in ["boom", "crash1", "crash2", "crash3", "crash4", "glass", "nitro", "pickup", "count", "go", "whoosh", "scrape", "horn", "thunder"]: if ResourceLoader.exists("res://assets/audio/sfx/" + n + ".wav"): st("sfx/" + n + ".wav")
	for i in 6: st("engine/pop%d.wav" % i)
func loop(p: String) -> AudioStream:
	var a: AudioStreamWAV = st(p).duplicate(); a.loop_mode = AudioStreamWAV.LOOP_FORWARD; a.loop_begin = 0; a.loop_end = int(a.get_length() * a.mix_rate); return a
func ui(n: String, vol := 0.0, pitch := 1.0) -> void: play("sfx/" + n + ".wav", vol, pitch, "UI")
func play(p: String, vol := 0.0, pitch := 1.0, bus := "SFX") -> void:
	for x in pool: if not x.playing: x.stream = st(p); x.bus = bus; x.volume_db = vol; x.pitch_scale = pitch; x.play(); return
func music(m: String) -> void:
	if mood == m: return
	mood = m; list = ["menu", "menu2", "menu3"] if m == "menu" else ["race1", "race2", "race3", "race4", "race5", "race6", "race7", "race8", "race9", "race10"]; list.shuffle() if m != "menu" else null; idx = -1; var tw := create_tween(); tw.tween_property(mus, "volume_db", -40.0, 0.5); tw.tween_callback(_next); tw.tween_property(mus, "volume_db", 0.0, 0.6)
func _next() -> void: idx = (idx + 1) % list.size(); mus.stream = load("res://assets/audio/music/" + list[idx] + ".ogg"); mus.play(); track.emit(INFO[list[idx]][0], INFO[list[idx]][1])
