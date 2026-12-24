extends Node3D
func _ready():
	var t := Time.get_ticks_msec()
	var c: Node3D = load("res://world/city.scn").instantiate(); add_child(c); WorldMats.apply_city(c); print("load ", Time.get_ticks_msec() - t)
	if OS.get_environment("LOD") != "1":
		for n in c.get_node("arch1").get_children(): n.visibility_range_begin = 230.0
		for n in c.get_node("glass1").get_children(): n.visibility_range_begin = 230.0
		for n in c.get_node("arch0").get_children(): n.visibility_range_end = 230.0
		for n in c.get_node("glass0").get_children(): n.visibility_range_end = 230.0
	var w := MeshInstance3D.new(); var pm := PlaneMesh.new(); pm.size = Vector2(9000, 9000); w.mesh = pm; w.material_override = WorldMats.m.water; w.position.y = 0.3; w.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(w)
	if ResourceLoader.exists("res://scripts/world/props.gd"): var p = load("res://scripts/world/props.gd").new(); add_child(p); p.build(c)
	var e := SkyEnv.new(); add_child(e)
	var cam := Camera3D.new(); add_child(cam); cam.fov = 62; cam.far = 4000; cam.near = 0.15
	var shots: Array = JSON.parse_string(OS.get_environment("SHOTS")); var k := 0
	for s in shots:
		e.apply(s[0], s[1]); cam.look_at_from_position(Vector3(s[2], s[3], s[4]), Vector3(s[5], s[6], s[7]))
		for f in 3: await get_tree().process_frame
		get_viewport().get_texture().get_image().save_jpg("/tmp/city_%d.jpg" % k, 0.88); print("shot ", k, " ", Time.get_ticks_msec() - t, " prims ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME), " draws ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)); k += 1
	OS.kill(OS.get_process_id())
