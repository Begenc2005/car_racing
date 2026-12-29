shader_type spatial;
render_mode specular_schlick_ggx, cull_back;
// Automotive paint for the open world: pigment + metallic flake base under a mirror clearcoat, lit by the baked city light.
#define PAINT
#include "lit.gdshaderinc"
uniform vec3 base_color : source_color = vec3(0.5, 0.0, 0.0);
uniform vec3 edge_color : source_color = vec3(0.1, 0.0, 0.0);
uniform float metallic = 0.55; uniform float roughness = 0.38; uniform float coat = 1.0; uniform float coat_rough = 0.03; uniform float flakes = 0.6; uniform float dirt = 0.0;
uniform sampler2D flake_tex : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
varying vec3 opos; varying vec3 onrm; varying vec3 wp; varying vec4 v_base; varying float v_brough;
uniform vec4 dents[6];   // crash damage: centre and depth of up to six dents
varying float v_scr;
uniform vec3 mud_col : source_color = vec3(0.44, 0.36, 0.27);   // what the wheels threw up on the way
uniform sampler2D skin_a : source_color, filter_linear_mipmap_anisotropic, repeat_enable; uniform sampler2D skin_n : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable; uniform sampler2D skin_r : filter_linear_mipmap, repeat_enable; uniform float skin_on = 0.0;   // painted by hand: own texture, alpha says where the paint shows
#include "trim.gdshaderinc"
void vertex() { opos = VERTEX; v_scr = 0.0;
	for (int i = 0; i < 6; i++) {
		float h = dents[i].w; if (h < 0.004) continue;
		vec3 q = VERTEX - dents[i].xyz; float f = exp(-dot(q, q) * 5.5); if (f < 0.02) continue;
		float w = 1.0 + 0.55 * sin(opos.x * 17.0 + opos.y * 23.0 + float(i) * 2.0) * cos(opos.z * 19.0 - opos.y * 11.0); VERTEX += normalize(vec3(0.0, 0.55, dents[i].z * 0.35) - dents[i].xyz) * h * f * (0.75 + 0.25 * w); NORMAL = normalize(NORMAL - q * 8.0 * h * f + vec3(cos(opos.x * 17.0 + opos.y * 23.0), sin(opos.y * 23.0), sin(opos.z * 19.0)) * h * f * 1.6); v_scr = max(v_scr, f * smoothstep(0.02, 0.09, h)); }
	onrm = NORMAL; wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	float ao = COLOR.r; float ndv = clamp(dot(NORMAL, VIEW), 0.0, 1.0); float fr = pow(1.0 - ndv, 2.5);
	vec3 a = abs(onrm); vec2 fuv = a.x > a.y && a.x > a.z ? opos.zy : (a.y > a.z ? opos.xz : opos.xy);
	float fade = clamp(1.0 - length(VERTEX) * 0.12, 0.0, 1.0); vec3 fl = texture(flake_tex, fuv * 9.0).xyz * 2.0 - 1.0;
	float spark = pow(clamp(normalize(fl + vec3(0.0, 0.0, 0.35)).z, 0.0, 1.0), 6.0);
	vec3 col = mix(base_color, edge_color, fr * 0.8) * mix(1.0, 0.75 + 0.6 * spark, flakes * fade);
	float gn = texture(noise_tex, fuv * 0.6).r; float grime = 0.10 * smoothstep(0.62, 0.10, opos.y) * smoothstep(0.25, 0.7, gn + 0.2); vec4 sk = vec4(0.0, 0.0, 0.0, 1.0);
	if (skin_on > 0.5) { sk = texture(skin_a, UV); col = mix(sk.rgb, col * clamp(dot(sk.rgb, vec3(0.30, 0.59, 0.11)) * 10.5, 0.55, 1.35), sk.a); vec3 tn = texture(skin_n, UV).xyz * 2.0 - 1.0; NORMAL = normalize(TANGENT * tn.x + BINORMAL * tn.y + NORMAL * max(tn.z, 0.2)); ndv = clamp(dot(NORMAL, VIEW), 0.0, 1.0); }
	col = mix(col, vec3(0.13, 0.115, 0.10), grime * 0.7);
	if (dirt > 0.01) {   // dust and mud: thick low down and on the tail, splashes above
		float m = dirt * (smoothstep(0.55 + 0.85 * dirt, 0.12, opos.y) + 0.30 * smoothstep(0.35, 0.8, onrm.z) + 0.10); float sp = gn * 0.55 + texture(noise_tex, fuv * 2.9 + 0.37).g * 0.45; float mu = smoothstep(0.50, 0.72, sp * 0.9 + m * 0.72 - 0.25); float fine = dirt * 0.30 * (0.35 + 0.65 * smoothstep(0.0, 0.7, onrm.y));
		vec3 mc = mix(mud_col, mud_col * 0.38, wetness * 0.8); mu = max(mu * 0.93, fine); col = mix(col, mc * (0.75 + 0.5 * sp), mu); grime = max(grime, mu); }
	float scr = smoothstep(0.66, 0.84, v_scr * 0.75 + texture(noise_tex, fuv * vec2(0.9, 5.0)).g * 0.55); col = mix(col, vec3(0.10, 0.10, 0.105), scr * 0.75);
	vec3 tr = trim_at(opos, onrm); col = mix(col, vec3(0.007), tr.r); col = mix(col, vec3(0.42, 0.008, 0.006), tr.b); col *= 1.0 - 0.9 * tr.g;
	if (wetness > 0.01) {   // rain on wax: beads everywhere, runs creeping down the sides
		float dv = length(VERTEX); float nk = (1.0 - smoothstep(4.5, 13.0, dv)) * coat * wetness;
		if (nk > 0.01) {
			vec2 g = fuv * 46.0; vec2 ci = floor(g); float h = hash21(ci); vec2 fc2 = fract(g) - 0.5 - (vec2(h, fract(h * 37.7)) - 0.5) * 0.55; float rr = mix(0.10, 0.34, fract(h * 91.3)); float l = length(fc2); vec2 bn = step(0.30, h) * (1.0 - smoothstep(rr * 0.7, rr, l)) * fc2 / rr;
			vec2 g2 = vec2(fuv.x * 17.0, fuv.y * 3.1); float lane = floor(g2.x); float h2 = hash21(vec2(lane, 5.0)); float yy = g2.y + TIME * mix(0.12, 0.45, h2) + h2 * 9.0; float hd = hash21(vec2(lane, floor(yy))); float fy = fract(yy); float fx = fract(g2.x) - 0.5 + 0.18 * sin(yy * 9.0 + h2 * 30.0); float run = step(0.55, hd) * a.x * smoothstep(0.0, 0.05, fy) * (1.0 - smoothstep(0.05, 0.95, fy)); bn.x += fx * 6.0 * run * (1.0 - smoothstep(0.08, 0.16, abs(fx)));
			vec3 on = a.x > a.y && a.x > a.z ? vec3(0.0, bn.y, bn.x) : (a.y > a.z ? vec3(bn.x, 0.0, bn.y) : vec3(bn.x, bn.y, 0.0)); NORMAL = normalize(NORMAL + (VIEW_MATRIX * MODEL_MATRIX * vec4(on, 0.0)).xyz * 0.85 * nk);
		}
	}
	vec3 wn = (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz; vec3 rd = (INV_VIEW_MATRIX * vec4(reflect(-VIEW, NORMAL), 0.0)).xyz; float cq = coat * mix(0.10, 1.0, sk.a); float m = metallic * sk.a * (1.0 - grime) * (1.0 - max(tr.r, tr.b)) * (1.0 - tr.g);
	v_sun = sun_static(wp, wn); v_base = vec4(col, m); v_brough = mix(mix(mix(0.35, 0.95, texture(skin_r, UV).g), roughness, sk.a), 0.88, grime);
	vec3 dn1 = dFdx(NORMAL), dn2 = dFdy(NORMAL); float sv = min((dot(dn1, dn1) + dot(dn2, dn2)) * 0.6, 0.22);   // tight curves and panel gaps would glitter, their highlights are widened instead
	ALBEDO = col * (1.0 - 0.75 * m); METALLIC = 0.0; SPECULAR = mix(0.5, 0.85, cq) * (1.0 - tr.g); ROUGHNESS = sqrt(pow(mix(mix(v_brough, mix(coat_rough, 0.35, grime), cq), 0.6, scr), 2.0) + sv); v_brough = sqrt(v_brough * v_brough + sv);
	vec3 gE = gi_cube(wp, wn) * ao; IRRADIANCE = vec4(gE, 1.0);
	float occ = mix(0.35, 1.0, ao) * (1.0 - 0.85 * tr.g); vec3 rf = gi_reflect(rd, mix(v_brough, 0.02 + sv, cq * (1.0 - grime))); { vec4 sm = scr_mirror(wp, rd, 0.02 + sv); rf = mix(rf, sm.rgb, sm.a); } RADIANCE = vec4(rf * occ, 1.0);
	float fc = cq * (1.0 - 0.9 * grime) * (0.068 + 0.932 * pow(1.0 - ndv, 5.0)); EMISSION = gi_reflect(rd, clamp(v_brough + 0.15, 0.0, 1.0)) * col * m * occ * (1.0 - fc) * mix(1.35, 0.80, clamp(dot(col, vec3(0.45)), 0.0, 1.0));
	HAZE
}
#include "light.gdshaderinc"
