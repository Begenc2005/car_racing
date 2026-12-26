extends RefCounted
static func ms(main, n := 7) -> float:
	var vr: RID = main.get_viewport().get_viewport_rid(); RenderingServer.viewport_set_measure_render_time(vr, true); var a := []
	for i in n + 2:
		await main.get_tree().process_frame; await RenderingServer.frame_post_draw
		if i >= 2: a.append(RenderingServer.viewport_get_measured_render_time_gpu(vr))
	a.sort(); return a[1]
static func go(main) -> void:
	main.get_tree().paused = true; var w = main.world; var P = w.props
	var T := {"grass": [w.grass], "tufts": P.get_children().filter(func(c): return String(c.name).begins_with("tuft")), "woods": P.get_children().filter(func(c): return String(c.name).contains("_woods")), "keepface": P.get_children().filter(func(c): return c.name == "keepface"), "racers": main.race.racers.map(func(r): return r.vis), "forest0": P.forest[0], "forest1": P.forest[1], "water": [w.water]}
	print("COST base ", snappedf(await ms(main), 1.0))
	for k in T:
		for n in T[k]: n.visible = false
		var a: float = await ms(main)
		for n in T[k]: n.visible = true
		var b: float = await ms(main); print("COST %-10s off %.0f on %.0f  diff %.0f" % [k, a, b, b - a])
	main.mb.enabled = false; var a2: float = await ms(main); main.mb.enabled = true; var b2: float = await ms(main); print("COST mblur off %.0f on %.0f" % [a2, b2]); main.get_tree().paused = false
