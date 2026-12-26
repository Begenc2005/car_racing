extends Node3D
## records what a race sounds like: fixed frame step, the sound is mixed in step with the frames (--write-movie)
var w: World; var r: Race; var t := 0.0; var au: CarAudio; var L := []; var am: Ambience; var hud
func _ready():
	get_viewport().disable_3d = true
	w = World.new(); add_child(w); await w.load_all(); Game.s.v_music = 0.0; Game.s.v_master = 0.9; Game.s.v_engine = 0.85; Game.s.v_sfx = 0.9; Snd.volumes(); Snd.warm()
	var cam := ChaseCam.new(); add_child(cam); cam.current = true; r = Race.new(); add_child(r); var tr := OS.get_environment("TRACK"); var wet := OS.get_environment("WET") != ""
	var cfg := {"mode": "race", "track": tr if tr else "downtown", "time": "day", "wet": wet, "laps": 1, "opponents": int(OS.get_environment("OPP")) if OS.get_environment("OPP") else 3, "traffic": 14, "car": {"id": OS.get_environment("CAR") if OS.get_environment("CAR") else "vesper", "up": [0, 0, 0, 0]}, "intro": 0.2, "seed": 3}
	r.setup(w, cfg, cam); r.auto_player = AIDriver.new(r.player, r.track, 0.8, 3); r.player.ai = false; r.player.vis.visible = true
	au = CarAudio.new(); au.setup(r.player, true); au.wet = 1.0 if wet else 0.0; am = Ambience.new(); add_child(am); am.setup(w); am.menu = false; am.wet = wet
	for v in r.racers: if v != r.player: CarAudio.new().setup(v, false)
	r.event.connect(_ev)
	au.view = int(OS.get_environment("VIEW")) if OS.get_environment("VIEW") else 0
	print("READY ", Engine.get_process_frames())
var S := []
func _ev(k, d):
	if k == "hit":
		if d.s > 1.2: Snd.crash(d.s)
		if d.s < 7.0: au.scr = 1.0
	if k == "wreck": Snd.crash(26.0, "glass")
	if k != "score": L.append([snappedf(t, 0.01), k, d.get("s", 0)])
func _process(dt):
	if r == null or r.player == null: return
	t += dt; var v := r.player
	if Engine.get_process_frames() % 120 == 0:
		var o := ""; for i in AudioServer.bus_count: o += "%s %.0f  " % [AudioServer.get_bus_name(i), AudioServer.get_bus_peak_volume_left_db(i, 0)]
		print(snappedf(t, 0.1), " ", o, " vol ", snappedf(au.mix.vol, 0.01), " rp ", int(au.mix.rp), " skips ", au.out.get_stream_playback().get_skips(), " send ", AudioServer.get_bus_send(3), " ", AudioServer.get_bus_volume_db(3), " ", AudioServer.get_bus_volume_db(0))
	if Engine.get_process_frames() % 6 == 0: S.append([snappedf(t, 0.01), int(v.speed * 3.6), int(v.rpm), v.gear, snappedf(v.eng_load, 0.01), v.locked, v.ign_cut, snappedf(maxf(maxf(v.slip[0], v.slip[1]), maxf(v.slip[2], v.slip[3])), 0.01), snappedf(maxf(maxf(v.slip_long[0], v.slip_long[1]), maxf(v.slip_long[2], v.slip_long[3])), 0.01), snappedf(maxf(absf(v.vcomp[0]), absf(v.vcomp[2])), 0.01), v.drift, snappedf(v.draft, 0.01)])
	if t > float(OS.get_environment("DUR") if OS.get_environment("DUR") else "30"):
		var f := FileAccess.open("/tmp/snd_log.txt", FileAccess.WRITE); for a in S: f.store_line(str(a))
		f.store_line(str(L)); f.close(); print("EVENTS ", L); get_tree().quit()
