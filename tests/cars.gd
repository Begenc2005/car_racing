extends Node3D
var cam: Camera3D
var cars := []
func _ready():
	var ids := OS.get_environment("IDS").split(",")
	var env := Environment.new(); env.background_mode = Environment.BG_SKY
	var sky := Sky.new(); var pm := PanoramaSkyMaterial.new(); pm.panorama = load("res://assets/hdri/%s.hdr" % (OS.get_environment("SKY") if OS.get_environment("SKY") else "sky_day")); sky.sky_material = pm; env.sky = sky; sky.radiance_size = Sky.RADIANCE_SIZE_256
	env.tonemap_mode = Environment.TONE_MAPPER_AGX; env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY; env.tonemap_exposure = 1.0
	env.ssao_enabled = false; env.glow_enabled = true; env.glow_intensity = 0.4
	var we := WorldEnvironment.new(); we.environment = env; add_child(we)
	var l := DirectionalLight3D.new(); add_child(l); l.shadow_enabled = true; l.light_energy = 2.6; l.directional_shadow_max_distance = 40
	var az := deg_to_rad(214.3); var el := deg_to_rad(48.0); var d := Vector3(sin(az)*cos(el), sin(el), -cos(az)*cos(el))
	l.look_at_from_position(d, Vector3.ZERO)
	var g := MeshInstance3D.new(); var p := PlaneMesh.new(); p.size = Vector2(200, 200); g.mesh = p; var gm := StandardMaterial3D.new(); gm.albedo_color = Color(0.16, 0.16, 0.165); gm.roughness = 0.85; g.material_override = gm; add_child(g)
	cam = Camera3D.new(); add_child(cam); cam.fov = 32
	var cols := [Color(0.62,0.02,0.015), Color(0.9,0.42,0.0), Color(0.02,0.09,0.32), Color(0.5,0.5,0.52), Color(0.02,0.16,0.07), Color(0.75,0.75,0.74), Color(0.01,0.01,0.012), Color(0.3,0.02,0.35)]
	var i := 0
	for id in ids:
		var v := CarVisual.new(); add_child(v); v.setup(id, {"paint": cols[i % 8], "finish": 0}); v.position = Vector3((i % 4) * 3.4, 0, (i / 4) * 7.0); cars.append(v); v.set_lights(false, 0.0, false, 0); i += 1
	await _shots(ids.size())
	OS.kill(OS.get_process_id())
func _shots(n):
	var c := Vector3((min(n, 4) - 1) * 1.7, 0.5, 0 if n <= 4 else 3.5)
	var k := 0
	for v in [Vector3(-0.55, 0.28, -1.0), Vector3(0.6, 0.35, 1.0)]:
		var dist := 7.0 if n == 1 else (17.0 if n <= 4 else 24.0)
		cam.look_at_from_position(c + v.normalized() * dist, c)
		for f in 4: await get_tree().process_frame
		get_viewport().get_texture().get_image().save_jpg("/tmp/shot_%d.jpg" % k, 0.9); k += 1
