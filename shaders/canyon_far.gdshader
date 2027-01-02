shader_type spatial;
render_mode cull_back, diffuse_lambert, specular_disabled;
#define NO_CANOPY
#define AIRY
#include "lit.gdshaderinc"
// the real horizon: 130 km of plateaus and the snowy range behind them, painted with their own photograph
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable; uniform sampler2D pa : source_color, filter_linear_mipmap_anisotropic, repeat_disable; uniform sampler2D pb : source_color, filter_linear_mipmap_anisotropic, repeat_disable; varying vec3 wpos; varying vec3 wn; varying float sh;
void vertex() { wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; wn = NORMAL; sh = COLOR.r; }
void fragment() {
	vec3 n = normalize(wn); float e = max(abs(wpos.x), abs(wpos.z)); vec3 c = mix(texture(pa, wpos.xz / 32768.0 + 0.5).rgb, texture(pb, wpos.xz / 131072.0 + 0.5).rgb, smoothstep(14500.0, 16300.0, e)); float l = dot(c, vec3(0.3, 0.6, 0.1)); c = max(mix(vec3(l), c, 1.22), vec3(0.0)) * vec3(0.98, 0.85, 0.75);
	{ float hi = max(c.r, max(c.g, c.b)), lo = min(c.r, min(c.g, c.b)); float sa = (hi - lo) / max(hi, 1e-4); float sb = sa < 0.58 ? sa : 0.58 + (sa - 0.58) * 0.40; c = mix(vec3(hi), c, sb / max(sa, 1e-4)) * mix(1.0, 0.90, smoothstep(0.6, 0.95, sa)); }
	float nr = 1.0 - smoothstep(3500.0, 15000.0, length(VERTEX)); vec3 t1 = texture(noise_tex, wpos.xz * 0.0019).rgb, t2 = texture(noise_tex, wpos.xz * 0.0083 + 0.3).rgb; c *= 1.0 + nr * ((t1.g - 0.5) * 0.55 + (t2.r - 0.5) * 0.40);   // the near part of the ring gets folds of its own
	n = normalize(n + nr * vec3(t1.r - 0.5 + (t2.g - 0.5) * 0.7, 0.0, t1.b - 0.5 + (t2.b - 0.5) * 0.7) * 1.1);
	float sl = 1.0 - n.y; float bd = texture(noise_tex, vec2(0.13, wpos.y * 0.0125)).r; c *= mix(1.0, mix(0.70, 1.22, smoothstep(0.32, 0.68, bd)), smoothstep(0.12, 0.35, sl)); float n2 = texture(noise_tex, wpos.xz * 0.0006).g; float sn = smoothstep(1450.0, 1850.0, wpos.y + (n2 - 0.5) * 420.0 - n.z * 160.0 - sl * 260.0); c = mix(c, vec3(0.78, 0.80, 0.84), sn);
	c = mix(vec3(dot(c, vec3(0.3, 0.6, 0.1))), c, mix(1.0, 0.55, night)); ALBEDO = c; ROUGHNESS = 0.95; NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz); float k = 0.5 + 0.5 * n.y; IRRADIANCE = vec4((land_up * k * (1.0 + land_dir.w * dot(n, land_dir.xyz)) + land_gnd * (1.0 - k)) * gi_gain * 0.9, 1.0); RADIANCE = vec4(0.0, 0.0, 0.0, 1.0); v_sun = sh * cloud_shade(wpos);
	HAZE
}
#include "light.gdshaderinc"
