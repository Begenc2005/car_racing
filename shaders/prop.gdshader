shader_type spatial;
render_mode cull_back, diffuse_lambert, specular_schlick_ggx;
#define AIRY
#include "lit.gdshaderinc"
global uniform float sig_time;
uniform sampler2D groundmap : filter_linear, repeat_disable;
uniform sampler2D screen_tex : source_color, filter_linear_mipmap;
uniform sampler2D tun_tex : source_color, filter_linear_mipmap_anisotropic, hint_default_black;
varying vec3 wp; varying flat vec4 cst; varying flat int kind;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; cst = INSTANCE_CUSTOM; kind = int(UV2.y + 0.5); if (kind == 8) { VERTEX.y += 0.0; } }
void fragment() {
	vec3 c = COLOR.rgb; float metal = step(1.5, UV2.x) * 0.9; float r = UV2.x - step(1.5, UV2.x) * 2.0; vec3 em = vec3(0.0);
	if (kind == 1) em = LAMP_COL * mix(0.0, 14.0, smoothstep(0.05, 0.4, night));
	else if (kind >= 2 && kind <= 4) {
		float g = mod(cst.x, 2.0); float ph = fract((sig_time + floor(cst.x * 0.5) * 3.7) / 26.0 + g * 0.5);
		int st = ph < 0.40 ? 4 : (ph < 0.48 ? 3 : 2); float on = kind == st ? 1.0 : 0.0; em = c * on * 3.4; c *= 0.10 + 0.3 * on;
	} else if (kind == 5) em = c * 8.0 * step(0.5, fract(TIME * 0.6)) * (0.15 + night);
	else if (kind == 6) { // tread plate, hazard edges, running light arrows
		vec2 q = vec2(UV.x * 7.2, UV.y); vec2 t = q * 9.0; vec2 ti = floor(t); vec2 tf = fract(t) - 0.5; float dg = mod(ti.x + ti.y, 2.0) > 0.5 ? 1.0 : -1.0; vec2 tr = vec2(tf.x + tf.y * dg, tf.y - tf.x * dg) * 0.7071; float px = clamp(length(fwidth(t)), 0.0, 1.0);
		float stud = (1.0 - smoothstep(0.7, 1.0, length(tr / vec2(0.40, 0.13)))) * (1.0 - px); float wear = 0.5 + 0.5 * sin(q.x * 3.1 + sin(q.y * 1.7) * 1.3); c = c * mix(0.75, 1.25, wear) + stud * 0.10; r = mix(0.52, 0.30, stud);
		float e = abs(UV.x - 0.5); float hz = step(0.462, e); float st = step(0.5, fract((UV.x * 7.2 + UV.y) * 0.9)); c = mix(c, mix(vec3(0.015), vec3(0.75, 0.42, 0.01), st), hz);
		float ar = fract(UV.y * 0.36 - abs(UV.x - 0.5) * 2.4 - TIME * 1.1); float am = smoothstep(0.60, 0.66, ar) * (1.0 - smoothstep(0.80, 0.86, ar)) * (1.0 - smoothstep(0.24, 0.27, e)); em = vec3(1.0, 0.30, 0.02) * am * mix(5.0, 3.0, night); c = mix(c, vec3(0.02), am * 0.8); }
	else if (kind == 7) em = c * (3.0 + 3.0 * sin(TIME * 7.0 - wp.z - wp.x));
	else if (kind == 8) { float f = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.0); em = c * (1.2 + f * 2.2) * (0.85 + 0.25 * sin(TIME * 6.0)) * mix(1.0, 0.45, night); }
	else if (kind == 9) { float x = UV.x * 3.0 - TIME * 0.0; float a = fract(x - abs(UV.y - 0.5) * 0.9); float lit = step(0.5, a); float run = 0.45 + 0.75 * step(fract(TIME * 1.2), 1.0) * smoothstep(0.0, 1.0, fract(UV.x - TIME * 1.1)); c = mix(vec3(0.015), vec3(1.0, 0.03, 0.02), lit); em = c * lit * run * mix(1.6, 0.7, night); }
	else if (kind == 10) em = vec3(0.02, 0.45, 1.0) * (2.2 + 1.8 * sin(TIME * 4.0 + wp.y * 2.0));
	else if (kind == 11) { vec3 t = texture(screen_tex, vec2(UV.x, 1.0 - UV.y)).rgb; c = t * 0.2; em = t * mix(1.5, 0.7, night); r = 0.3; }
	else if (kind == 12) em = c * 7.0;
	else if (kind >= 13) { vec3 t = texture(tun_tex, UV).rgb; c = t * (kind == 14 ? 0.85 : 0.25); em = t * (kind == 13 ? 0.95 : (kind == 15 ? 5.0 : 0.0)); }   // tunnel: lit boxes, painted steel, lane signals
	if (cst.z > 6.5) em = (c + 0.05) * bridge_show(wp, sig_time) * mix(0.62, 0.14, smoothstep(26.0, 80.0, wp.y));   // stay cables in the same light
	ALBEDO = c; ROUGHNESS = clamp(r, 0.05, 1.0); METALLIC = metal; SPECULAR = 0.5;
	EMISSION = em; vec3 wn = (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz; IRRADIANCE = vec4(gi_cube(wp, wn), 1.0); float tn = in_tunnel(wp); if (tn > 0.01) RADIANCE = vec4(gi_cube(wp, (INV_VIEW_MATRIX * vec4(reflect(-VIEW, NORMAL), 0.0)).xyz) * 0.8, tn); v_sun = sun_static(wp, wn);
	HAZE
}

#include "light.gdshaderinc"
