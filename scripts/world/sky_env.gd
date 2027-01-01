class_name SkyEnv
extends Node3D
## Time-of-day and weather presets: HDR sky, sun, fog, exposure and global shader state.
const P := {
	"day": {"sky": "day", "az": 214.3, "el": 48.0, "sun": Color(1.0, 0.955, 0.88), "e": 3.1, "sky_e": 1.0, "amb": 1.0, "fog": Color(0.60, 0.70, 0.82), "fd": 0.00016, "exp": 0.94, "night": 0.0, "rot": 0.0},
	"golden": {"sky": "golden", "az": 218.5, "el": 11.0, "sun": Color(1.0, 0.74, 0.50), "e": 2.7, "sky_e": 0.78, "amb": 1.15, "fog": Color(0.80, 0.64, 0.52), "fd": 0.00032, "exp": 1.86, "night": 0.0, "rot": 0.0},
	"overcast": {"sky": "overcast", "az": 212.5, "el": 42.0, "sun": Color(0.9, 0.95, 1.0), "e": 0.55, "sky_e": 0.8, "amb": 1.0, "fog": Color(0.55, 0.60, 0.66), "fd": 0.0011, "exp": 1.48, "night": 0.12, "rot": 0.0},
	"dusk": {"sky": "dusk", "az": 217.4, "el": 9.0, "sun": Color(1.0, 0.66, 0.56), "e": 0.5, "sky_e": 0.42, "amb": 0.9, "fog": Color(0.34, 0.30, 0.42), "fd": 0.0006, "exp": 2.05, "night": 0.75, "rot": 0.0},
	"night": {"sky": "night", "az": 130.0, "el": 42.0, "sun": Color(0.55, 0.68, 1.0), "e": 0.16, "sky_e": 1.5, "amb": 3.6, "fog": Color(0.040, 0.050, 0.080), "fd": 0.0009, "exp": 3.1, "night": 1.0, "rot": 0.0},
}
## colour timing like on film: a gentle S curve, cool shade against warm light  (shade rgb, light rgb, contrast)
const GRADE := {"day": [Vector3(-0.014, -0.003, 0.016), Vector3(0.020, 0.004, -0.020), 0.24], "golden": [Vector3(-0.004, -0.002, 0.006), Vector3(0.036, 0.006, -0.040), 0.24], "overcast": [Vector3(-0.012, 0.0, 0.014), Vector3(0.012, 0.004, -0.010), 0.16], "dusk": [Vector3(-0.006, -0.004, 0.016), Vector3(0.026, 0.002, -0.018), 0.16], "night": [Vector3(-0.010, 0.0, 0.016), Vector3(0.018, 0.003, -0.016), 0.14]}
const WHITE_P := {"day": Color(1.0, 0.988, 0.962), "golden": Color(1.0, 0.952, 0.880), "overcast": Color(0.98, 0.99, 1.0), "dusk": Color(0.98, 0.985, 0.98), "night": Color(0.99, 0.99, 1.0)}
static func grade(n: String, m := "", k := 0.0) -> ImageTexture:     # m, k: share of another time of day
	var g: Array = GRADE.get(n, GRADE.day); var wp: Color = WHITE_P.get(n, Color.WHITE)
	if m != "" and k > 0.0: var h: Array = GRADE.get(m, GRADE.day); g = [g[0].lerp(h[0], k), g[1].lerp(h[1], k), lerpf(g[2], h[2], k)]; wp = wp.lerp(WHITE_P.get(m, Color.WHITE), k)
	var im := Image.create_empty(512, 1, false, Image.FORMAT_RGBF)
	for i in 512:
		var x := (i + 0.5) / 512.0; var y: float = x + g[2] * x * (1.0 - x) * (2.0 * x - 1.0) * 2.0; var c: Vector3 = Vector3(y, y, y) + g[0] * ((1.0 - x) * (1.0 - x) * x * 4.0) + g[1] * (x * x * (1.0 - x) * 4.0); im.set_pixel(i, 0, Color(clampf(c.x * wp.r, 0.0, 1.0), clampf(c.y * wp.g, 0.0, 1.0), clampf(c.z * wp.b, 0.0, 1.0)))
	return ImageTexture.create_from_image(im)
