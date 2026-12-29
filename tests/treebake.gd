extends Node3D
const SP := [["land/spruce_0", "tS", 17.6], ["land/spruceb_0", "tS", 15.0], ["props/linden_0", "tH", 18.2], ["props/acer_0", "tG", 19.4], ["props/treeC_0", "tC", 28.0], ["land/cypress_0", "tS", 11.4], ["props/palm_0", "palm", 14.0], ["props/pine_0", "tF", 13.6]]
func _ready() -> void:
	var out := [Image.create_empty(2048, 1024, false, Image.FORMAT_RGBA8), Image.create_empty(2048, 1024, false, Image.FORMAT_RGBA8)]
	for i in SP.size():
		var s: Array = SP[i]
		for v in 2:
			for p in 2:
				var vp := SubViewport.new(); vp.size = Vector2i(1024, 2048); vp.transparent_bg = true; vp.own_world_3d = true; vp.msaa_3d = Viewport.MSAA_4X; vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS; add_child(vp)
				var e := Environment.new(); e.background_mode = Environment.BG_CLEAR_COLOR; e.tonemap_mode = Environment.TONE_MAPPER_LINEAR; var c := Camera3D.new(); c.environment = e; c.projection = Camera3D.PROJECTION_ORTHOGONAL; c.size = s[2]; c.keep_aspect = Camera3D.KEEP_HEIGHT; c.position = Vector3(0, s[2] * 0.5, 40); vp.add_child(c)
				var m := MeshInstance3D.new(); m.mesh = load("res://world/%s.res" % s[0]); m.rotation.y = v * 1.7 + 0.3; var sm := ShaderMaterial.new(); sm.shader = load("res://shaders/bake_tree.gdshader"); sm.set_shader_parameter("tex", load("res://assets/tex/%s.png" % s[1])); sm.set_shader_parameter("ntex", load("res://assets/tex/%s_d.png" % s[1])); sm.set_shader_parameter("bark", load("res://assets/tex/%s_bark.jpg" % s[1])); sm.set_shader_parameter("pass_", p); m.material_override = sm; vp.add_child(m)
				for k in 5: await RenderingServer.frame_post_draw
				var im := vp.get_texture().get_image(); im.convert(Image.FORMAT_RGBA8); im.resize(256, 512, Image.INTERPOLATE_LANCZOS); out[p].blit_rect(im, Rect2i(0, 0, 256, 512), Vector2i(i * 256, v * 512)); vp.queue_free()
		print("baked ", s[0])
	out[0].save_png("/tmp/tf_a.png"); out[1].save_png("/tmp/tf_n.png"); get_tree().quit()
