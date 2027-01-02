shader_type spatial;
render_mode cull_back, diffuse_lambert, specular_schlick_ggx;
#define AIRY
#include "lit.gdshaderinc"
// photogrammetry cliffs: every slab is a real rock face; rain, moss, snow and the grain of the stone are added here
uniform sampler2DArray ca : source_color, filter_linear_mipmap_anisotropic, repeat_disable; uniform sampler2DArray cn : hint_default_white, filter_linear_mipmap_anisotropic, repeat_disable; uniform sampler2DArray ga : source_color, filter_linear_mipmap_anisotropic, repeat_enable; uniform sampler2DArray gn : hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable; uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
varying vec3 wp; varying float rnd; varying vec2 ls; varying float rim;
void vertex() { vec3 o = MODEL_MATRIX[3].xyz; rnd = hash21(o.xz * 1.7); ls = vec2(UV2.x, UV2.y * length(MODEL_MATRIX[0].xyz) * 0.137); rim = COLOR.b; wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	float lay = floor(ls.x + 0.5); vec4 c = texture(ca, vec3(UV, lay)); vec4 n = texture(cn, vec3(UV, lay)); float dist = length(VERTEX); float nr = 1.0 - smoothstep(18.0, 60.0, dist);
	vec2 du1 = dFdx(UV), du2 = dFdy(UV); vec3 dp1 = dFdx(VERTEX), dp2 = dFdy(VERTEX); float dt = du1.x * du2.y - du2.x * du1.y; vec3 T = normalize((dp1 * du2.y - dp2 * du1.y) * sign(dt) + 1e-6); vec3 B = normalize((dp2 * du1.x - dp1 * du2.x) * -sign(dt) + 1e-6); vec2 nd = n.rg * 2.0 - 1.0; vec3 a = c.rgb; float cav = n.a;
	if (nr > 0.01) { vec3 q = vec3(UV * ls.y * 2.3, 4.0); vec4 da = texture(ga, q), dn = texture(gn, q); a *= mix(vec3(1.0), clamp(da.rgb / 0.150, 0.35, 2.0), 0.55 * nr); nd += (dn.rg * 2.0 - 1.0) * 0.45 * nr; cav *= mix(1.0, dn.a, 0.5 * nr); }
	vec3 nn = normalize(NORMAL + (T * nd.x + B * nd.y) * 1.15); vec3 wn = (INV_VIEW_MATRIX * vec4(nn, 0.0)).xyz; vec3 wg = (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz;
	vec3 bn = texture(noise_tex, vec2(wp.x + wp.z * 0.7, wp.y * 1.3 - wp.z * 0.4) * 0.0021).rgb; a *= mix(vec3(0.84, 0.88, 0.94), vec3(1.14, 1.04, 0.92), smoothstep(0.30, 0.70, bn.r)) * mix(0.82, 1.14, bn.g) * mix(0.88, 1.10, rnd);
	vec3 ns = texture(noise_tex, wp.xz * 0.21 + wp.y * 0.13).rgb; float shade = textureLod(land_vis, wp.xz * 0.0001220703125 + 0.5, 0.0).w; float moss = smoothstep(0.42, 0.80, wn.y + (ns.r - 0.5) * 0.7) * smoothstep(0.38, 0.66, ns.g + shade * 0.30) * smoothstep(1000.0, 600.0, wp.y); a = mix(a, vec3(0.055, 0.075, 0.022) * mix(0.6, 1.3, ns.b), moss * 0.65);
	float drip = texture(noise_tex, vec2((wp.x - wp.z) * 0.09, wp.y * 0.010)).g; a *= mix(1.0, 0.60, smoothstep(0.55, 0.75, drip) * smoothstep(0.65, 0.2, wg.y)); float snow = smoothstep(610.0, 900.0, wp.y + (ns.g - 0.5) * 160.0 - (1.0 - wn.y) * 420.0); a = mix(a, vec3(0.74, 0.76, 0.80), snow); a = mix(vec3(dot(a, vec3(0.3, 0.6, 0.1))), a, mix(1.0, 0.60, night));
	ALBEDO = a * mix(0.62, 1.0, cav) * (1.0 - 0.42 * wetness); ROUGHNESS = mix(mix(n.b, 0.55, snow), 0.38, wetness * 0.8); SPECULAR = mix(0.28, 0.50, wetness); METALLIC = 0.0; NORMAL = nn;
	vec3 e = land_amb(wp + wg * 0.6, wn) * gi_gain * cav; e *= mix(0.55, 1.0, smoothstep(-0.2, 0.6, wg.y + 0.4)); IRRADIANCE = vec4(e, 1.0); RADIANCE = vec4(e * 0.35, 0.85); v_sun = sun_static(wp + wg * 0.8, wg) * mix(0.70, 1.0, cav);
	HAZE
}
#include "light.gdshaderinc"
