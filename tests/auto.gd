extends Node
## Scripted walkthrough for tests: MR_TEST="menu;shot:a;screen:career;..." 
var main
var _t0 := 0
func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS; await get_tree().process_frame; await _run(OS.get_environment("MR_TEST"))
	if OS.get_environment("MR_LIVE") == "": OS.kill(OS.get_process_id())
	while true:
		if FileAccess.file_exists("/tmp/mr_cmd"):
			var t := FileAccess.get_file_as_string("/tmp/mr_cmd").strip_edges(); DirAccess.remove_absolute("/tmp/mr_cmd"); await _run(t); print("READY")
		await get_tree().process_frame
func _run(cmds: String) -> void:
	for c in cmds.split(";"):
		var k := c.get_slice(":", 0).strip_edges(); var v := c.substr(c.find(":") + 1) if c.contains(":") else ""
		match k:
			"menu": Game.d.seen = true; main.to_menu(); await get_tree().create_timer(0.6).timeout; while main.busy: await get_tree().process_frame
			"splash": main._menu_scene(); main.ui.open("splash", [], false)
			"open": main.ui.open(v); main.on_screen(v)
			"event": main.ui.open("event", [Game.career[int(v)]])
			"lang": Loc.lang = v
			"resh":      # read shaders again from disk while the game runs
				for inc in DirAccess.get_files_at("res://shaders"): if inc.ends_with(".gdshaderinc"): var li: ShaderInclude = load("res://shaders/" + inc); li.code = FileAccess.get_file_as_string("res://shaders/" + inc)
				for q in v.split("+"): var sh: Shader = load("res://shaders/%s.gdshader" % q); sh.code = ""; sh.code = FileAccess.get_file_as_string("res://shaders/%s.gdshader" % q)
			"pg": Game.s.g[v.split("=")[0]] = float(v.split("=")[1]) if "." in v else int(v.split("=")[1]); main.apply_quality()
			"runs": var gs := GDScript.new(); gs.source_code = FileAccess.get_file_as_string(v); var er := gs.reload(); print("runs ", er); if er == OK: await gs.new().go(main)
			"t0": _t0 = Time.get_ticks_msec()
			"t1": print("TOOK ", (Time.get_ticks_msec() - _t0) / 1000.0)
			"type":
				for ch in v: var ke := InputEventKey.new(); ke.physical_keycode = OS.find_keycode_from_string(ch); ke.pressed = true; Input.parse_input_event(ke); await get_tree().process_frame; await get_tree().process_frame
			"tab": main.ui.set(v.split("=")[0], v.split("=")[1]); main.ui.rebuild(true)
			"set": Game.s[v.split("=")[0]] = v.split("=")[1].to_float(); main.apply_quality(); main.apply_input()
			"preset": Game.set_preset(int(v)); main.apply_quality()
			"car": Game.d.car = v.get_slice(",", 0); Game.d.cars[Game.d.car] = {"up": [2, 1, 3, 0]} if not v.contains(",") else {"up": [2, 1, 3, 0], "paint": v.get_slice(",", 1)}
			"race": main.start_race(Game.career[int(v)]); await get_tree().create_timer(2.5).timeout; while main.busy: await get_tree().process_frame
			"quick": main.start_race(main.ui._quick_cfg()); await get_tree().create_timer(2.5).timeout; while main.busy: await get_tree().process_frame
			"free": main.free_drive(); await get_tree().create_timer(2.5).timeout; while main.busy: await get_tree().process_frame
			"qk": main.ui.qk[v.split("=")[0]] = int(v.split("=")[1])
			"trk":
				var q := v.split(","); get_viewport().disable_3d = true; if main.world.get("traffic") != null and "rng" in main.world.traffic: main.world.traffic.rng.seed = 5
				main.start_race({"mode": "race", "track": q[0], "time": q[1], "wet": q.size() > 2 and q[2] == "1", "opponents": int(q[3]) if q.size() > 3 else 3, "traffic": int(q[4]) if q.size() > 4 else 6, "laps": 1, "reward": 0}); await get_tree().process_frame; while main.busy: await get_tree().process_frame
				get_viewport().disable_3d = false; print("sim ready")
			"put": var pr: Race = main.race; var pf := float(v) * pr.track.n; for r2 in pr.racers: pr.info[r2].f = fposmod(pf - pr.racers.find(r2) * 4.0, pr.track.n); r2.place(pr.track.xf(pr.info[r2].f, 1.2 * (pr.racers.find(r2) % 2 * 2 - 1), 0.1))
			"putr":   # player at the fraction, the rivals in front of him: fraction, gap in track points
				var q := v.split_floats(","); var pr: Race = main.race; var pf := q[0] * pr.track.n
				for r2 in pr.racers: var ri := pr.racers.find(r2); pr.info[r2].f = fposmod(pf + (0.0 if r2 == pr.player else (ri + 0.6) * q[1]), pr.track.n); r2.place(pr.track.xf(pr.info[r2].f, 1.7 * (ri % 2 * 2 - 1), 0.1)); if q.size() > 2: r2.linear_velocity = pr.track.d_at(pr.info[r2].f) * q[2]; pr.info[r2].lap = 0
				for d2 in pr.ai: d2.f = pr.info[d2.v].f; d2.stuck = 0.0; d2.nt = maxf(d2.nt, q[3] if q.size() > 3 else 0.0)
				if pr.auto_player: pr.auto_player.f = pr.info[pr.player].f; pr.auto_player.nt = q[3] if q.size() > 3 else 0.0
				pr.t_race = q[0] * pr.track.length / 52.0; main.cam.snap(); main.mb.reset = true
			"eye", "eg":
				var q := v.split_floats(",")
				if k == "eg": q[1] += main.world.height(q[0], q[2]); q[4] += main.world.height(q[3], q[5])
				get_tree().paused = true; main.hud.visible = false; main.set_process(false); main.cam.process_mode = Node.PROCESS_MODE_DISABLED; main.cam.global_position = Vector3(q[0], q[1], q[2]); main.cam.look_at(Vector3(q[3], q[4], q[5])); main.cam.fov = q[6] if q.size() > 6 else 60.0; main.cam.h_offset = 0.0; main._nodof(); main.world.process_mode = Node.PROCESS_MODE_ALWAYS; main.world.follow = main.cam; for i in 40: (main.world.flora.tick(main.cam.global_position, 0.1) if main.region == "land" else null)
				if main.region == "land": main.world.cliffs.tick(main.cam.global_position, true)
			"mute": Game.s.v_music = 0.0; Snd.volumes()
			"hud": main.hud.visible = v == "1"
			"cut": main.cam.end_special(); main.cam.process_mode = Node.PROCESS_MODE_PAUSABLE; main.ui.close(); main.hud.visible = true; main.mb.reset = true
			"orb":      # film shot round the driving car: yaw,pitch,dist,fov at the start, the same at the end, frames
				var q := v.split_floats(","); var pl: Vehicle = main.race.player; main.hud.visible = false; main.cam.special = "photo"; main.mb.reset = true; var yw: float = pl.global_rotation.y; var N := int(q[8])
				for i in N:
					var u := i / float(maxi(N - 1, 1)); u = lerpf(u, smoothstep(0.0, 1.0, u), 0.6); yw = lerp_angle(yw, pl.global_rotation.y, 1.0 if i == 0 else 0.084); main.cam.orbit = Vector2(yw + lerpf(q[0], q[4], u), lerpf(q[1], q[5], u)); main.cam.orbit_d = lerpf(q[2], q[6], u); main.cam.fov = (lerpf(q[3], q[7], u) - 4.6) / 0.9; await _step(i)
			"fly":      # free flight: eye x,h,z to x,h,z looking at x,h,z to x,h,z (h above the ground), fov, frames
				var q := v.split_floats(","); var W = main.world; var A := Vector3(q[0], q[1] + W.height(q[0], q[2]), q[2]); var B := Vector3(q[3], q[4] + W.height(q[3], q[5]), q[5]); var C := Vector3(q[6], q[7] + W.height(q[6], q[8]), q[8]); var D := Vector3(q[9], q[10] + W.height(q[9], q[11]), q[11]); var N := int(q[13])
				get_tree().paused = true; main.hud.visible = false; main.set_process(false); main.cam.process_mode = Node.PROCESS_MODE_DISABLED; main.cam.h_offset = 0.0; main._nodof(); main.mb.strength = 0.0; W.process_mode = Node.PROCESS_MODE_ALWAYS; W.follow = main.cam; main.cam.fov = q[12]; main.cam.global_position = A; main.cam.look_at(C)
				if main.region == "land": W.cliffs.tick(A, true)
				for i in 8: await get_tree().process_frame
				print("MARK a ", Engine.get_frames_drawn())
				for i in N: var u := smoothstep(-0.12, 1.12, i / float(maxi(N - 1, 1))); main.cam.global_position = A.lerp(B, u); main.cam.look_at(C.lerp(D, u)); await _step(i)
				print("MARK b ", Engine.get_frames_drawn())
			"go": main.race.start_now()
			"rc":      # any race: key=value pairs
				var cf := {"mode": "race", "track": "lake", "time": "day", "wet": false, "opponents": 3, "traffic": 0, "laps": 1, "reward": 0}
				for q in v.split(","):
					var kv := q.split("="); var val: Variant = kv[1]
					if kv[1].is_valid_int(): val = int(kv[1])
					elif kv[1].is_valid_float(): val = float(kv[1])
					cf[kv[0]] = val
				get_viewport().disable_3d = true; main.start_race(cf); await get_tree().process_frame
				while main.busy: await get_tree().process_frame
				get_viewport().disable_3d = false; print("sim ready")
			"act":     # press a key for one tick
				var pl9: Vehicle = main.race.player; var was9 := pl9.ai; pl9.ai = false
				Input.action_press(v); var ev := InputEventAction.new(); ev.action = v; ev.pressed = true; Input.parse_input_event(ev); for i in 4: await get_tree().process_frame
				Input.action_release(v); pl9.ai = was9
			"say": print("SAY ", v)
			"until":      # until an expression is true, at most N frames
				var x := Expression.new(); x.parse(v.get_slice("|", 0), ["race", "main", "ui"]); var k9 := 0
				while k9 < int(v.get_slice("|", 1)) and not x.execute([main.race, main, main.ui], main): k9 += 1; await get_tree().process_frame
				print("UNTIL ", v.get_slice("|", 0), " after ", k9)
			"pf0": Prof.on = true; Prof.d = {}
			"pf1":
				var z := []
				for q in Prof.d: z.append([Prof.d[q] / 1000, q])
				z.sort_custom(func(a, b): return a[0] > b[0]); print("PROF ms ", z.slice(0, 16))
			"st":
				print("ms ", Time.get_ticks_msec())
				var P: Vehicle = main.race.player; print("ST t %.1f k %.0f dm %s front %.2f lamps %d high %s haz %s sig %d hgt %.3f psi %d cruise %.1f launch %.1f lc %.1f winch %s dmg %.2f %s %s | lvl %.2f rain %.2f tod %s ek %.2f ghost %s %.2f F %d y %.1f" % [main.race.t_race, P.speed * 3.6, P.dm, P._front, P.lamps, P.high, P.hazard, P.sig, P.hgt, P.psi, P.cruise * 3.6, P.launch, P.lc_t, P.winch != Vector3.INF, P.dmg_eng, P.dmg_t, P.dmg_s.map(func(q): return snappedf(q, 0.01)), main.world.env.lvl, main.climate.rain if is_instance_valid(main.climate) else -1.0, main.world.env.cur, main.climate.ek if is_instance_valid(main.climate) else 1.0, main.race.ghost.live if main.race.ghost else false, main.race.ghost.delta if main.race.ghost else 0.0, main.race.rec.F.size(), P.global_position.y])
			"auto": var r: Race = main.race; r.auto_player = AIDriver.new(r.player, r.track, float(v) if v != "" else 0.7, 3); r.player.ai = true; r.auto_player.f = r.info[r.player].f
			"sim": await _sim(float(v))
			"wait": await get_tree().create_timer(float(v), true, false, true).timeout
			"frames": for i in int(v): await _step(i)
			"seed": seed(int(v))
			"call": main.call(v)
			"cam": main.cam.mode = int(v); main.cam.snap()
			"finish": main.race._finish()
			"info":
				if main.race == null: print("no race, ui ", main.ui.name_); continue
				var P: Vehicle = main.race.player; print("t ", snappedf(main.race.t_race, 0.1), " speed ", snappedf(P.speed * 3.6, 1), " place ", main.race.place_of(P), " lap ", main.race.info[P].lap, " prog ", int(main.race.info[P].f), " wreck ", P.wreck_t, " ui ", main.ui.name_, " mode ", main.mode)
			"eval":
				var x := Expression.new(); if x.parse(v, ["cam", "env", "RS", "race", "world", "Game", "ui", "rp"]) != OK: print("parse ", x.get_error_text())
				else: print("= ", x.execute([main.cam, main.world.env, RenderingServer, main.race, main.world, Game, main.ui, main.rp], main))
			"dbgdof": var A = main.attrs; print("far ", A.dof_blur_far_enabled, " ", A.dof_blur_far_distance, " ", A.dof_blur_far_transition, " near ", A.dof_blur_near_enabled, " ", A.dof_blur_near_distance, " ", A.dof_blur_near_transition, " amt ", A.dof_blur_amount, " mb ", main.mb.strength, " ", main.mb.enabled, " camd ", main.cam.global_position.distance_to(main.mcar.global_position) if main.mcar else 0)
			"hits": print("hits ", load("res://tests/hits.gd").on(main))
			"bk": var b9: Node = load("res://tests/bk.gd").new(); b9.main = main; b9.process_priority = 1000; b9.process_mode = Node.PROCESS_MODE_ALWAYS; main.add_child(b9)
			"fly9": var f9: Node = load("res://tests/fly.gd").new(); f9.main = main; main.add_child(f9); f9.start()
			"roadprof": var q8 := v.split(","); await load("res://tests/prof.gd").go(main, q8[0], int(q8[1]) if q8.size() > 1 else -1, int(q8[2]) if q8.size() > 2 else -1)
			"tr9": var t9: Node = load("res://tests/tr.gd").new(); t9.main = main; t9.f0 = float(v.split(",")[0]); t9.f1 = float(v.split(",")[1]); main.add_child(t9)
			"noproc": main.set_process(v != "1")
			"mem": print("MEM ", OS.get_static_memory_usage() / 1048576, " objs ", Performance.get_monitor(Performance.OBJECT_COUNT), " res ", Performance.get_monitor(Performance.OBJECT_RESOURCE_COUNT), " nodes ", Performance.get_monitor(Performance.OBJECT_NODE_COUNT), " orph ", Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
			"prof":
				var R: Race = main.race; var res := {}; Engine.max_fps = 0
				var tests := {"all": [], "hud": [main.hud], "fx": R.fxs, "audio": [], "race": [R], "world": [main.world], "traffic": [main.world.traffic], "props": [main.world.props], "vehicles": [], "main": [main], "cam": [main.cam], "ui": [main.ui]}
				for v2 in R.racers: tests.vehicles.append(v2); for ch in v2.get_children(): if ch is CarAudio: tests.audio.append(ch)
				for k2 in tests:
					for n in tests[k2]: n.set_process(false)
					if k2 == "hud": main.hud.visible = false
					var t0 := Time.get_ticks_usec(); var acc := 0.0; var n2 := 0
					while Time.get_ticks_usec() - t0 < 2500000: await get_tree().process_frame; acc += Performance.get_monitor(Performance.TIME_PROCESS); n2 += 1
					res[k2] = snappedf(acc / n2 * 1000.0, 0.001)
					for n in tests[k2]: n.set_process(true)
					if k2 == "hud": main.hud.visible = true
				print("PROF ", res)
			"mark": print("MARK ", v, " ", Engine.get_frames_drawn())
			"still": Kit.still = v == "1"
			"ph": # orbit yaw,pitch,dist,fov,blur
				var q := v.split_floats(","); main.get_tree().paused = true; main.hud.visible = false; main.cam.process_mode = Node.PROCESS_MODE_ALWAYS; main.cam.special = "photo"; main.cam.orbit = Vector2(main.race.player.global_rotation.y + q[0], q[1]); main.cam.orbit_d = q[2]; main.ph.fov = q[3]; main.ph.blur = q[4]; main.ui.close(); main.ui.name_ = "photo"; for i in 3: await get_tree().process_frame
			"key": Input.action_press(v)
			"keyup": Input.action_release(v)
			"vram": load("res://tests/vram.gd").go(main)
			"ck": var q := v.split(","); print(load("res://tests/ck.gd").go(main, q[0], float(q[1]), float(q[2]), float(q[3]), float(q[4]))); for i in 3: await get_tree().process_frame
			"cost": await load("res://tests/cost.gd").go(main)
			"prims": await load("res://tests/prims.gd").go(main)
			"lineup": load("res://tests/lineup.gd").go(main, int(v)); for i in 3: await get_tree().process_frame
			"traf": var q2 := v.split(","); load("res://tests/lineup.gd").traf(main, int(q2[0]), q2.slice(1)); for i in 3: await get_tree().process_frame
			"lc": var q := v.split_floats(","); load("res://tests/lineup.gd").cam(main, int(q[0]), q[1], q[2], q[3], q[4]); for i in 3: await get_tree().process_frame
			"unph": main.cam.process_mode = Node.PROCESS_MODE_PAUSABLE; main.cam.end_special(); main.ui.name_ = ""; main.hud.visible = true; get_tree().paused = false
			"mshot": main.shot = int(v.split(",")[0]); main.shot_t = float(v.split(",")[1]); for i in 3: await get_tree().process_frame
			"spot": OS.set_environment("SPOT", v); main._menu_scene(); for i in 3: await get_tree().process_frame
			"look": # x,y,z,lx,ly,lz free camera
				var q := v.split_floats(","); main.mode = "x"; main.cam.v = null; main.cam.look_at_from_position(Vector3(q[0], q[1], q[2]), Vector3(q[3], q[4], q[5])); main.cam.fov = 62; main._nodof(); main.world.follow = main.cam; for i in 3: await get_tree().process_frame
			"rs":
				for q in v.split(","): var p := "res://shaders/" + q + (".gdshader" if not q.ends_with("inc") else "." + "gdshaderinc"); p = p.replace("inc.gdshaderinc", ".gdshaderinc"); var sh = load(p); sh.code = FileAccess.get_file_as_string(p)
				for i in 3: await get_tree().process_frame
			"sm": load("res://tests/sm.gd").go(main)
			"tv": # track index, side, eye height, look index, look side, look height
				var q := v.split_floats(","); var T = main.race.track; main.mode = "x"; main.cam.v = null; main.hud.visible = false; main.cam.look_at_from_position(T.xf(q[0], q[1], q[2]).origin, T.xf(q[3], q[4], q[5]).origin); main.cam.fov = 62; main._nodof(); main.mb.strength = 0.0; main.world.follow = main.cam; for i in 3: await get_tree().process_frame
			"tex": # name -> live texture on tree materials
				for mi in main.world.props.forest[0] + main.world.props.forest[1]:
					for q in [["tex", "leaves"], ["ntex", "leaves_d"]]: var im := Image.load_from_file("/home/claude/game/assets/tex/" + q[1] + ".png"); im.generate_mipmaps(); mi.material_override.set_shader_parameter(q[0], ImageTexture.create_from_image(im))
					break
			"mesh":
				for l in 2: for mi in main.world.props.forest[l]: var nm := String(mi.name).get_slice("_", 0); mi.multimesh.mesh = ResourceLoader.load("res://world/props/%s_%d.res" % [nm, l], "", ResourceLoader.CACHE_MODE_REPLACE)
			"nitro": main.race.player.nitro = 1.0; main.race.player.nitro_on = int(v)
			"ev": main.race.event.emit(v, {"name": "M. Volkov", "level": 2, "kind": "near", "pts": 150, "s": 5.0, "n": 2})
			"shot":
				await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_jpg("/tmp/ui_%s.jpg" % v, 0.9); print("SHOT ", v, " prims ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME), " draws ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), " vram ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED) / 1048576)
## one filmed frame; in a rehearsal (PRE=30) only every 30th one is really drawn
func _step(i: int) -> void:
	var n := int(OS.get_environment("PRE")); if n > 0: _blind((i + 1) % n != 0)
	await get_tree().process_frame
	if n > 0: _blind(false)
func _blind(on: bool) -> void:
	get_viewport().disable_3d = on; if main.get("mirror") == null: return
	main.mirror.process_mode = Node.PROCESS_MODE_DISABLED if on else Node.PROCESS_MODE_ALWAYS
	if on: main.mirror._off()
## advance the game without drawing the 3D view
func _sim(t: float) -> void:
	var vp := get_viewport(); if DisplayServer.get_name() != "headless": _blind(true)
	var a := Engine.get_physics_frames(); while Engine.get_physics_frames() - a < int(t * 120.0): await get_tree().process_frame
	print("sim ", t, " mem ", OS.get_static_memory_usage() / 1048576, " objs ", Performance.get_monitor(Performance.OBJECT_COUNT), " nodes ", Performance.get_monitor(Performance.OBJECT_NODE_COUNT), " res ", Performance.get_monitor(Performance.OBJECT_RESOURCE_COUNT), " orphans ", Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)); _blind(false); await get_tree().process_frame; await get_tree().process_frame

