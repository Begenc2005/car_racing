shader_type spatial;
render_mode cull_back, diffuse_lambert, specular_schlick_ggx;
#define AIRY
#include "lit.gdshaderinc"
#include "mirror.gdshaderinc"
#include "paving.gdshaderinc"
global uniform float sig_time;
uniform sampler2DArray alb : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2DArray nrm : hint_default_white, filter_linear_mipmap, repeat_enable;
uniform sampler2DArray orm : hint_default_white, filter_linear_mipmap, repeat_enable;
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
uniform sampler2D groundmap : filter_linear, repeat_disable;
uniform float scales[32];
varying vec3 wpos; varying flat float layer; varying float ny; varying vec2 muv; varying vec2 mu; varying vec3 gi; varying flat vec3 gn;
instance uniform int gi_off = 0;
void vertex() {
	gi = gi_vertex(gi_off, VERTEX_ID); gn = NORMAL;
	wpos = VERTEX; layer = floor(UV2.x + 0.5); ny = NORMAL.y;
	float s = 1.0 / scales[int(layer)]; mu = UV;
	if (abs(NORMAL.y) > 0.72) { muv = UV * s; TANGENT = vec3(1.0, 0.0, 0.0); BINORMAL = vec3(0.0, 0.0, -1.0); }
	else { muv = vec2(UV.x, -UV.y) * s; TANGENT = normalize(cross(vec3(0.0, 1.0, 0.0), NORMAL)); BINORMAL = cross(NORMAL, TANGENT); }
}
void fragment() {
	float L = floor(layer + 0.5);
	if (L > 27.5) { ALBEDO = vec3(0.9); EMISSION = COLOR.rgb * mix(3.0, 7.0, night); IRRADIANCE = vec4(gi, 1.0); v_sun = sun_static(wpos, gn); ROUGHNESS = 0.6; }
	else {
		vec3 c = texture(alb, vec3(muv, L)).rgb * COLOR.rgb; if (L > 20.5 && L < 21.5) c = mix(vec3(dot(c, vec3(0.333))), c, 0.78) * vec3(0.72, 0.86, 0.80);
		vec3 o = texture(orm, vec3(muv, L)).rgb;
		vec3 m = texture(noise_tex, wpos.xz * 0.017 + wpos.y * 0.021).rgb;
		float wall = 1.0 - smoothstep(0.3, 0.7, abs(ny));
		c *= mix(0.80, 1.14, m.r);
		float streak = texture(noise_tex, vec2((wpos.x + wpos.z) * 0.19, wpos.y * 0.016)).g;
		c *= 1.0 - wall * 0.30 * smoothstep(0.52, 0.85, streak);
		if (L == 17.0 && ny > 0.72) { float jn; c = paving(c, wpos.xz, texture(noise_tex, wpos.xz * 0.043).rgb, jn); }
		vec3 nj = vec3(0.0); float jd = 0.0;
		if (L == 5.0 && wall > 0.5) {   // rendered walls: scored like cut stone, weathered, here and there the bricks show through
			float hs = fract(COLOR.r * 91.7 + COLOR.g * 47.3); vec2 px = fwidth(mu) + 1e-5; vec2 bs = hs < 0.35 ? vec2(1.30, 0.52) : vec2(0.86, 0.43); float row = floor(mu.y / bs.y); vec2 q = vec2(mu.x / bs.x + 0.5 * mod(row, 2.0), mu.y / bs.y); vec2 f = (0.5 - abs(fract(q) - 0.5)) * bs; vec2 id = floor(q); float w = 0.007;
			vec2 ln = (1.0 - smoothstep(vec2(w), vec2(w) + px * 1.1, f)) * clamp(w * 2.2 / px, 0.0, 1.0); jd = max(ln.x, ln.y) * (hs < 0.35 ? 0.6 : 1.0); vec2 sd = sign(fract(q) - 0.5); nj.xy = -sd * ln * 0.8;
			c *= 1.0 + (hash21(id) - 0.5) * (hs < 0.35 ? 0.07 : 0.13); float big = texture(noise_tex, mu * vec2(0.021, 0.017) + hs * 7.0).b + (texture(noise_tex, mu * 0.31).r - 0.5) * 0.22; float bare = smoothstep(0.735, 0.755, big) * (1.0 - smoothstep(3.0, 9.0, px.x * 100.0)); float rim = smoothstep(0.70, 0.735, big) * (1.0 - bare);
			vec3 bk = texture(alb, vec3(mu * 0.42, 4.0)).rgb * vec3(0.62, 0.52, 0.46); c = mix(c * (1.0 - 0.20 * rim), bk, bare); jd *= 1.0 - bare; c *= 1.0 - 0.55 * jd; c *= mix(0.84, 1.05, texture(noise_tex, mu * vec2(0.11, 0.06) + 0.3).g);
		}
		float ao = COLOR.a;
		c *= mix(0.80, 1.0, smoothstep(0.0, 0.55, ao));
		if (L == 21.0) { vec3 g2 = texture(noise_tex, wpos.xz * 0.071).rgb; vec3 g3 = texture(alb, vec3(muv.yx * 0.37 + 0.21, L)).rgb; float stripe = smoothstep(-0.25, 0.25, sin((wpos.x * 0.8 + wpos.z * 0.6) * 1.35)); c = mix(c, g3, 0.4) * mix(vec3(0.78, 0.70, 0.52), vec3(0.50, 0.62, 0.42), smoothstep(0.25, 0.7, m.b)) * mix(0.72, 1.12, g2.g) * mix(0.90, 1.06, stripe) * vec3(0.60, 0.62, 0.55); }
		float up = smoothstep(0.55, 0.9, ny);
		float wt = wetness * (1.0 - 0.9 * in_tunnel(wpos)); float wet = wt * (0.35 + 0.65 * up);
		float pud = wt * up * smoothstep(0.52, 0.70, m.g);
		ALBEDO = c * (1.0 - 0.45 * wet);
		NORMAL_MAP = vec3(texture(nrm, vec3(muv, L)).rg + nj.xy * 0.35, 1.0);
		NORMAL_MAP_DEPTH = mix(1.0, 0.25, pud);
		ROUGHNESS = mix(mix(o.g, o.g * 0.45, wet), 0.06, pud);
		METALLIC = o.b; SPECULAR = 0.45;
		v_sun = sun_static(wpos, gn); IRRADIANCE = vec4(gi * mix(0.55, 1.0, min(o.r, 1.0)), 1.0); RADIANCE = vec4(gi * 0.7, max(0.75 - 0.6 * wet, in_tunnel(wpos))); if (L == 21.0) { SPECULAR = 0.04; RADIANCE = vec4(gi * 0.15, 0.95); }
		if (ny > 0.72) EMISSION = ALBEDO * headbeam(wpos);
		if (wt * up > 0.1 && L != 21.0) {   // wet pavements shine too
			vec3 vd = normalize((INV_VIEW_MATRIX * vec4(VERTEX, 0.0)).xyz); float gz = pow(1.0 - clamp(-vd.y, 0.0, 1.0), 5.0); vec3 d = reflect(vd, normalize(vec3((m.r - 0.5) * 0.16 * (1.0 - pud), 1.0, (m.b - 0.5) * 0.16 * (1.0 - pud)))); d.y = abs(d.y) + 0.01 + 0.10 * (1.0 - pud);
			vec4 cm = car_mirror(wpos, SCREEN_UV, vec2(0.0), mix(0.078, PUDDLE, pud), FRAGCOORD.xy); float wu = wt * up; RADIANCE = mix(RADIANCE, vec4(gi_reflect_local(wpos, normalize(d), mix(0.26, 0.15, pud)) * mix(mix(0.80, 1.7, gz), 1.1, pud) * (1.0 - cm.a), 1.0), wu); EMISSION += cm.rgb * wu * mix(mix(0.20, 0.52, gz), 0.40, pud);
		}
		if (night > 0.3 && wpos.z > 700.0 && wpos.y > 24.0 && abs(COLOR.r - 0.78) < 0.004 && abs(COLOR.b - 0.77) < 0.004) { float h = wpos.y - 28.0; EMISSION += (ALBEDO + 0.02) * bridge_show(wpos, sig_time) * (2.3 * exp(-max(h, 0.0) / 20.0) + 0.24 + 0.5 * smoothstep(60.0, 74.0, h)) * (0.45 + 0.55 * abs(gn.x)) * (0.6 + 0.5 * m.g); }
	}
	HAZE
}

#include "light.gdshaderinc"
