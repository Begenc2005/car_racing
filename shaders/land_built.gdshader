shader_type spatial;
render_mode cull_back, diffuse_lambert, specular_schlick_ggx;
#define AIRY
#include "lit.gdshaderinc"
// houses, fences, posts, signs, pylons: one material, fourteen real surfaces
uniform sampler2DArray ha : source_color, filter_linear_mipmap_anisotropic, repeat_enable; uniform sampler2DArray hn : hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable; uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable; uniform float seen = 1.0;
const float SC[14] = float[](0.40, 0.40, 0.46, 0.42, 0.38, 0.45, 0.50, 0.75, 0.40, 0.33, 1.0, 1.0, 0.60, 0.17);
varying vec3 wp; varying vec3 org;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; org = MODEL_MATRIX[3].xyz;
	if (UV2.y > 3.9) { float d = distance(wp, CAMERA_POSITION_WORLD); float px = 2.0 * d / (abs(PROJECTION_MATRIX[1][1]) * VIEWPORT_SIZE.y); VERTEX += NORMAL * max(px * mix(0.62, 0.40, smoothstep(500.0, 2200.0, d)) - fract(UV2.y), 0.0); }   // wires never get thinner than a pixel
}
void fragment() {
	int lay = int(UV2.x + 0.5); int kd = int(UV2.y + 0.5); vec3 wn = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz); vec3 vd = normalize((INV_VIEW_MATRIX * vec4(VERTEX, 0.0)).xyz); float ao = COLOR.a; vec3 em = vec3(0.0); vec3 c; float r, m = 0.0; vec3 rad; float sp = 0.4;
	vec2 uv = kd == 2 ? UV : UV * SC[lay]; vec4 a = texture(ha, vec3(uv, float(lay))); vec4 n = texture(hn, vec3(uv, float(lay))); float dist = length(VERTEX);
	vec3 n1 = texture(noise_tex, vec2(wp.x + wp.z, wp.y) * 0.17).rgb, n2 = texture(noise_tex, wp.xz * 0.035 + wp.y * 0.021).rgb;
	if (kd == 1) {   // window: dark room, sky in the pane, light inside after dark
		vec3 R = reflect(vd, wn); float f = 0.05 + 0.95 * pow(1.0 - max(dot(-vd, wn), 0.0), 5.0); float h = hash21(floor(org.xz) + floor(wp.y * 0.42) * 7.3 + floor(UV * 0.45) * 3.1); c = vec3(0.012, 0.014, 0.016); r = 0.06; float cur = smoothstep(0.35, 0.42, abs(fract(UV.x * 1.0) - 0.5)) * step(0.3, h); c = mix(c, vec3(0.16, 0.15, 0.135), cur * 0.8); em = gi_reflect(R, 0.08) * f * 1.1; if (night > 0.3 && h > 0.42) em += vec3(1.0, 0.62, 0.30) * mix(0.35, 1.1, fract(h * 9.7)) * (0.55 + 0.45 * smoothstep(0.0, 0.7, abs(fract(UV.y * 0.7) - 0.5) + 0.4)) * smoothstep(0.3, 0.7, night) * (0.75 + 0.5 * cur) * 0.9 / max(gi_gain, 0.5) * 1.4; rad = vec3(0.0);
	} else if (kd == 2) {   // sign face: small glass beads throw head light straight back
		c = a.rgb * mix(0.85, 1.0, n2.r); r = 0.45; rad = vec3(0.0); float facing = max(dot(-vd, wn), 0.0); em = c * headbeam(vec3(wp.x, min(wp.y, head_p.y + 0.2), wp.z)) * 2.6 * facing; if (!FRONT_FACING) c *= 0.3; rad = land_amb(wp, wn) * gi_gain * 0.3;
	} else if (kd == 3) { c = vec3(0.8); r = 0.5; em = LAMP_COL * 7.0 * smoothstep(0.3, 0.7, night); rad = vec3(0.0); }
	else {
		vec3 T = normalize(cross(vec3(0.0, 1.0, 0.0), wn) + vec3(1e-4, 0.0, 1e-4)); vec3 B = cross(wn, T); c = a.rgb * COLOR.rgb * mix(0.80, 1.10, n2.g); r = n.b; vec2 nd = (n.rg * 2.0 - 1.0) * (1.0 - smoothstep(30.0, 120.0, dist)); if (lay != 9) wn = normalize(wn + (T * nd.x + B * nd.y) * 0.85); ao *= mix(1.0, n.a, 0.6);
		if (lay <= 1 || lay == 13) { float drip = texture(noise_tex, vec2((wp.x + wp.z) * 0.31, wp.y * 0.035)).g; c *= 1.0 - 0.28 * smoothstep(0.52, 0.78, drip) * (1.0 - abs(wn.y)); }
		if (lay == 2 || lay == 3) c = mix(c, vec3(0.070, 0.078, 0.040), smoothstep(0.56, 0.80, n1.g * 0.5 + n2.b * 0.5) * 0.45);
		if (lay == 9) { r = 0.45; c = COLOR.rgb * mix(0.86, 1.04, n1.r) * mix(0.9, 1.05, a.r); }
		c *= 1.0 - 0.38 * wetness * (lay == 9 ? 0.3 : 1.0); r = mix(r, r * 0.55, wetness); rad = lay == 9 ? gi_reflect(reflect(vd, wn), r) * 0.8 : land_amb(wp, wn) * gi_gain * 0.45;
	}
	if (UV2.y > 3.9) c = mix(c, vec3(0.30, 0.26, 0.23), 0.80 * smoothstep(220.0, 1300.0, dist));   // a far wire is mostly what stands behind it
	ALBEDO = c; ROUGHNESS = clamp(r, 0.05, 1.0); METALLIC = m; SPECULAR = sp; NORMAL = normalize((VIEW_MATRIX * vec4(wn, 0.0)).xyz); vec3 e = land_amb(wp, wn) * gi_gain; IRRADIANCE = vec4(e * ao, 1.0); RADIANCE = vec4(rad * ao, 0.9); v_sun = sun_static(wp + wn * 0.35, wn) * mix(0.55, 1.0, ao); EMISSION = em + (kd == 0 ? c * headbeam(wp) : vec3(0.0));
	HAZE
}
#include "light.gdshaderinc"
