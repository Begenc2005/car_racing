shader_type spatial;
render_mode cull_disabled, diffuse_lambert, specular_schlick_ggx;
#define AIRY
#include "lit.gdshaderinc"
// brushed steel without a seam: it shows the desert that stands around it
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable; uniform sampler2D alb : source_color, filter_linear_mipmap, repeat_disable; uniform float awake = 0.0; varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec3 wn = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz); vec3 vd = normalize((INV_VIEW_MATRIX * vec4(VERTEX, 0.0)).xyz); if (dot(wn, vd) > 0.0) { wn = -wn; NORMAL = -NORMAL; } float br = texture(noise_tex, vec2((wp.x + wp.z) * 0.9, wp.y * 24.0)).r; vec3 n = normalize(wn + vec3(0.0, (br - 0.5) * 0.05, 0.0)); vec3 r = reflect(vd, n); vec3 sk = gi_reflect(r, 0.18); vec3 e = sk; float t = 1.2, tp = 0.0;
	for (int i = 0; i < 34; i++) {   // the true mirror picture: a ray walks over the real ground until it meets a wall
		vec3 p = wp + r * t; vec2 uv = p.xz * 0.0001220703125 + 0.5; float h = textureLod(land_h, uv, 0.0).r * 1600.0 - 150.0;
		if (p.y < h) { float a = tp, b = t; for (int k = 0; k < 5; k++) { float m = (a + b) * 0.5; vec3 q = wp + r * m; if (q.y < textureLod(land_h, q.xz * 0.0001220703125 + 0.5, 0.0).r * 1600.0 - 150.0) b = m; else a = m; }
			p = wp + r * b; uv = p.xz * 0.0001220703125 + 0.5; vec2 d = vec2(0.000244140625, 0.0); vec3 gn = normalize(vec3(textureLod(land_h, uv - d, 0.0).r - textureLod(land_h, uv + d, 0.0).r, 4.0 / 1600.0, textureLod(land_h, uv - d.yx, 0.0).r - textureLod(land_h, uv + d.yx, 0.0).r)); float sn = smoothstep(0.12, 0.88, textureLod(land_sun, uv, 0.0).r) * max(dot(gn, normalize(sun_dir.xyz)), 0.0);
			vec3 g = textureLod(alb, uv, 0.0).rgb; e = g * (land_up * (0.5 + 0.5 * gn.y) * gi_gain + sun_color.rgb * sn * 0.85); e = mix(e, sk, (1.0 - exp(-b * 0.00016)) * 0.5); break; }
		tp = t; t *= 1.26; if (t > 2600.0) break;
	}
	ALBEDO = vec3(0.66, 0.67, 0.68) * mix(0.85, 1.05, br); METALLIC = 1.0; ROUGHNESS = 0.20 + 0.12 * br; SPECULAR = 0.5; IRRADIANCE = vec4(vec3(1.0), 1.0); RADIANCE = vec4(e, 1.0); v_sun = sun_static(wp, wn); float lq = (fract(wp.y * 0.33 - TIME * 0.35) - 0.5) * 9.0; float ln = exp(-lq * lq); EMISSION = vec3(0.10, 0.75, 1.0) * awake * ln * 1.6 + ALBEDO * headbeam(wp) * 0.4;
	HAZE
}
#include "light.gdshaderinc"
