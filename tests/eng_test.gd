extends SceneTree
const M := preload("res://scripts/car/engine_mix.gd")
func _init(): go.call_deferred()
func go():
	for id in OS.get_cmdline_user_args():
		var m = M.new(); var p := AudioStreamPlayer.new(); root.add_child(p); await process_frame; p.stream = m.setup(id); p.play(); m.dorec = true; m.t_rpm = 1500; m.start(p.get_stream_playback())
		var t0 := Time.get_ticks_msec(); var T := 0.0; var us := 0
		while T < 9.0:
			T = (Time.get_ticks_msec() - t0) / 1000.0
			# gear run: up, shift, up, lift
			var x := fposmod(T, 3.0) / 3.0
			if T < 6.0: m.t_rpm = lerpf(3000, 7600, x); m.t_load = 1.0; m.t_cut = 1.0 if x < 0.03 else 0.0
			else: m.t_rpm = lerpf(7600, 1500, x); m.t_load = 0.0
			await process_frame
		var t1 := Time.get_ticks_usec(); for i in 172: m._block()
		print(id, " rec ", m.rec.size() / m.sr, " s; cost of 1 s of sound: ", (Time.get_ticks_usec() - t1) / 1000.0, " ms; skips ", p.get_stream_playback().get_skips())
		var f := FileAccess.open("/tmp/mix_%s.raw" % id, FileAccess.WRITE); f.store_buffer(m.rec.to_byte_array()); f.close(); m.stop(); p.stop(); p.queue_free()
	quit()
