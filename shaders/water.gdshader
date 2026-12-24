shader_type spatial;
render_mode cull_back, specular_schlick_ggx, diffuse_lambert;
#include "common.gdshaderinc"
uniform sampler2D wave_tex : filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 deep : source_color = vec3(0.012, 0.055, 0.075);
uniform vec3 shallow : source_color = vec3(0.03, 0.16, 0.17);
varying vec3 wpos;
void vertex() { wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	float d = length(VERTEX); vec2 p = wpos.xz; float t = TIME;
	vec3 a = texture(wave_tex, p / 61.0 + vec2(0.010, 0.007) * t).rgb; vec3 b = texture(wave_tex, mat2(vec2(0.80, 0.60), vec2(-0.60, 0.80)) * p / 23.0 - vec2(0.021, -0.013) * t).rgb; vec3 c = texture(wave_tex, mat2(vec2(0.28, -0.96), vec2(0.96, 0.28)) * p / 7.3 + vec2(0.05, 0.035) * t).rgb;
	vec2 g = (a.xy - 0.5) * 0.62 + (b.xy - 0.5) * 0.50 + (c.xy - 0.5) * 0.36 * (1.0 - smoothstep(20.0, 160.0, d)); float h = a.z * 0.6 + b.z * 0.4;
	g *= (0.85 + 0.35 * rain_amount) / (1.0 + d * 0.0022); vec3 n = normalize(vec3(-g.x, 1.0, -g.y));
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	float fr = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 4.0); float crest = smoothstep(0.60, 0.82, h);
	ALBEDO = mix(shallow, deep, clamp(fr + 0.62 - crest * 0.4, 0.0, 1.0)) * mix(1.0, 0.25, night);
	ROUGHNESS = clamp(0.07 + d * 0.00022, 0.07, 0.36); SPECULAR = 0.5; METALLIC = 0.0;
	EMISSION = shallow * sun_color.rgb * 0.06 * crest;
}
