extends Node3D
## headless race simulation: every car driven by AI
var w: World; var r: Race; var t := 0.0; var us := 0; var nf := 0; var wrecks := 0; var evs := {}; var where := []; var hits := []; var resp := []; var lp := {}; var tele := []; var offt := {}; var offw := {}; var allt := 0.0; var drs := {}; var tw := 0; var vis := 0
func _ready():
	var tr0 := OS.get_environment("TRACK"); if OS.get_environment("EV") != "": tr0 = Game.career[int(OS.get_environment("EV"))].track
	var rg := "canyon" if Track.all()[tr0].get("region", "") == "canyon" else "land"; Land.KEY = rg; Land.DIR = "res://world/%s/" % rg
	w = (Canyon.new() if rg == "canyon" else Land.new()) if Track.all()[tr0].get("land", false) else World.new(); add_child(w); await w.load_all()
	var cam := ChaseCam.new(); add_child(cam); r = Race.new(); add_child(r)
	r.event.connect(func(k, d): if k == "respawn": resp.append([int(r.info[r.player].f), snappedf(r.info[r.player].off, 0.1), snappedf(r.auto_player.stuck if r.auto_player else 0.0, 0.1), snappedf(r.player.global_transform.basis.y.y, 0.1)]))
	r.event.connect(func(k, d): evs[k] = evs.get(k, 0) + 1; if k in ["lap", "eliminated"]: print("  ", k, " ", d))
	r.finished.connect(func(d): await get_tree().process_frame; print("OFFROAD s ", offt, " at ", offw, " share ", snappedf(offt.values().reduce(func(a, b): return a + b, 0.0) / maxf(allt, 1.0) * 100.0, 0.1), "%"); print("DRIFT s ", drs); print("FINISH ", d.place, " t=", snappedf(d.time, 0.1), " best=", snappedf(d.best, 0.1), " knock=", d.knock, " score=", d.score, " resp=", resp, " wrecks=", wrecks, " TELE=", tele.size(), " VIS=", vis, " ", tele, " at ", where, "\n   hits ", hits); for x in d.table: print("   ", x.name, " ", x.id, " ", snappedf(x.time, 0.1)); OS.kill(OS.get_process_id()))
	var cfg := {"mode": "race", "track": OS.get_environment("TRACK"), "laps": int(OS.get_environment("LAPS")) if OS.get_environment("LAPS") else 2, "opponents": 7, "car": {"id": OS.get_environment("CAR") if OS.get_environment("CAR") else "vesper", "up": [0, 0, 0, 0]}, "pool": ["vesper", "falcone", "basilisk", "nocturne", "sovereign", "vulcan", "kestrel"], "skill": 0.6, "traffic": int(OS.get_environment("TRAF")) if OS.get_environment("TRAF") else 14, "time": "day", "intro": 0.1}
	if OS.get_environment("EV") != "": var e: Dictionary = Game.career[int(OS.get_environment("EV"))]; cfg = e.duplicate(); var c: int = e.chapter; cfg.car = {"id": ["kestrel", "vulcan", "nocturne", "falcone", "vesper"][c], "up": [c, c, c, c]}; cfg.intro = 0.1; print("EVENT ", e.id, " ", e.mode, " ", e.track, " ", e.time, " limit ", e.get("limit", 0), " target ", e.get("target", 0)); r.finished.connect(func(d): print("GRADE ", Game.grade(e, d)))
	if OS.get_environment("PHYS"): Engine.physics_ticks_per_second = int(OS.get_environment("PHYS"))
	r.setup(w, cfg, cam)
	r.auto_player = AIDriver.new(r.player, r.track, float(OS.get_environment("PSK")) if OS.get_environment("PSK") else 0.75, 3)
	for v in r.racers: v.wrecked.connect(func(): wrecks += 1; where.append(int(r.info[v].f)))
	for v in r.racers: v.hit.connect(func(s, p, o): if s > 12.0: hits.append([int(r.info[v].f), int(s), String(o.name).left(10) if o else "-"]))
func _physics_process(dt):
	if r == null or r.player == null: return
	for v in r.racers:
		var fq := float(r.info[v].f); var la := absf(r.track.lateral(v.global_position, fq)); allt += dt
		if la > r.track.w[int(fq) % r.track.n] + 1.2 and t > 4.0: var nm := str(v.spec.name); offt[nm] = offt.get(nm, 0.0) + dt; var wk := int(r.info[v].f) / 10 * 10; offw[wk] = offw.get(wk, 0.0) + dt
		if lp.has(v) and v.global_position.distance_to(lp[v]) > 5.0 + v.linear_velocity.length() * dt * 2.0 and t > 4.0: tele.append(int(r.info[v].f)); vis += int(v != r.player and r._seen(lp[v])); tw += 1 if r.ai.any(func(d): return d.v == v and d.stuck > 0.0) else 0
		lp[v] = v.global_position
		if v.drift: drs[str(v.spec.name)] = snappedf(drs.get(str(v.spec.name), 0.0) + dt, 0.01)
	t += dt; nf += 1; us += int(Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1e6)
	if nf % 1200 == 0 and OS.get_environment("VERB"):
		var s := ""
		for v in r.racers: s += "%d%s " % [int(v.speed * 3.6), "!" if v.wreck_t > 0 else ""]
		print("%.0f phys %.2fms  %s prog %s" % [t, us / float(nf) / 1000.0, s, r.racers.map(func(v): return int(r.info[v].prog))])
	if t > (330.0 if OS.get_environment("TMAX") == "" else float(OS.get_environment("TMAX"))): print("TIMEOUT ", evs, resp); print("HITS ", hits); print("OFFW ", offw); print("WHERE ", where); OS.kill(OS.get_process_id())
