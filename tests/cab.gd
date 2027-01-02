extends Node3D
# cockpits in a quick stage: real sky and light of the canyon, flat ground.  /tmp/cab.txt lines: id name yaw pitch fov tod[+r] [speed]
var cam: Camera3D; var env: SkyEnv; var car: CarVisual; var cp: Cockpit
func _ready() -> void:
	var R := RenderingServer; env = SkyEnv.new(); add_child(env); cam = Camera3D.new(); add_child(cam); cam.near = 0.03; cam.far = 4000.0; cam.current = true
	var g := MeshInstance3D.new(); var p := PlaneMesh.new(); p.size = Vector2(900, 900); g.mesh = p; var gm := StandardMaterial3D.new(); gm.albedo_color = Color(0.42, 0.30, 0.22); g.material_override = gm; add_child(g)
	var rd := MeshInstance3D.new(); var q := PlaneMesh.new(); q.size = Vector2(8, 900); rd.mesh = q; rd.position.y = 0.01; var rm := StandardMaterial3D.new(); rm.albedo_color = Color(0.16, 0.16, 0.165); rd.material_override = rm; add_child(rd)
	for i in 60: var b := MeshInstance3D.new(); var bm := BoxMesh.new(); bm.size = Vector3(4 + i % 5 * 3, 3 + i % 7 * 2, 5); b.mesh = bm; b.material_override = gm; b.position = Vector3((14 + i % 4 * 9) * (1 if i % 2 else -1), 1, -i * 11 + 200); add_child(b)
	for i in 40: var b := MeshInstance3D.new(); var bm := BoxMesh.new(); bm.size = Vector3(0.14, 0.02, 3); b.mesh = bm; var wm := StandardMaterial3D.new(); wm.albedo_color = Color(0.8, 0.8, 0.78); b.material_override = wm; b.position = Vector3(1.9, 0.015, -i * 9 + 100); add_child(b)
	var one := Image.create_empty(4, 4, false, Image.FORMAT_RGBA8); one.fill(Color(0.5, 0.5, 1.0, 0.0)); var blk := Image.create_empty(4, 4, false, Image.FORMAT_RGBA8); blk.fill(Color(0, 0, 0, 0)); var wh := Image.create_empty(4, 4, false, Image.FORMAT_RGBA8); wh.fill(Color(1, 1, 1, 1)); var keep := [ImageTexture.create_from_image(one), ImageTexture.create_from_image(blk), ImageTexture.create_from_image(wh)]; set_meta("k", keep)
	Land.DIR = "res://world/canyon/"; Land.KEY = "canyon"; var L: Dictionary = Land.js("_light"); var last := ""; var lid := ""
	for ln in FileAccess.get_file_as_string("/tmp/cab.txt").split("\n", false):
		var a := ln.split(" ", false); var tod := a[5].split("+")[0]; var wet := a[5].ends_with("+r")
		if tod != last:
			last = tod; env.apply(tod, wet); var im: Array[Image] = []; im.assign(load(Land.DIR + "refl_%s.res" % tod).get_meta("im")); var rf := Texture2DArray.new(); rf.create_from_images(im); set_meta("r", rf); var l: Dictionary = L[tod]
			R.global_shader_parameter_set("land_on", 1.0); R.global_shader_parameter_set("land_vis", keep[0].get_rid()); R.global_shader_parameter_set("land_sun", keep[2].get_rid()); R.global_shader_parameter_set("land_tun", keep[1].get_rid()); R.global_shader_parameter_set("land_lampm", keep[1].get_rid()); R.global_shader_parameter_set("gi_refl", rf.get_rid()); R.global_shader_parameter_set("gi_gain", Canyon.GAIN_C[tod]); R.global_shader_parameter_set("land_up", Vector3(l.up[0], l.up[1], l.up[2])); R.global_shader_parameter_set("land_gnd", Vector3(l.gnd[0], l.gnd[1], l.gnd[2])); R.global_shader_parameter_set("land_dir", Vector4(l.dir[0], l.dir[1], l.dir[2], l.dir[3])); R.global_shader_parameter_set("gi_rp", Vector4(0, 1, 0, 1)); R.global_shader_parameter_set("cloud_p", Vector4(0, 0, 0.0002, 0))
			env.sun.shadow_enabled = true; env.sun.directional_shadow_max_distance = 30.0; env.sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS; env.sun.directional_shadow_split_1 = 0.12; RenderingServer.directional_shadow_atlas_set_size(4096, true); RenderingServer.directional_soft_shadow_filter_set_quality(RenderingServer.SHADOW_QUALITY_SOFT_LOW)
		if a[0] != lid:
			lid = a[0]; if car: car.queue_free()
			car = CarVisual.new(); add_child(car); var sp: Dictionary = CarLibrary.CARS[a[0]]; car.setup(a[0], {"paint": sp.paint, "finish": int(sp.finish)}); cp = Cockpit.new(); car.body.add_child(cp); var ok := cp.setup(car, sp.vmax); cp.show_cab(true); print("CAB ", a[0], " ", ok)
			var s := cp.sheet.s; s.v = 96.0; s.red = sp.red; s.rpm = sp.red * 0.62; s.gear = 3; s.ev = float(sp.idle) == 0.0; s.nitro = 0.7; s.low = true; s.sig = 1; s.blink = true; s.odo = 12840.0; s.place = "2/8"; s.lap = "1/3"; s.mode = "SPORT"; cp.sheet.title = "PALE RIM"; var pp := PackedVector2Array(); for i in 300: pp.append(Vector2(sin(i * 0.05) * 90.0 + sin(i * 0.013) * 200.0, -i * 6.0 + 300.0)); cp.sheet.pts = pp
		if a[0] == lid and a.size() > 7: cp.visible = a[7] != "out"; 
		var nt := float(SkyEnv.P[tod].night); var b := Basis(Vector3.UP, deg_to_rad(-float(a[2]))) * Basis(Vector3.RIGHT, deg_to_rad(float(a[3]))); cam.fov = float(a[4]); cam.global_transform = Transform3D(b, cp.eye); cp.wmode = 1; cp.wph = 0.62 if wet else 0.0; cp._f = 0
		for i in 5: cp.tick(0.0, null, cam, nt, 0.8 if wet else 0.0, 1.0); cp._f = i % 2; await get_tree().process_frame
		cp.sheet.queue_redraw(); cp.vp.render_target_update_mode = SubViewport.UPDATE_ONCE; cp.mv.render_target_update_mode = SubViewport.UPDATE_ONCE; for i in 3: await get_tree().process_frame
		get_viewport().get_texture().get_image().save_jpg("/tmp/c_%s.jpg" % a[1], 0.92); print("SHOT ", a[1])
	OS.kill(OS.get_process_id())
