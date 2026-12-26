extends Node3D
# every traffic car after dark: front and back
func _ready() -> void:
	RenderingServer.global_shader_parameter_set("night", 1.0); RenderingServer.global_shader_parameter_set("gi_rp", Vector4.ZERO)
	var e := WorldEnvironment.new(); e.environment = Environment.new(); e.environment.background_mode = Environment.BG_COLOR; e.environment.background_color = Color(0.03, 0.035, 0.05); e.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.environment.ambient_light_color = Color.WHITE; e.environment.ambient_light_energy = 0.12; e.environment.tonemap_mode = Environment.TONE_MAPPER_AGX; add_child(e)
	var L := DirectionalLight3D.new(); L.light_energy = 0.15; L.rotation_degrees = Vector3(-50, 20, 0); add_child(L)
	var cam := Camera3D.new(); add_child(cam); cam.fov = 40; cam.current = true; cam.look_at_from_position(Vector3(0, 22, 44), Vector3(0, 0, 4)); var i := 0
	for t in Props.traffic_types():
		for r in 2:
			var c := Props.make_car(t, Color(0.35, 0.36, 0.38), false); c.position = Vector3((i % 6 - 2.5) * 6.4, 0, (i / 6) * 7.0 - 14.0); c.rotation.y = 0.35 + (PI if r else 0.0); add_child(c); Props.car_par(c, "st", Vector4(0, 0, 2.0, 0)); i += 1; LampGlow.make(c, Vector3(Props.LAMPS[t][0], Props.LAMPS[t][1], -Props.tmeta[t].size[1] * 0.5 + 0.08), Vector3(Props.LAMPS[t][4], Props.LAMPS[t][5], Props.tmeta[t].size[1] * 0.5)).power(1.0, 1.0)
	for k in 6: await get_tree().process_frame
	await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_jpg("/tmp/c.jpg", 0.92); get_tree().quit()
