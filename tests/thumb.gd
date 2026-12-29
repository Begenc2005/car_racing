extends Node3D
## small pictures of the cars for the garage strip: every car on black and on white, nine jittered frames each -> tools/mkthumb.py
func _ready() -> void:
	var cam := Camera3D.new(); add_child(cam); cam.current = true; cam.cull_mask = 2; var sr := Showroom.new(); add_child(sr); cam.environment = sr.env; get_viewport().msaa_3d = Viewport.MSAA_4X
	sr.bind(); sr.set_process(false)
	for i in 6: await get_tree().process_frame
	for c in sr.get_children(): if c is VisualInstance3D and not c is Light3D: c.visible = false
	sr.env.glow_enabled = false; sr.env.background_mode = Environment.BG_COLOR
	for id in (OS.get_environment("IDS").split(",") if OS.get_environment("IDS") != "" else PackedStringArray(CarLibrary.ORDER)):
		var car := CarVisual.new(); car.setup(id, {"paint": CarLibrary.CARS[id].paint, "finish": CarLibrary.CARS[id].finish, "rims": Color(0.62, 0.63, 0.65)}); add_child(car); car.animate(0.0, -0.30, [0.0, 0.0, 0.0, 0.0], [0.0, 0.0, 0.0, 0.0]); car.set_lights(true, 0.0, false, 0); car.shadow_blob.visible = false
		var tall: float = car.meta.size[2]; var t := Vector3(0, 0.62 if tall < 1.6 else tall * 0.44, 0); var y := PI + 0.85
		cam.global_position = t + Vector3(sin(y) * cos(0.10), sin(0.10), cos(y) * cos(0.10)) * 9.0; cam.look_at(t); cam.fov = 32.0
		for k in 2:
			sr.env.background_color = Color.BLACK if k == 0 else Color.WHITE
			for i in 3: await get_tree().process_frame
			for j in 9:
				cam.h_offset = (float(j % 3) - 1.0) * 0.0026; cam.v_offset = (float(j / 3) - 1.0) * 0.0026
				await get_tree().process_frame; await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_png("/tmp/th_%s_%d_%d.png" % [id, k, j])
		car.queue_free(); print("thumb ", id)
	OS.kill(OS.get_process_id())
