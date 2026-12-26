extends Node3D
# every town house front, seen from both ends: gaps show the red sky
func _ready() -> void:
	var src: Node = load("res://world/fronts.scn").instantiate(); var mesh := {}
	for c: MeshInstance3D in src.get_children(): mesh[String(c.name)] = c.mesh
	var M: Array = JSON.parse_string(FileAccess.get_file_as_string("res://data/fronts_meta.json"))
	var e := WorldEnvironment.new(); e.environment = Environment.new(); e.environment.background_mode = Environment.BG_COLOR; e.environment.background_color = Color(1, 0.0, 0.0); e.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.environment.ambient_light_color = Color.WHITE; e.environment.ambient_light_energy = 0.5; add_child(e)
	var s := DirectionalLight3D.new(); s.rotation_degrees = Vector3(-40, 30, 0); add_child(s); var cam := Camera3D.new(); add_child(cam); cam.fov = 40; cam.current = true; cam.far = 400.0
	var a := OS.get_cmdline_user_args(); var l := int(a[0]) if a.size() > 0 else 0; var side := float(a[1]) if a.size() > 1 else 1.0
	var mat := StandardMaterial3D.new(); mat.albedo_color = Color(0.8, 0.8, 0.8)
	var mi := MeshInstance3D.new(); add_child(mi); mi.material_override = mat
	for k in M.size():
		mi.mesh = mesh["%02d_%d" % [k, l]]; var w: float = M[k].w; var H: float = M[k].H; var c := Vector3(w * (1.0 if side > 0 else 0.0), H * 0.55, 0)
		cam.look_at_from_position(Vector3(-13.0, H * 0.2, 28.0), Vector3(3.0, H * 0.55, 0));
		for i in 3: await get_tree().process_frame
		await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_jpg("/tmp/fr_%02d.jpg" % k, 0.9)
	get_tree().quit()
