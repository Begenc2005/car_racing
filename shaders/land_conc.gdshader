shader_type spatial;
render_mode cull_disabled, diffuse_lambert, specular_schlick_ggx;
#define NO_CANOPY
#define AIRY
#include "lit.gdshaderinc"
// concrete of bridges and tunnels, masonry of walls and portals, steel of barriers, tunnel lamps
uniform sampler2DArray wa : source_color, filter_linear_mipmap_anisotropic, repeat_enable; uniform sampler2DArray wnr : hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable; uniform sampler2D conc : source_color, filter_linear_mipmap_anisotropic, repeat_enable; uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable; uniform int kind = 0;   // 0 concrete 1 stone 2 steel 3 lamp
varying vec3 wpos; varying vec3 wn; varying flat float k2;
void vertex() { wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; wn = NORMAL; k2 = UV2.x; }
void fragment() {
	vec3 n = normalize(wn); if (!FRONT_FACING) n = -n; vec3 vd = (INV_VIEW_MATRIX * vec4(VERTEX, 0.0)).xyz; if (dot(n, vd) > 0.0) n = -n; float tun = COLOR.g; vec3 n1 = texture(noise_tex, wpos.xz * 0.021 + wpos.y * 0.017).rgb, n2 = texture(noise_tex, wpos.xy * 0.13 + wpos.z * 0.11).rgb; vec3 c; float r = 0.85, m = 0.0; vec3 em = vec3(0.0); float ao = 1.0; vec2 p = abs(n.y) > 0.7 ? wpos.xz : (abs(n.x) > abs(n.z) ? wpos.zy : wpos.xy); p.y = -p.y;
	if (kind == 0) {
		c = texture(conc, UV * 0.25).rgb; c = mix(vec3(dot(c, vec3(0.333))), c, 0.5) * mix(0.70, 1.12, n1.r) * vec3(1.02, 1.0, 0.95); float drip = texture(noise_tex, vec2((wpos.x + wpos.z) * 0.17, wpos.y * 0.016)).g; c *= 1.0 - 0.42 * smoothstep(0.50, 0.78, drip) * (1.0 - abs(n.y)); c = mix(c, vec3(0.045, 0.060, 0.025), smoothstep(0.62, 0.80, n1.g) * (1.0 - tun) * 0.45);
		vec2 jw = fwidth(UV); float jt = 1.0 - smoothstep(0.012, 0.012 + jw.x * 1.5, abs(fract(UV.x / 6.0) - 0.5) * 6.0 - 2.985 + 0.0); c *= 1.0 - 0.0 * jt;
		if (tun > 0.5) { float hy = UV.y; c = mix(c * 0.62, vec3(0.42, 0.40, 0.35) * mix(0.75, 1.05, n1.b), smoothstep(1.4, 1.5, hy) * step(hy, 4.2)); vec2 tq = vec2(UV.x / 1.2, (hy - 1.4) / 0.6); vec2 tf = abs(fract(tq) - 0.5); vec2 tw = fwidth(tq); float jn = max(smoothstep(0.5 - tw.x - 0.012, 0.5, tf.x), smoothstep(0.5 - tw.y - 0.02, 0.5, tf.y)); if (hy > 1.4 && hy < 4.2) { c *= 1.0 - 0.45 * jn; r = 0.38; } c *= mix(0.55, 1.0, smoothstep(0.0, 1.6, hy + n1.g)); float sp = smoothstep(4.5, 0.6, abs(fract((UV.x - 4.0) / 9.0 + 0.5) - 0.5) * 9.0); em = c * land_lamp * 0.55 * sp; }
	} else if (kind == 1) { float L = k2 > 0.5 ? 1.0 : 0.0; vec2 q = k2 > 0.5 ? p * 0.42 : UV * 0.55; vec4 a = texture(wa, vec3(q, L)); vec4 nn = texture(wnr, vec3(q, L)); c = a.rgb * mix(0.68, 1.10, n1.r); c = mix(c, vec3(0.055, 0.070, 0.028), smoothstep(0.55, 0.78, n1.g + (n.y > 0.7 ? 0.12 : 0.0)) * 0.55); ao = nn.a; r = 0.92; vec3 t = normalize(cross(vec3(0.0, 1.0, 0.0), n) + vec3(1e-3, 0.0, 0.0)); vec3 b = cross(n, t); n = normalize(n + (t * (nn.r * 2.0 - 1.0) + b * (nn.g * 2.0 - 1.0)) * 0.9); }
	else if (kind == 2) { if (k2 > 1.5) { c = vec3(0.16, 0.17, 0.165) * mix(0.8, 1.1, n1.r); r = 0.5; m = 0.4; } else {   // hot-dip zinc after some winters: dull grey bloom, darker runs from the bolts, dirt thrown up from the road, a little rust
				vec2 zp = vec2(UV.x, UV.y); vec3 z1 = texture(noise_tex, zp * vec2(0.9, 3.1)).rgb, z2 = texture(noise_tex, zp * vec2(0.13, 0.9) + 0.4).rgb; vec2 zc = floor(zp * 38.0 + z1.rg * 1.7); float sp = hash21(zc); c = vec3(0.300, 0.310, 0.315) * mix(0.74, 1.12, z2.r) * mix(0.90, 1.08, sp); r = clamp(0.52 + 0.22 * z1.g - 0.10 * sp + 0.12 * z2.b, 0.35, 0.9); m = 0.62;
				float run = texture(noise_tex, vec2(UV.x * 0.61, UV.y * 0.07)).g; c *= 1.0 - 0.38 * smoothstep(0.52, 0.76, run); float bolt = 1.0 - smoothstep(0.02, 0.20, abs(fract(UV.x / 4.0) - 0.5) * 4.0 - 1.95 + 0.05); float mud = smoothstep(0.55, 0.05, UV.y + (z1.b - 0.5) * 0.4); c = mix(c, vec3(0.110, 0.092, 0.066), mud * 0.55); m *= 1.0 - mud * 0.7; r = mix(r, 0.9, mud * 0.7); float ru = smoothstep(0.66, 0.82, n2.b * 0.6 + z1.r * 0.4); c = mix(c, vec3(0.130, 0.058, 0.026) * mix(0.7, 1.3, z1.g), ru * 0.75); m *= 1.0 - ru * 0.8; r = mix(r, 0.92, ru); n = normalize(n + vec3(z2.r - 0.5, 0.0, z2.g - 0.5) * 0.10 + vec3(z1.r - 0.5, z1.g - 0.5, z1.b - 0.5) * 0.05); if (k2 < 0.5) { float refl = 1.0 - smoothstep(0.05, 0.07, abs(fract(UV.x / 16.0) - 0.5) * 16.0); c = mix(c, vec3(0.75, 0.30, 0.04), refl * step(0.17, UV.y) * step(UV.y, 0.24)); } } }
	else { c = vec3(0.9); em = land_lamp * 9.0; }
	c *= 1.0 - 0.30 * wetness * (1.0 - tun); r = mix(r, r * 0.6, wetness * (1.0 - tun)); ALBEDO = c; ROUGHNESS = r; METALLIC = m; SPECULAR = 0.4; NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz); vec4 vs = textureLod(land_vis, wpos.xz * 0.0001220703125 + 0.5, 0.0);
	vec3 lp = kind == 1 ? wpos + normalize(wn) * (dot(wn, n) < 0.0 ? -9.0 : 9.0) : wpos;   // the front of a portal stands in the daylight, not in its own tunnel
	vec3 e = tun > 0.5 ? land_lamp * gi_gain * (0.75 + 0.25 * abs(n.x)) : land_amb(lp, n) * gi_gain * (1.0 - 0.35 * vs.w); IRRADIANCE = vec4(e * ao, 1.0); RADIANCE = vec4(m > 0.3 ? gi_reflect(reflect(normalize(vd), n), r) * (1.0 - 0.5 * vs.w) : e * 0.5, 0.9); v_sun = tun > 0.5 ? 0.0 : sun_static(lp, n); EMISSION = em + c * headbeam(wpos);
	HAZE
}
#include "light.gdshaderinc"
