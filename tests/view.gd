extends Node3D
## VIEW="id,yaw,pitch,dist,fov[,ty];..."  quick looks in the garage -> /tmp/v_<n>.jpg
func _ready() -> void:
	var cam := Camera3D.new(); add_child(cam); cam.current = true; var sr := Showroom.new(); add_child(sr); cam.environment = sr.env; get_viewport().msaa_3d = Viewport.MSAA_4X
	var n := 0; sr.bind()
	if OS.get_environment("VFAR") != "": CarVisual.far_d = float(OS.get_environment("VFAR"))
	for q in OS.get_environment("VIEW").split(";", false):
		var p := q.split(","); var id: String = p[0]; var c: Dictionary = CarLibrary.CARS[id]
		sr.show_car(id, {"paint": Color(OS.get_environment("VPAINT")) if OS.get_environment("VPAINT") != "" else c.paint, "finish": c.finish, "rims": Color(0.62, 0.63, 0.65)}); if sr.busy: sr._swap()
		sr.auto = false; sr.lvl = 1.0; if OS.get_environment("MUD") != "": sr.car.set_mud(float(OS.get_environment("MUD")))
		var br := OS.get_environment("BRAKE") != ""; sr.car.set_lights(OS.get_environment("HEAD") != "", 1.0 if br else 0.0, false, 0)
		if OS.get_environment("OMEGA") != "": var om := float(OS.get_environment("OMEGA")); var ht := float(OS.get_environment("HEAT")) if OS.get_environment("HEAT") != "" else 60.0; sr.car.heat = [ht, ht, ht, ht]; sr.car.animate(0.016, 0.0, [om, om, om, om], [0.0, 0.0, 0.0, 0.0])
		for i in (14 if n == 0 else 5): await get_tree().process_frame; sr.lvl = 1.0; sr.camera(cam)
		var y := deg_to_rad(float(p[1])); var pi := deg_to_rad(float(p[2])); var d := float(p[3]); var t := Vector3(0, float(p[5]) if p.size() > 5 else 0.62, float(p[6]) if p.size() > 6 else 0.0)
		cam.global_position = t + Vector3(sin(y) * cos(pi), sin(pi), -cos(y) * cos(pi)) * d; cam.look_at(t); cam.fov = float(p[4]); cam.h_offset = 0; cam.v_offset = 0
		for i in 2: await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_jpg("/tmp/v_%d.jpg" % n, 0.92); print("VIEW ", n); n += 1
	OS.kill(OS.get_process_id())
