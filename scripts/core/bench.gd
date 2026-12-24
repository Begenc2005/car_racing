class_name Bench
extends Node
## Self test: when a file called bench.flag sits next to the program, an AI car drives the listed runs, the frame rate is written to bench.txt and the program closes.
var main; var dir := ""; var out := []; var trc := []
func _pipes() -> Array:
	var a := []
	for k in [RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_CANVAS, RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_MESH, RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_SURFACE, RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_DRAW, RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_SPECIALIZATION]: a.append(RenderingServer.get_rendering_info(k))
	return a
static func wanted() -> String:
	if OS.get_environment("MR_BENCH") != "": return OS.get_environment("MR_BENCH")
	if not OS.has_feature("template"): return ""
	var d := OS.get_executable_path().get_base_dir(); if not FileAccess.file_exists(d.path_join("bench.flag")): return ""
	if FileAccess.get_file_as_string(d.path_join("bench.flag")).strip_edges().begins_with("["): return d
	clean(d); return ""
## an empty flag means the tests are over: take the self test's own files away again
static func clean(d: String) -> void:
	var rx := RegEx.create_from_string("^(bench_\\d+_\\d+\\.jpg|bench\\.txt|bench_trace\\.txt|bench\\.flag)$")
	for n in DirAccess.get_files_at(d): if rx.search(n): DirAccess.remove_absolute(d.path_join(n))
func log_(s: String) -> void: out.append(s); print(s); var f := FileAccess.open(dir.path_join("bench.txt"), FileAccess.WRITE); f.store_string("\n".join(out)); f.close()
func run(m, d: String) -> void:
	main = m; dir = d; var t0 := Time.get_ticks_msec(); var J = JSON.parse_string(FileAccess.get_file_as_string(d.path_join("bench.flag"))); DirAccess.remove_absolute(d.path_join("bench.flag")); if not J is Array: J = [{}]
	var keep: Dictionary = Game.s.duplicate(true); var kd: Dictionary = Game.d.duplicate(true); Game.s.v_master = 0.0; Snd.volumes(); Game.s.vsync = 0; Game.s.fps = 0; Game.apply_window(); log_("%s | %s | %s | window %s | menu after %.1f s" % [Game.gpu, OS.get_processor_name(), OS.get_version(), DisplayServer.window_get_size(), Time.get_ticks_msec() * 0.001])
	for i in J.size():
		var r: Dictionary = J[i]; Game.set_preset(int(r.get("preset", 0))); for k in r.get("g", {}): Game.s.g[k] = r.g[k]
		Game.s.dyn = int(r.get("dyn", 0)); main.apply_quality(); for k in r.get("qk", {}): main.ui.qk[k] = int(r.qk[k])
		Game.d.car = r.get("car", "kestrel"); var t1 := Time.get_ticks_msec(); main.start_race(main.ui._quick_cfg()); await get_tree().create_timer(2.0).timeout; while main.busy: await get_tree().process_frame
		var lt := Time.get_ticks_msec() - t1; var R: Race = main.race; R.start_now(); while R.state != Race.S.RUN: await get_tree().process_frame
		R.auto_player = AIDriver.new(R.player, R.track, 0.75, 3); R.player.ai = true; R.auto_player.f = R.info[R.player].f; await get_tree().create_timer(3.0).timeout
		var vr := get_viewport().get_viewport_rid(); RenderingServer.viewport_set_measure_render_time(vr, true); var fr := PackedFloat32Array(); var gpu := 0.0; var cpu := 0.0; var phy := 0.0; var pr := 0.0; var dr := 0.0; var t := 0.0; var secs := float(r.get("secs", 20.0)); var last := Time.get_ticks_usec(); var sh := 0
		var sec := {}; var pc := _pipes(); trc.append("== " + str(r.get("name", i))); Prof.on = true; Prof.d = {}; Prof.ev = []
		while t < secs:
			await get_tree().process_frame; var now := Time.get_ticks_usec(); var dt := (now - last) * 1e-6; last = now; t += dt
			var pd := Prof.d; Prof.d = {}; var ev := Prof.ev; Prof.ev = []; for q in pd: sec[q] = float(sec.get(q, 0.0)) + pd[q] * 0.001
			var p2 := _pipes()
			if dt > 0.05:
				var ks := pd.keys(); ks.sort_custom(func(x, y): return pd[x] > pd[y]); var sl := ""; for q in ks.slice(0, 5): sl += " %s=%.1f" % [q, pd[q] * 0.001]
				trc.append("%.2f dt=%.0f gpu=%.0f rcpu=%.1f pipes=%s |%s | %s" % [t, dt * 1000.0, RenderingServer.viewport_get_measured_render_time_gpu(vr), RenderingServer.viewport_get_measured_render_time_cpu(vr) + RenderingServer.get_frame_setup_time_cpu(), str([p2[0] - pc[0], p2[1] - pc[1], p2[2] - pc[2], p2[3] - pc[3], p2[4] - pc[4]]), sl, ", ".join(ev)])
			pc = p2; fr.append(dt); gpu += RenderingServer.viewport_get_measured_render_time_gpu(vr); cpu += RenderingServer.viewport_get_measured_render_time_cpu(vr) + RenderingServer.get_frame_setup_time_cpu() + Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0; phy += Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0; pr += RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME); dr += RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
			if t > secs * (sh + 1) / 3.5 and sh < 3: sh += 1; await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_jpg(dir.path_join("bench_%d_%d.jpg" % [i, sh]), 0.9); last = Time.get_ticks_usec()
		var n := fr.size(); var srt := fr.duplicate(); srt.sort(); var lo := 0.0; var k := maxi(n / 100, 1); for q in k: lo += srt[n - 1 - q]
		var mi := OS.get_memory_info(); log_("   free %d MB, available %d MB of %d MB" % [mi.free / 1048576, mi.available / 1048576, mi.physical / 1048576]); log_("%s: load %d ms, %.1f fps, 1%% low %.1f, gpu %.1f ms, cpu %.1f ms, physics %.1f ms, %dk tris, %d draws, vram %d MB, mem %d MB, scale %d%%" % [r.get("name", str(i)), lt, n / t, k / lo, gpu / n, cpu / n, phy / n, int(pr / n / 1000.0), int(dr / n), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED) / 1048576, OS.get_static_memory_usage() / 1048576, int(get_viewport().scaling_3d_scale * 100)])
		var sl2 := ""; for q in sec: sl2 += " %s=%.2f" % [q, sec[q] / n]
		trc.append("avg per frame:" + sl2); var tf := FileAccess.open(dir.path_join("bench_trace.txt"), FileAccess.WRITE); tf.store_string("\n".join(trc)); tf.close(); Prof.on = false
		main.to_menu(); await get_tree().create_timer(0.6).timeout; while main.busy: await get_tree().process_frame
	Game.s = keep; Game.d = kd; Game.save(); log_("done %.0f s" % ((Time.get_ticks_msec() - t0) * 0.001)); await get_tree().process_frame; get_tree().quit()