var exp0 := 1.0   # exposure of the preset, before the eye adapts
var env := Environment.new()
var sun := DirectionalLight3D.new()
var we := WorldEnvironment.new()
var cur := ""
var rain := false
func _ready() -> void:
	add_child(sun); add_child(we); we.environment = env
	sun.shadow_enabled = true; sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	sun.directional_shadow_max_distance = 420.0; sun.directional_shadow_split_1 = 0.045; sun.directional_shadow_split_2 = 0.13; sun.directional_shadow_split_3 = 0.36
	sun.directional_shadow_blend_splits = false; sun.shadow_bias = 0.06; sun.shadow_normal_bias = 1.4; sun.light_angular_distance = 0.4; sun.directional_shadow_fade_start = 0.85
	env.background_mode = Environment.BG_SKY; env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY; env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_AGX; env.tonemap_agx_contrast = 1.48; env.glow_enabled = true; env.glow_intensity = 0.55; env.glow_bloom = 0.03; env.glow_hdr_threshold = 1.1; env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SOFTLIGHT
	env.adjustment_enabled = true; env.adjustment_contrast = 1.0; env.adjustment_saturation = 1.08
var lvl := 0.0      # water on the road: 0 dry, 0.5 after the rain, 1 in the rain
func apply(name: String, wet := false, damp := false) -> void:
	cur = name; rain = wet; lvl = 1.0 if wet else (0.5 if damp else 0.0)
	var p: Dictionary = P[name]
	var sky := Sky.new(); var pano: Texture2D = load("res://assets/hdri/sky_%s.hdr" % p.sky); var knee: float = {"dusk": 0.62, "golden": 1.15}.get(name, 0.0); var pm := ShaderMaterial.new(); pm.shader = load("res://shaders/sky.gdshader"); pm.set_shader_parameter("pano", pano); pm.set_shader_parameter("energy", p.sky_e); pm.set_shader_parameter("knee", knee)
	sky.sky_material = pm; sky.radiance_size = Sky.RADIANCE_SIZE_256; sky.process_mode = Sky.PROCESS_MODE_QUALITY; env.sky = sky
	env.sky_rotation = Vector3(0, deg_to_rad(p.rot), 0)
	var az := deg_to_rad(p.az - p.rot); var el := deg_to_rad(p.el); var d := Vector3(sin(az) * cos(el), sin(el), -cos(az) * cos(el))
	sun.look_at_from_position(d, Vector3.ZERO, Vector3.UP); sun.light_color = p.sun; sun.light_energy = p.e * (0.35 if wet and p.e > 0.3 else 1.0)
	env.ambient_light_energy = p.amb; env.adjustment_saturation = 1.02 if name == "dusk" else 1.08; env.adjustment_color_correction = grade(name); exp0 = p.exp * 1.05; env.tonemap_exposure = exp0
	env.fog_enabled = false; env.tonemap_agx_contrast = {"overcast": 1.62, "day": 1.36, "golden": 1.40}.get(name, 1.48)
	RenderingServer.global_shader_parameter_set("haze_tex", pano.get_rid()); RenderingServer.global_shader_parameter_set("haze_p", Vector4(p.fd * (1.35 if wet else 1.0), p.sky_e, 0.0045 if p.night < 0.5 else 0.007, knee))
	RenderingServer.global_shader_parameter_set("night", p.night); RenderingServer.global_shader_parameter_set("wetness", lvl); RenderingServer.global_shader_parameter_set("rain_amount", 1.0 if wet else 0.0)
	RenderingServer.global_shader_parameter_set("sun_color", p.sun * sun.light_energy); RenderingServer.global_shader_parameter_set("sun_dir", d); pass
