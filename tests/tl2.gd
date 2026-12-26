extends Node3D
# flat front and back views of the traffic cars, 200 px per metre
func _ready() -> void:
	RenderingServer.global_shader_parameter_set("night", 0.0); RenderingServer.global_shader_parameter_set("gi_rp", Vector4.ZERO)
	var e := WorldEnvironment.new(); e.environment = Environment.new(); e.environment.background_mode = Environment.BG_COLOR; e.environment.background_color = Color(0.3, 0.35, 0.5); e.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.environment.ambient_light_color = Color.WHITE; e.environment.ambient_light_energy = 1.0; add_child(e)
	var cam := Camera3D.new(); add_child(cam); cam.projection = Camera3D.PROJECTION_ORTHOGONAL; cam.size = 2.4; cam.current = true; cam.far = 60.0
	for t in Props.traffic_types():
		var c := Props.make_car(t, Color(0.5, 0.5, 0.5), false); add_child(c)
		for r in 2:
			cam.look_at_from_position(Vector3(0, 1.2, -20 if r == 0 else 20), Vector3(0, 1.2, 0))
			for k in 3: await get_tree().process_frame
			await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_jpg("/tmp/tl_%s_%d.jpg" % [t, r], 0.92)
		c.queue_free()
	get_tree().quit()
