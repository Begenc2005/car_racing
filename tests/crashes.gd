extends RefCounted
func go(main) -> void:
	var R = main.race; var n := {"wreck": 0, "knock": 0, "traffic": 0, "hits": 0}; var top := 0.0; var fly := 0; var th := {}; var up := 0
	for v in R.racers: v.wrecked.connect(func(): n.wreck += 1); v.hit.connect(func(s, _p, _o): if s > 3.0: n.hits += 1)
	var T := float(OS.get_environment("SEC") if OS.get_environment("SEC") != "" else "90"); var k := 0
	while k < T * 60.0:
		k += 1; await main.get_tree().process_frame
		for v in R.racers:
			if v.process_mode == Node.PROCESS_MODE_DISABLED: continue
			var y: float = v.global_position.y - R.track.at(R.info[v].f).y; if v.wreck_t > 0.0 and y > 1.2: fly += 1
			if v.wreck_t > 0.0: top = maxf(top, y)
			if v.global_basis.y.y < 0.3: up += 1
		for c in R.world.traffic.cars: if c.active and c.dead > 0.0 and not th.has([c, int(c.dead)]) : if not th.has(c) or th[c] > c.dead: n.traffic += 1
		for c in R.world.traffic.cars: th[c] = c.dead if c.active and c.dead > 0.0 else 1e9
	print("CRASH ", R.track.id, " ", n, " highest wreck ", snappedf(top, 0.1), " m, frames in the air ", fly, ", frames upside down ", up, " | ", R.racers.map(func(v): return int(R.info[v].prog * 3)))
