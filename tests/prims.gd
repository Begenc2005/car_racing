extends RefCounted
## primitives and draw calls per content group at the current view
static func go(main: Node) -> void:
	var w = main.world; var g := {}
	for n in w.city.get_children(): if n is Node3D and not (n is StaticBody3D): g["city/" + n.name] = [n]
	for l in 5: g["fronts%d" % l] = w.fronts.lod[l].filter(func(m): return m.visible)
	var pg := {}
	for c in w.props.get_children():
		var k := String(c.name).get_slice("_", 0) if c is MultiMeshInstance3D else "parked"
		if not pg.has(k): pg[k] = []
		if c.visible: pg[k].append(c)
	for k in pg: g["props/" + k] = pg[k]
	g["traffic"] = [w.traffic]; g["racers"] = main.race.racers.map(func(r): return r.vis)
	var tree: SceneTree = main.get_tree(); tree.paused = true
	for i in 3: await tree.process_frame
	await RenderingServer.frame_post_draw
	var p0 := RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME); var d0 := RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME); var o := []
	for k in g:
		for n in g[k]: n.visible = false
		for i in 2: await tree.process_frame
		await RenderingServer.frame_post_draw
		o.append([p0 - RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME), d0 - RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), k])
		for n in g[k]: n.visible = true
	o.sort_custom(func(a, b): return a[0] > b[0]); print("TOTAL ", p0, " ", d0)
	for q in o: if q[0] > 3000 or q[1] > 6: print("  %8d %4d  %s" % q)
	tree.paused = false
