class_name SkyEnv
extends Node3D
## Time-of-day and weather presets: HDR sky, sun, fog, exposure and global shader state.
const P := {
	"day": {"sky": "day", "az": 214.3, "el": 48.0, "sun": Color(1.0, 0.955, 0.88), "e": 3.1, "sky_e": 1.0, "amb": 1.0, "fog": Color(0.60, 0.70, 0.82), "fd": 0.00016, "exp": 0.94, "night": 0.0, "rot": 0.0},
	"golden": {"sky": "golden", "az": 218.5, "el": 11.0, "sun": Color(1.0, 0.74, 0.50), "e": 2.7, "sky_e": 0.78, "amb": 1.15, "fog": Color(0.80, 0.64, 0.52), "fd": 0.00032, "exp": 1.30, "night": 0.0, "rot": 0.0},
	"overcast": {"sky": "overcast", "az": 212.5, "el": 42.0, "sun": Color(0.9, 0.95, 1.0), "e": 0.55, "sky_e": 0.8, "amb": 1.0, "fog": Color(0.55, 0.60, 0.66), "fd": 0.0013, "exp": 1.30, "night": 0.12, "rot": 0.0},
	"dusk": {"sky": "dusk", "az": 217.4, "el": 9.0, "sun": Color(1.0, 0.66, 0.56), "e": 0.5, "sky_e": 0.42, "amb": 0.9, "fog": Color(0.34, 0.30, 0.42), "fd": 0.0006, "exp": 2.05, "night": 0.75, "rot": 0.0},
	"night": {"sky": "night", "az": 130.0, "el": 42.0, "sun": Color(0.55, 0.68, 1.0), "e": 0.16, "sky_e": 1.5, "amb": 3.6, "fog": Color(0.040, 0.050, 0.080), "fd": 0.0009, "exp": 3.1, "night": 1.0, "rot": 0.0},
}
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
	env.tonemap_mode = Environment.TONE_MAPPER_AGX; env.tonemap_agx_contrast = 1.55; env.glow_enabled = true; env.glow_intensity = 0.55; env.glow_bloom = 0.03; env.glow_hdr_threshold = 1.1; env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SOFTLIGHT
	env.adjustment_enabled = true; env.adjustment_contrast = 1.07; env.adjustment_saturation = 1.12
func apply(name: String, wet := false) -> void:
	cur = name; rain = wet
	var p: Dictionary = P[name]
	var sky := Sky.new(); var pm := PanoramaSkyMaterial.new(); pm.panorama = load("res://assets/hdri/sky_%s.hdr" % p.sky); pm.energy_multiplier = p.sky_e
	sky.sky_material = pm; sky.radiance_size = Sky.RADIANCE_SIZE_256; sky.process_mode = Sky.PROCESS_MODE_QUALITY; env.sky = sky
	env.sky_rotation = Vector3(0, deg_to_rad(p.rot), 0)
	var az := deg_to_rad(p.az - p.rot); var el := deg_to_rad(p.el); var d := Vector3(sin(az) * cos(el), sin(el), -cos(az) * cos(el))
	sun.look_at_from_position(d, Vector3.ZERO, Vector3.UP); sun.light_color = p.sun; sun.light_energy = p.e * (0.35 if wet and p.e > 0.3 else 1.0)
	env.ambient_light_energy = p.amb; env.adjustment_saturation = 1.04 if name == "dusk" else 1.12; exp0 = p.exp * 1.10; env.tonemap_exposure = exp0
	env.fog_enabled = true; env.fog_mode = Environment.FOG_MODE_EXPONENTIAL; env.fog_light_color = p.fog; env.fog_density = p.fd * (2.0 if wet else 1.0); env.fog_sun_scatter = 0.12 if p.night < 0.5 else 0.0; env.fog_sky_affect = 0.0; env.fog_aerial_perspective = 0.75; env.fog_light_energy = 1.0
	var gr := Gradient.new(); var wp: Color = {"day": Color(1.0, 0.985, 0.955), "golden": Color(1.0, 0.93, 0.79), "overcast": Color(0.98, 0.99, 1.0), "dusk": Color(0.97, 0.985, 0.98), "night": Color(0.99, 0.99, 1.0)}[name]; gr.set_color(0, Color(0.0, 0.0, 0.012)); gr.set_color(1, wp); var gt := GradientTexture1D.new(); gt.gradient = gr; gt.width = 256; env.adjustment_color_correction = gt
	RenderingServer.global_shader_parameter_set("night", p.night); RenderingServer.global_shader_parameter_set("wetness", 1.0 if wet else 0.0); RenderingServer.global_shader_parameter_set("rain_amount", 1.0 if wet else 0.0)
	RenderingServer.global_shader_parameter_set("sun_color", p.sun * sun.light_energy); RenderingServer.global_shader_parameter_set("sun_dir", d); RenderingServer.global_shader_parameter_set("haze_color", p.fog)
