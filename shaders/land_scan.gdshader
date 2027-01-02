shader_type spatial;
render_mode cull_disabled;
#define LEAF_LIGHT
#define NO_TUNNEL
#define AIRY
#include "lit.gdshaderinc"
// scanned rocks, logs, ferns, bushes and flowers: one material, the layer sits in the mesh
uniform sampler2DArray sa : source_color, filter_linear_mipmap_anisotropic, repeat_enable; uniform sampler2DArray sn : hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable; uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
uniform sampler2D alb : source_color, filter_linear_mipmap, repeat_disable; uniform float dry = 0.0; uniform float straw = 0.0;   // desert: stone takes the colour of the ground it broke from
varying vec3 wp; varying float leaf; varying float ao; varying float rnd; varying float lay; varying float up;
void vertex() {
	vec3 o = MODEL_MATRIX[3].xyz; rnd = hash21(o.xz * 1.7); leaf = COLOR.r; ao = COLOR.g; lay = UV2.x; vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; up = COLOR.b;
	if (leaf > 0.5) { float t = TIME * 1.7 + o.x * 0.31 + o.z * 0.23; vec3 d = vec3(sin(t) * 0.05 + sin(t * 2.7 + w.x * 3.0) * 0.018, 0.0, cos(t * 0.8) * 0.04 + sin(t * 3.1 + w.z * 3.0) * 0.015) * up * up * (1.0 + rain_amount); w += d; VERTEX += (inverse(MODEL_MATRIX) * vec4(d, 0.0)).xyz; }
	wp = w;
}
void fragment() {
	vec4 c = texture(sa, vec3(UV, lay)); vec4 n = texture(sn, vec3(UV, lay));
	vec2 du1 = dFdx(UV), du2 = dFdy(UV); vec3 dp1 = dFdx(VERTEX), dp2 = dFdy(VERTEX); float dt = du1.x * du2.y - du2.x * du1.y; vec3 T = normalize((dp1 * du2.y - dp2 * du1.y) * sign(dt) + 1e-6); vec3 B = normalize((dp2 * du1.x - dp1 * du2.x) * -sign(dt) + 1e-6); vec2 nd = n.rg * 2.0 - 1.0; vec3 nn = NORMAL; vec3 wn;
	if (leaf > 0.5) {
		if (c.a < 0.42) discard; if (!FRONT_FACING) nn = -nn; nn = normalize(nn * 0.55 + (VIEW_MATRIX * vec4(0.0, 0.8, 0.0, 0.0)).xyz + (T * nd.x + B * nd.y) * 0.5); NORMAL = nn; vec3 a = c.rgb * mix(vec3(0.80, 0.95, 0.75), vec3(1.15, 1.08, 0.88), rnd); if (straw > 0.5) a = vec3(0.34, 0.245, 0.14) * clamp(dot(a, vec3(0.3, 0.6, 0.1)) / 0.13, 0.45, 1.7); else if (dry > 0.5) { float l = dot(a, vec3(0.3, 0.6, 0.1)); a = mix(vec3(l), a, 0.62) * mix(vec3(0.86, 0.92, 0.80), vec3(1.06, 1.00, 0.84), fract(rnd * 7.3)); } ALBEDO = a * mix(0.55, 1.0, ao); ROUGHNESS = mix(0.65, 0.4, wetness); SPECULAR = 0.12; BACKLIGHT = a * vec3(0.9, 1.0, 0.3) * 0.5; wn = (INV_VIEW_MATRIX * vec4(nn, 0.0)).xyz;
		vec3 e = gi_cube(wp, normalize(wn + vec3(0.0, 0.5, 0.0))); IRRADIANCE = vec4(e * mix(0.4, 1.0, ao), 1.0); RADIANCE = vec4(e * 0.25 * ao, 0.9); v_sun = sun_static(wp, wn) * mix(0.5, 1.0, ao);
	} else {
		nn = normalize(nn + (T * nd.x + B * nd.y) * 1.1); NORMAL = nn; wn = (INV_VIEW_MATRIX * vec4(nn, 0.0)).xyz; float cav = n.a; vec3 a = c.rgb; float lum = dot(a, vec3(0.3, 0.6, 0.1)); a = mix(vec3(lum), a, 0.72) * mix(0.75, 1.12, rnd); if (dry > 0.5 && (lay < 7.5)) { vec3 gc = textureLod(alb, MODEL_MATRIX[3].xz * 0.0001220703125 + 0.5, 3.0).rgb; gc = mix(vec3(dot(gc, vec3(0.3, 0.6, 0.1))), gc, 1.02) * vec3(1.00, 0.88, 0.78); a = gc * clamp(lum / (lay > 2.5 && lay < 3.5 || lay > 4.5 && lay < 5.5 ? 0.24 : 0.095), 0.40, 1.8) * mix(0.72, 1.02, rnd); a = mix(vec3(dot(a, vec3(0.3, 0.6, 0.1))), a, mix(1.0, 0.55, night)); }
		vec3 ns = texture(noise_tex, wp.xz * 0.21 + wp.y * 0.13).rgb; float moss = smoothstep(0.45, 0.80, wn.y + (ns.r - 0.5) * 0.9) * smoothstep(0.35, 0.65, ns.g + textureLod(land_vis, wp.xz * 0.0001220703125 + 0.5, 0.0).w * 0.35) * step(lay, 6.5) * smoothstep(1000.0, 600.0, wp.y); a = mix(a, vec3(0.055, 0.075, 0.022) * mix(0.6, 1.3, ns.b), moss * 0.7 * (1.0 - dry));
		ALBEDO = a * mix(0.6, 1.0, cav) * (1.0 - 0.42 * wetness); ROUGHNESS = mix(mix(0.6, 1.0, n.b), 0.42, wetness * 0.8); SPECULAR = mix(0.25, 0.45, wetness); BACKLIGHT = vec3(0.0); float low = smoothstep(0.0, 0.45, wn.y * 0.5 + 0.5); vec3 e = gi_cube(wp, wn); IRRADIANCE = vec4(e * cav * mix(0.45, 1.0, low), 1.0); RADIANCE = vec4(e * 0.4 * cav, 0.8); v_sun = sun_static(wp, vec3(0.0, 1.0, 0.0)) * mix(0.75, 1.0, cav) * smoothstep(-0.05, 0.25, dot(wn, sun_dir) + 0.0) / 0.9;
	}
	HAZE BACKLIGHT *= hz_.w;
}
#include "light.gdshaderinc"
