shader_type spatial;
render_mode cull_back, diffuse_lambert, specular_schlick_ggx;
#define AIRY
#include "lit.gdshaderinc"
// real houses: photographed walls, beams, slates and tiles close by; the closed hull with its own photograph far away
uniform sampler2DArray va : source_color, filter_linear_mipmap_anisotropic, repeat_enable; uniform sampler2DArray vn : hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2DArray ua : source_color, filter_linear_mipmap_anisotropic, repeat_disable; uniform sampler2DArray un : hint_default_white, filter_linear_mipmap, repeat_disable; uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
varying vec3 wp; varying vec3 org; varying float up_y; varying flat vec2 lk;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; org = MODEL_MATRIX[3].xyz; up_y = VERTEX.y; lk = UV2; }
void fragment() {
	float dist = length(VERTEX); vec3 wn = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz); vec3 vd = normalize((INV_VIEW_MATRIX * vec4(VERTEX, 0.0)).xyz); vec3 c; float r = 0.8, m = 0.0, ao = 1.0, gl = 0.0, sp = 0.4; vec3 em = vec3(0.0);
	vec3 n1 = texture(noise_tex, vec2(wp.x + wp.z, wp.y) * 0.17).rgb, n2 = texture(noise_tex, wp.xz * 0.035 + wp.y * 0.021).rgb;
	if (lk.y > 8.5) { vec4 a = texture(ua, vec3(UV, lk.x)); vec4 n = texture(un, vec3(UV, lk.x)); c = a.rgb; gl = smoothstep(0.35, 0.65, a.a); vec3 on = n.rgb * 2.0 - 1.0; wn = normalize(mix(wn, normalize(mat3(MODEL_MATRIX) * on), 0.85)); ao = n.a; r = 0.85; }
	else {
		vec3 q = vec3(UV, lk.x); vec4 a = texture(va, q); vec4 n = texture(vn, q); c = a.rgb * COLOR.rgb; r = clamp(n.b, 0.2, 1.0); ao = COLOR.a; if (lk.y > 0.5 && lk.y < 1.5) gl = 1.0; if (lk.y > 1.5) { m = 0.75; r = 0.42 + 0.2 * n1.r; }
		vec3 dp1 = dFdx(VERTEX), dp2 = dFdy(VERTEX); vec2 du1 = dFdx(UV), du2 = dFdy(UV); float dt = du1.x * du2.y - du2.x * du1.y; vec3 T = normalize((dp1 * du2.y - dp2 * du1.y) * sign(dt) + 1e-7), B = normalize((dp2 * du1.x - dp1 * du2.x) * -sign(dt) + 1e-7); vec2 nd = (n.rg * 2.0 - 1.0) * (1.0 - smoothstep(25.0, 90.0, dist)) * (1.0 - gl); wn = normalize(wn + (INV_VIEW_MATRIX * vec4(T * nd.x + B * nd.y, 0.0)).xyz);
	}
	if (gl > 0.5) {   // window: dark room, sky in the pane, light inside after dark
		vec3 R = reflect(vd, wn); float f = 0.05 + 0.95 * pow(1.0 - max(dot(-vd, wn), 0.0), 5.0); float h = hash21(floor(org.xz) + floor(up_y * 0.36) * 7.3 + floor((wp.x + wp.z) * 0.33) * 3.1); c = vec3(0.012, 0.014, 0.016) * (1.0 + 2.0 * n1.g); r = 0.06; m = 0.0; em = gi_reflect(R, 0.08) * f * 1.15; if (night > 0.3 && h > 0.45) em += vec3(1.0, 0.62, 0.30) * mix(0.3, 1.0, fract(h * 9.7)) * (0.55 + 0.6 * n1.b) * smoothstep(0.3, 0.7, night) * 0.9 / max(gi_gain, 0.5) * 1.3;
	} else {   // years of weather: rain runs, damp foot, moss on the shaded roof, no two houses quite the same
		float hv = hash21(floor(org.xz * 0.5)); c *= mix(vec3(0.88, 0.90, 0.92), vec3(1.10, 1.05, 0.98), hv); float drip = texture(noise_tex, vec2((wp.x + wp.z) * 0.31, wp.y * 0.035)).g; float vert = 1.0 - abs(wn.y); c *= 1.0 - 0.26 * smoothstep(0.50, 0.78, drip) * vert; c = mix(c, c * vec3(0.52, 0.50, 0.42), 0.7 * smoothstep(0.9, 0.0, up_y + (n1.r - 0.5) * 0.9) * vert); c = mix(c, vec3(0.060, 0.070, 0.030), smoothstep(0.58, 0.82, n1.g * 0.5 + n2.b * 0.5) * 0.42 * smoothstep(0.25, 0.6, wn.y)); c *= mix(0.86, 1.08, n2.g);
		c *= 1.0 - 0.36 * wetness * (1.0 - m); r = mix(r, r * 0.55, wetness); ao *= mix(0.75, 1.0, smoothstep(-0.2, 1.0, up_y));
	}
	vec3 e = land_amb(wp, wn) * gi_gain; ALBEDO = c; ROUGHNESS = clamp(r, 0.05, 1.0); METALLIC = m; SPECULAR = sp; NORMAL = normalize((VIEW_MATRIX * vec4(wn, 0.0)).xyz); IRRADIANCE = vec4(e * ao, 1.0); RADIANCE = vec4(m > 0.5 ? gi_reflect(reflect(vd, wn), r) * ao : e * 0.45 * ao * (1.0 - gl), 0.9); v_sun = sun_static(wp + wn * 0.35, wn) * mix(0.55, 1.0, ao); EMISSION = em + (1.0 - gl) * c * headbeam(wp);
	HAZE
}
#include "light.gdshaderinc"
