shader_type spatial;
render_mode cull_back, diffuse_lambert, specular_schlick_ggx;
#include "common.gdshaderinc"
global uniform float sig_time;
uniform sampler2D groundmap : filter_linear, repeat_disable;
uniform sampler2D screen_tex : source_color, filter_linear_mipmap;
varying vec3 wp; varying flat vec4 cst; varying flat int kind;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; cst = INSTANCE_CUSTOM; kind = int(UV2.y + 0.5); if (kind == 8) { VERTEX.y += 0.0; } }
void fragment() {
	vec3 c = COLOR.rgb; float metal = step(1.5, UV2.x) * 0.9; float r = UV2.x - step(1.5, UV2.x) * 2.0; vec3 em = vec3(0.0);
	if (kind == 1) em = LAMP_COL * mix(0.0, 14.0, smoothstep(0.05, 0.4, night));
	else if (kind >= 2 && kind <= 4) {
		float g = mod(cst.x, 2.0); float ph = fract((sig_time + floor(cst.x * 0.5) * 3.7) / 26.0 + g * 0.5);
		int st = ph < 0.40 ? 4 : (ph < 0.48 ? 3 : 2); float on = kind == st ? 1.0 : 0.0; em = c * on * 7.0; c *= 0.10 + 0.3 * on;
	} else if (kind == 5) em = c * 8.0 * step(0.5, fract(TIME * 0.6)) * (0.15 + night);
	else if (kind == 6) { float s = step(0.5, fract((UV.x * 7.0 + UV.y * 1.2) * 0.5)); c = mix(vec3(0.02), vec3(0.78, 0.40, 0.012), s); vec2 d = abs(fract(vec2(UV.x * 40.0 + UV.y * 8.0, UV.x * 40.0 - UV.y * 8.0)) - 0.5); r = 0.42; c *= 0.8 + 0.4 * step(0.38, max(d.x, d.y)); }
	else if (kind == 7) em = c * (3.0 + 3.0 * sin(TIME * 7.0 - wp.z - wp.x));
	else if (kind == 8) { float f = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.0); em = c * (1.6 + f * 6.0) * (0.85 + 0.25 * sin(TIME * 6.0)); }
	else if (kind == 9) { float x = UV.x * 3.0 - TIME * 0.0; float a = fract(x - abs(UV.y - 0.5) * 0.9); float lit = step(0.5, a); float run = 0.45 + 0.75 * step(fract(TIME * 1.2), 1.0) * smoothstep(0.0, 1.0, fract(UV.x - TIME * 1.1)); c = mix(vec3(0.015), vec3(1.0, 0.03, 0.02), lit); em = c * lit * run * 1.8; }
	else if (kind == 10) em = vec3(0.02, 0.45, 1.0) * (2.2 + 1.8 * sin(TIME * 4.0 + wp.y * 2.0));
	else if (kind == 11) { vec3 t = texture(screen_tex, vec2(UV.x, 1.0 - UV.y)).rgb; c = t * 0.2; em = t * 1.7; r = 0.3; }
	ALBEDO = c; ROUGHNESS = clamp(r, 0.05, 1.0); METALLIC = metal; SPECULAR = 0.5;
	EMISSION = em + c * (LAMP_COL * (night > 0.01 ? lamp_at(groundmap, wp) * night : 0.0) + sun_color.rgb * 0.03);
}
