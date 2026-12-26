extends Node3D
var TS: Shader
func _ready() -> void:
	TS = Shader.new(); TS.code = "shader_type spatial; uniform sampler2D a : source_color; uniform sampler2D p : source_color; void fragment() { if (UV.x > 1.5) { vec2 u = UV.x > 3.5 ? vec2((UV.x - 4.0) * 0.166, 0.625 + UV.y * 0.09375) : vec2((UV.x - 2.0) * 0.25, UV.y * 0.0625); ALBEDO = texture(p, u).rgb; } else { ALBEDO = texture(a, UV).rgb * 0.8; } ROUGHNESS = 0.6; }"
	var we := WorldEnvironment.new(); var e := Environment.new(); e.background_mode = Environment.BG_COLOR; e.background_color = Color(0.5, 0.55, 0.6); e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color.WHITE; e.ambient_light_energy = 0.8; we.environment = e; add_child(we)
	var l := DirectionalLight3D.new(); l.rotation = Vector3(-0.9, 0.5, 0); add_child(l); var cam := Camera3D.new(); add_child(cam); cam.fov = 30
	var T := Props.traffic_types(); if OS.get_environment("ONLY") != "": T = OS.get_environment("ONLY").split(",")
	for side in 2:
		for id in T:
			Props.load_traffic(id); var mi := MeshInstance3D.new(); mi.mesh = Props.tmesh[id]; var m := ShaderMaterial.new(); m.shader = TS; m.set_shader_parameter("a", load("res://assets/cars/traffic/%s_a.png" % id)); m.set_shader_parameter("p", load("res://assets/tex/plates_t.png")); mi.material_override = m; add_child(mi)
			var s: Array = Props.tmeta[id].size; var z: float = (-1.0 if side == 0 else 1.0); cam.position = Vector3(0.5, 0.95, z * (s[1] * 0.5 + 4.2)); cam.look_at(Vector3(0, minf(s[2] * 0.45, 0.8), z * s[1] * 0.5))
			for k in 3: await get_tree().process_frame
			await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_png("/tmp/tl_%s_%d.png" % [id, side]); mi.queue_free()
	get_tree().quit()
