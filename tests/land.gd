extends Node3D
## LAND=region TOD=day LIVE=1; pictures: /tmp/lc holds lines "name x y z yaw pitch fov tod[ rel]" -> /tmp/l_<name>.jpg (y relative to the ground with rel)
var cv: Vehicle; var w: World; var cam: Camera3D; var tod := ""; var _lp := Vector3.ZERO
var _pb: Array = []; var _st: Storms
func _ready() -> void:
	var r := OS.get_environment("LAND"); Land.KEY = r; Land.DIR = "res://world/%s/" % r; Game.set_preset(int(OS.get_environment("PRE")) if OS.get_environment("PRE") != "" else 1)
	w = Canyon.new() if r == "canyon" else Land.new(); add_child(w); await w.load_all(); w.apply_quality(Game.quality()); var sc := Secrets.new(); w.add_child(sc); sc.setup(w); var gt := Gates.new(); w.add_child(gt); gt.setup(w, r); cam = Camera3D.new(); add_child(cam); cam.current = true; get_window().mode = Window.MODE_WINDOWED; get_window().size = Vector2i(int(OS.get_environment("PW")) if OS.has_environment("PW") else 1000, int(OS.get_environment("PH")) if OS.has_environment("PH") else 562); cam.near = 0.1; cam.far = 120000.0; cam.cull_mask &= ~16; cam.environment = w.env.env; print("WORLD READY")
	while true:
		if FileAccess.file_exists("/tmp/lc"):
			var L := FileAccess.get_file_as_string("/tmp/lc").strip_edges().split("\n"); DirAccess.remove_absolute("/tmp/lc")
			for l in L: await _shot(l)
			print("READY"); if OS.get_environment("LIVE") == "": OS.kill(OS.get_process_id())
		await get_tree().process_frame
func _shot(l: String) -> void:
	var p := l.split(" ", false)
	if p[0] == "resh":
		for inc in DirAccess.get_files_at("res://shaders"): if inc.ends_with(".gdshaderinc"): var li: ShaderInclude = load("res://shaders/" + inc); li.code = FileAccess.get_file_as_string("res://shaders/" + inc)
		for q in p.slice(1): var sh: Shader = load("res://shaders/%s.gdshader" % q); sh.code = ""; sh.code = FileAccess.get_file_as_string("res://shaders/%s.gdshader" % q)
		return
	if p[0] == "season": w.season(float(p[1])); return
	if p[0] == "ruts":      # ruts track idx length side: two wheels of a car that went there
		var T: Dictionary = Track.all()[p[1]]; var C: PackedVector3Array = Track.make(p[1]).c; var i0 := int(p[2]); w.trk.follow(C[i0 + int(p[3]) / 2]); for i in range(i0, i0 + int(p[3])): var q := C[i]; var n := (C[i + 1] - q).normalized().cross(Vector3.UP) * (float(p[4]) + sin(i * 0.11) * 0.8); w.trk.mark(900, q + n - n.normalized() * 0.78, 0.26, 0.9); w.trk.mark(901, q + n + n.normalized() * 0.78, 0.26, 0.9)
		for i in 12: w.trk.follow(C[i0 + int(p[3]) / 2]); await get_tree().process_frame
		w.trk.get_texture().get_image().save_png("/tmp/ruts.png")
		return
	if p[0] == "glob":
		var v := p[2].split(","); RenderingServer.global_shader_parameter_set(p[1], Vector4(float(v[0]), float(v[1]), float(v[2]), float(v[3]))); return
	if p[0] == "bolt":
		_pb = [float(p[1]), float(p[2])]; return
	if p[0] == "plants":
		var o := Vector3(float(p[1]), 0, float(p[2])); var i := 0
		for k in range(8, 26):
			for lo in 2: var mi := MeshInstance3D.new(); mi.mesh = load(Land.at(w.flora.names[k - 8] + "_%d.res" % lo)); mi.material_override = w.flora.scan; add_child(mi); var q := o + Vector3(i * 2.3, 0, -lo * 4.5); mi.position = Vector3(q.x, w.height(q.x, q.z), q.z)
			i += 1
		return
	if p[0] == "trk":      # trk name track idx car colour back height side yaw pitch fov tod
		var tr := Track.make(p[2]); var x := tr.xf(float(p[3]), 0.6, 0.04); await _shot("car %s %f %f %f %f %s" % [p[4], x.origin.x, x.origin.y, x.origin.z, rad_to_deg(atan2(-x.basis.z.x, x.basis.z.z)), p[5]])
		var c := x * Vector3(float(p[8]), float(p[7]), float(p[6])); var f := -x.basis.z; await _shot("%s %f %f %f %f %s %s %s" % [p[1], c.x, c.y, c.z, rad_to_deg(atan2(f.x, -f.z)) + float(p[9]), p[10], p[11], p[12]]); return
	if p[0] == "car":
		if cv: cv.queue_free()
		cv = Vehicle.new(); add_child(cv); cv.setup(p[1], {"id": p[1], "up": [1, 1, 1, 1], "paint": Color(p[6]) if p.size() > 6 else CarLibrary.CARS[p[1]].paint, "finish": (int(OS.get_environment("FIN")) if OS.has_environment("FIN") else CarLibrary.CARS[p[1]].finish)}); cv.ai = false; cv.vis.set_lod(2.5); var q := Vector3(float(p[2]), float(p[3]), float(p[4])); if p.size() > 7: q.y += w.height(q.x, q.z)
		cv.place(Transform3D(Basis(Vector3.UP, -deg_to_rad(float(p[5]))), q)); cv.enabled = false; w.follow = cv; w.traffic.racers = [cv]; return
	if p[7] != tod: tod = p[7]; w.set_time(tod.trim_suffix("+w"), tod.ends_with("+w"))
	var v := Vector3(float(p[1]), float(p[2]), float(p[3])); if p.size() > 8 and p[8] == "rel": v.y += w.height(v.x, v.z)
	_lp = cam.global_position; cam.fov = float(p[6]); cam.global_position = v; cam.rotation = Vector3(deg_to_rad(float(p[5])), -deg_to_rad(float(p[4])), 0)      # yaw 0 = north, 90 = east
	cam.attributes = null; RenderingServer.global_shader_parameter_set("night", float(SkyEnv.P[w.env.cur].night))
	if cv: cv.vis.set_lights(float(SkyEnv.P[w.env.cur].night) > 0.3, 0.0, false, 0)
	for i in (12 if cam.global_position.distance_to(_lp) > 150.0 else 4): await get_tree().process_frame
	if w.cold > 0.0: w.season(w.cold)
	w.env.env.tonemap_exposure = w.env.exp0 * w.dazzle; w.storm_sun = 0.14 if _pb.size() else 1.0; w.set_veil(1.0, 0.34 if _pb.size() else 1.0); w.weather(1.0 if _pb.size() else w.env.lvl, 1.0 if _pb.size() else 0.0, 1.0)
	if _pb.size(): _st = Storms.new(); add_child(_st); _st.world = w; _st.main = {"amb": Ambience.new()}; _st.set_process(false); _st.strike(_pb[0], _pb[1]); _pb = []; await get_tree().process_frame
	await RenderingServer.frame_post_draw; await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg("/tmp/l_%s.jpg" % p[0], 0.92); print("SHOT ", p[0], " tiles ", w.ter.multimesh.visible_instance_count, " prims ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME))
