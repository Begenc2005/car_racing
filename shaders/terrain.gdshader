shader_type spatial;
render_mode cull_back, diffuse_lambert;
#include "common.gdshaderinc"
uniform sampler2DArray alb : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2DArray nrm : hint_default_white, filter_linear_mipmap, repeat_enable;
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
uniform sampler2D groundmap : filter_linear, repeat_disable;
varying vec3 wpos; varying vec3 wn;
void vertex() { wpos = VERTEX; wn = NORMAL; TANGENT = vec3(1.0, 0.0, 0.0); BINORMAL = vec3(0.0, 0.0, -1.0); }
void fragment() {
	vec3 n1 = texture(noise_tex, wpos.xz * 0.009).rgb; vec3 n2 = texture(noise_tex, wpos.xz * 0.07).rgb;
	vec3 g = texture(alb, vec3(wpos.xz / 3.1, 21.0)).rgb * mix(vec3(0.86, 0.74, 0.50), vec3(0.56, 0.62, 0.44), n1.r) * mix(0.70, 1.12, n2.g); float gd = length(VERTEX); g = mix(g, vec3(dot(g, vec3(0.3, 0.6, 0.1))) * vec3(1.02, 1.0, 0.86), 0.28);
	vec2 ruv = abs(wn.x) > abs(wn.z) ? wpos.zy : wpos.xy; ruv = mix(ruv, wpos.xz, step(0.75, wn.y));
	vec3 r1 = texture(alb, vec3(ruv / 9.0, 27.0)).rgb; vec3 r2 = texture(alb, vec3(ruv.yx / 47.0 + 0.37, 27.0)).rgb; float far = smoothstep(60.0, 420.0, gd); vec3 rm = texture(noise_tex, ruv / 260.0).rgb; vec3 r = mix(r1, r2, 0.35 + 0.45 * far); r = mix(r, vec3(0.145, 0.135, 0.125) * mix(0.55, 1.5, rm.r * 0.6 + rm.g * 0.4), 0.30 + 0.50 * far) * mix(0.95, 1.40, n1.b);
	vec3 s = texture(alb, vec3(wpos.xz / 4.0, 26.0)).rgb;
	float kr = smoothstep(0.35, 0.62, COLOR.r + (n2.r - 0.5) * 0.5); float ks = smoothstep(0.4, 0.8, COLOR.g);
	vec3 c = mix(mix(g, r, kr), s, ks * (1.0 - kr));
	if (COLOR.b > 0.02) c = mix(c, texture(alb, vec3(wpos.xz / 3.0, 17.0)).rgb, smoothstep(0.3, 0.6, COLOR.b));
	ALBEDO = c * (1.0 - 0.4 * wetness); ROUGHNESS = mix(0.95, 0.55, wetness); SPECULAR = 0.25;
	NORMAL_MAP = vec3(mix(texture(nrm, vec3(wpos.xz / 3.1, 21.0)).rg, texture(nrm, vec3(ruv / 9.0, 27.0)).rg, kr), 1.0);
	EMISSION = c * (sun_color.rgb * 0.04 + LAMP_COL * (night > 0.01 ? lamp_at(groundmap, wpos) * night : 0.0));
}
