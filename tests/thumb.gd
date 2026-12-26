extends Node3D
func _ready() -> void:
	var cam := Camera3D.new(); add_child(cam); cam.current = true; var sr := Showroom.new(); add_child(sr); cam.environment = sr.env; get_viewport().msaa_3d = Viewport.MSAA_4X
	sr.show_car("kestrel", {"paint": Color.RED, "finish": 0, "rims": Color.GRAY}); sr.auto = false; sr.lvl = 1.0; sr.mir.visible = false; sr.car.visible = false
	for i in 12: await get_tree().process_frame; sr.camera(cam)
	for i in 10: await get_tree().process_frame; sr.lvl = 1.0
	for c in sr.get_children(): if c is VisualInstance3D and not (c is Light3D or c is ReflectionProbe): c.visible = false
	sr.env.glow_enabled = false
	for id in CarLibrary.ORDER:
		sr.show_car(id, {"paint": CarLibrary.CARS[id].paint, "finish": CarLibrary.CARS[id].finish, "rims": Color(0.62, 0.63, 0.65)}); if sr.busy: sr._swap()
		sr.lvl = 1.0; sr.mir.visible = false; sr.car.visible = true; sr.car.shadow_blob.visible = false; sr.yaw = PI + 0.85; sr.cyaw = sr.yaw; sr.pitch = 0.10; sr.cpitch = 0.10; sr.dist = 9.0; sr.cdist = 9.0
		for k in 2:
			sr.env.background_color = Color.BLACK if k == 0 else Color.WHITE
			for i in 3: await get_tree().process_frame; sr.lvl = 1.0; sr.camera(cam); cam.fov = 32.0
			for j in 9:
				cam.h_offset = (float(j % 3) - 1.0) * 0.0026; cam.v_offset = (float(j / 3) - 1.0) * 0.0026
				await get_tree().process_frame; sr.lvl = 1.0; sr.camera(cam); cam.fov = 32.0
				await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_png("/tmp/th_%s_%d_%d.png" % [id, k, j])
		print("thumb ", id)
	OS.kill(OS.get_process_id())
