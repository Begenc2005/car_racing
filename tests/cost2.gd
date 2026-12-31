extends RefCounted
func ms(main, n := 3) -> int:
	for i in 3: await main.get_tree().process_frame
	var t := Time.get_ticks_msec()
	for i in n: await main.get_tree().process_frame
	return int((Time.get_ticks_msec() - t) / float(n))
func go(main) -> void:
	main.get_tree().paused = true; var w = main.world; var f = w.flora; var RS := RenderingServer; var vp: Viewport = main.get_viewport()
	for i in 6: await main.get_tree().process_frame
	print("TOOK base ", await ms(main), " prims ", RS.get_rendering_info(RS.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME))
	var sun: Array = w.find_children("*", "DirectionalLight3D", true, false); var T := {
		"far trees": func(on): for n in f.far: n.visible = on,
		"blades": func(on): f.gi[0].visible = on,
		"cards near": func(on): f.gi[1].visible = on,
		"cards far": func(on): f.gi[2].visible = on,
		"cells": func(on): for k in f.cells: for g in f.cells[k].g: RS.instance_set_visible(g[1], on),
		"cliffs": func(on): w.cliffs.visible = on,
		"ground": func(on): w.ter.visible = on,
		"shadow": func(on): for l in sun: l.shadow_enabled = on,
		"cars": func(on): for r in main.race.racers: r.visible = on,
		"mirror": func(on): main.mirror.vp.render_target_update_mode = (SubViewport.UPDATE_ALWAYS if on else SubViewport.UPDATE_DISABLED) if "vp" in main.mirror else 0,
		"ssao": func(on): w.env.env.ssao_enabled = on,
		"glow": func(on): w.env.env.glow_enabled = on,
		"mblur": func(on): main.mb.enabled = on,
		"half res": func(on): vp.scaling_3d_scale = 0.5 if on else 0.25,
		"fsr2>fsr1": func(on): vp.scaling_3d_mode = Viewport.SCALING_3D_MODE_FSR2 if on else Viewport.SCALING_3D_MODE_FSR}
	for k in T:
		if OS.get_environment("SKIP").contains(k): continue
		T[k].call(false); var a := await ms(main); print("TOOK without %-12s %6d ms  prims %d" % [k, a, RS.get_rendering_info(RS.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)]); T[k].call(true)
	print("TOOK base ", await ms(main)); main.get_tree().paused = false
