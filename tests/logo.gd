extends Node
func _ready():
	var vp := SubViewport.new(); vp.size = Vector2i(2400, 640); vp.transparent_bg = true; vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS; add_child(vp)
	var l = Wid.Logo.new(); l.sz = 300; l.t = 9.0; l.position = Vector2(60, 60); l.size = Vector2(2300, 560); vp.add_child(l)
	for i in 6: await get_tree().process_frame
	await RenderingServer.frame_post_draw; vp.get_texture().get_image().save_png("/tmp/logo.png"); OS.kill(OS.get_process_id())
