shader_type spatial;
render_mode cull_back, diffuse_lambert, specular_schlick_ggx;
#define SNOWK 0.0
#define AIRY
#include "lit.gdshaderinc"
#include "mirror.gdshaderinc"
uniform sampler2D alb : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D nrm : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D c1 : source_color, filter_linear_mipmap_anisotropic, repeat_enable; uniform sampler2D c2 : source_color, filter_linear_mipmap_anisotropic, repeat_enable; uniform sampler2D n1 : hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable; uniform sampler2D n2t : hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable; uniform int hq = 1;
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
uniform sampler2D seal_tex : hint_default_black, filter_linear_mipmap_anisotropic, repeat_enable;   // bitumen seams, open cracks
uniform sampler2D groundmap : filter_linear, repeat_disable;
varying vec3 wpos; varying flat vec2 ty; varying vec3 gi;
instance uniform int gi_off = 0;
void vertex() { gi = gi_vertex(gi_off, VERTEX_ID); wpos = VERTEX; ty = UV2; TANGENT = vec3(1.0, 0.0, 0.0); BINORMAL = vec3(0.0, 0.0, -1.0); }
float line(float x, float c, float w, float a) { return clamp((w - abs(x - c)) / a + 0.5, 0.0, 1.0); }
float dash(float s, float per, float on, float a) { float m = mod(s, per); return clamp(min(m, on - m) / a + 0.5, 0.0, 1.0); }
float ripple(vec2 p, float t) {
	vec2 c = floor(p); vec2 f = fract(p) - 0.5; float h = hash21(c); float k = fract(t * (0.8 + h * 0.5) + h * 7.0);
	vec2 o = (vec2(fract(h * 13.7), fract(h * 71.3)) - 0.5) * 0.5; float r = length(f - o); return sin((r - k * 0.45) * 60.0) * smoothstep(0.06, 0.0, abs(r - k * 0.45)) * (1.0 - k);
}
void fragment() {
	int id = int(ty.x + 0.5); float u = abs(UV.x), s = UV.y; float dist = length(VERTEX);
	// asphalt: fine grain x real cracked / patched surfaces, mixed over the city so no two streets look the same
	vec2 wuv = wpos.xz * 0.40; vec4 g = texture(alb, wuv);
	vec3 ns = texture(noise_tex, wpos.xz * 0.012).rgb; vec3 n2 = texture(noise_tex, wpos.xz * 0.11).rgb; vec3 nb = texture(noise_tex, wpos.xz * 0.0031 + 0.37).rgb;
	vec2 muv = (id > 0 ? vec2(UV.x, UV.y) : wpos.xz) / 11.0; vec4 a1 = texture(c1, muv); vec4 a2 = texture(c2, muv * 0.93 + 0.31);
	float kp = smoothstep(0.40, 0.56, nb.g + (ns.b - 0.5) * 0.35); float fresh = id == 4 ? 0.62 : smoothstep(0.50, 0.72, nb.r + (ns.r - 0.5) * 0.3) * 0.75;
	vec4 mc4 = mix(a1, a2, kp); float ml = dot(mc4.rgb, vec3(0.333)); { float lo = dot(mix(textureLod(c1, muv, 5.0).rgb, textureLod(c2, muv * 0.93 + 0.31, 5.0).rgb, kp), vec3(0.333)); float br = smoothstep(1.12, 1.55, ml / max(lo, 0.005)); mc4.rgb *= mix(1.0, 0.50 * lo / max(ml, 0.005), br); ml = dot(mc4.rgb, vec3(0.333)); } vec3 mcol = mix(mix(mc4.rgb, vec3(0.056, 0.057, 0.058), 0.42), vec3(0.050, 0.052, 0.053), fresh);
	vec3 c = mcol * (g.rgb / 0.052) * mix(0.86, 1.22, ns.r) * mix(1.0, 0.88, n2.g); c = mix(c, vec3(dot(c, vec3(0.333))) * mix(vec3(0.97, 1.0, 1.04), vec3(1.05, 1.0, 0.94), nb.b), 0.72) * 0.74;
	float mac = clamp(ml * 9.0, 0.0, 1.0); float rough = clamp(mix(mc4.a, 0.78, fresh) * 1.05 + (g.a - 0.6) * 0.35, 0.3, 1.0);
	float mk = 0.0; float yel = 0.0; float aw = max(fwidth(UV.x) * 1.2, 0.006); float as = max(fwidth(UV.y) * 1.2, 0.01);
	float trk = 0.0;
	if (id == 1) {
		float l = (u - 1.95) / 3.55; trk = (l > 0.0 && l < 3.0) ? 1.0 - smoothstep(0.05, 0.20, abs(abs(fract(l) - 0.5) - 0.235)) : 0.0;
		mk = max(line(u, 1.98, 0.075, aw), line(u, 12.45, 0.075, aw)); mk = max(mk, max(line(u, 5.5, 0.065, aw), line(u, 9.05, 0.065, aw)) * dash(s, 9.0, 3.0, as));
	} else if (id == 2) {
		float l = u / 3.3; trk = l < 2.0 ? 1.0 - smoothstep(0.05, 0.20, abs(abs(fract(l) - 0.5) - 0.24)) : 0.0;
		yel = line(u, 0.13, 0.055, aw); mk = max(yel, line(u, 3.4, 0.06, aw) * dash(s, 9.0, 3.0, as));
		mk = max(mk, line(u, 6.72, 0.05, aw)); mk = max(mk, step(6.7, u) * step(u, 8.75) * dash(s + 0.0, 6.1, 0.1, as));
	} else if (id == 3) {
		float l = u / 4.2; trk = l < 1.0 ? 1.0 - smoothstep(0.05, 0.22, abs(abs(l - 0.5) - 0.2)) : 0.0;
		mk = line(u, 0.0, 0.06, aw) * dash(s, 6.0, 2.5, as); mk = max(mk, line(u, 4.25, 0.05, aw)); mk = max(mk, step(4.2, u) * step(u, 6.3) * dash(s, 6.1, 0.1, as));
	} else if (id == 4) {
		float l = (u - 0.9) / 3.7; trk = (l > 0.0 && l < 3.0) ? 1.0 - smoothstep(0.05, 0.20, abs(abs(fract(l) - 0.5) - 0.23)) : 0.0;
		yel = line(u, 0.95, 0.085, aw); mk = max(yel, line(u, 11.95, 0.085, aw)); mk = max(mk, max(line(u, 4.6, 0.075, aw), line(u, 8.28, 0.075, aw)) * dash(s, 12.0, 4.0, as));
	}
	float lane = id == 2 ? 3.3 : (id == 3 ? 4.2 : 3.6); float cl = id > 0 ? abs(fract(u / lane) - 0.5) : 0.5; float oil = (1.0 - smoothstep(0.02, 0.16, cl)) * smoothstep(0.35, 0.75, n2.r * 0.6 + ns.g * 0.5);
	c *= 1.0 - 0.24 * trk * smoothstep(0.15, 0.65, ns.b * 0.6 + n2.b * 0.4); c *= 1.0 - 0.30 * oil; rough -= 0.15 * trk + 0.16 * oil;
	// laid in stretches by different crews: tone changes from joint to joint, paver seams between the lanes
	if (id > 0) { float sg = s / 74.0 + 0.3 * sin(s * 0.0047); float si = floor(sg), sf = (sg - si) * 74.0; float ln = floor(UV.x / lane); float g0 = hash21(vec2(si, float(id) + 11.0)), g1 = hash21(vec2(si + ln * 3.0, 41.0)); c *= mix(0.84, 1.13, g0) * mix(0.93, 1.07, g1); rough += (g0 - 0.5) * 0.08; float jt = 1.0 - smoothstep(0.012, 0.022 + as, abs(sf - 0.4) + (n2.r - 0.5) * 0.02); c *= 1.0 - 0.45 * jt * clamp(0.05 / as, 0.2, 1.0); float jm = 1.0 - smoothstep(0.008, 0.02 + aw, abs(fract(UV.x / lane + 0.5 + 0.06 / lane) - 0.5) * lane + (n2.g - 0.5) * 0.03); c *= 1.0 - 0.36 * jm * smoothstep(0.35, 0.6, nb.r + n2.b * 0.3) * clamp(0.04 / aw, 0.2, 1.0); }
	// sealed cracks
	vec2 suv = id > 0 ? vec2(UV.x, s) : wpos.xz; float tj = floor(suv.y / 24.0); float th = hash21(vec2(tj, float(id) + 3.7)); vec2 sq = vec2(suv.x * (th > 0.5 ? 1.0 : -1.0) + th * 24.0, suv.y) / 24.0; float ty0 = (suv.y / 24.0 - tj) * 24.0; float jo = smoothstep(0.0, 0.9, min(ty0, 24.0 - ty0));
	vec3 sk = textureGrad(seal_tex, sq, dFdx(suv) / 24.0, dFdy(suv) / 24.0).rgb * jo; float old = (1.0 - fresh) * smoothstep(0.40, 0.58, nb.b); float seal = sk.r * old; float crk = sk.g * (1.0 - fresh) * smoothstep(0.38, 0.60, nb.g * 0.6 + ns.r * 0.4); c = mix(c, vec3(0.014) + g.rgb * 0.10, seal * 0.88); rough = mix(rough, 0.62, seal); c *= 1.0 - 0.72 * crk;
	// utility cuts: rectangles of newer or older asphalt with a sealed seam around them, and rubber laid down where people brake
	vec2 pc = id > 0 ? vec2(UV.x, s) : wpos.xz * mat2(vec2(0.96, 0.28), vec2(-0.28, 0.96)); vec2 cs = id > 0 ? vec2(lane, 13.0) : vec2(9.0, 11.0); vec2 cq = pc / cs; vec2 ci = floor(cq); float ch = hash21(ci + 17.3 * float(id));
	if (ch > 0.80) {
		float h2 = hash21(ci + 5.1), h3 = hash21(ci + 9.7); vec2 a0 = vec2(0.06 + 0.26 * h2, 0.10 + 0.30 * h3); vec2 a1 = a0 + vec2(0.30 + 0.34 * h3, 0.12 + 0.44 * h2); vec2 cd = min(fract(cq) - a0, a1 - fract(cq)) * cs; vec3 jn = texture(noise_tex, wpos.xz * 0.23).rgb; cd += (jn.rg - 0.5) * 0.10; float ce = min(cd.x, cd.y); float fw = max(aw, as) * 0.6 + 0.004;   // cut by hand, not with a ruler
		float inn = smoothstep(-fw, fw, ce); float seam = inn * (1.0 - smoothstep(0.045 - fw, 0.045 + fw, ce)) * clamp(0.03 / fw, 0.0, 1.0) * smoothstep(0.30, 0.52, jn.b + 0.25 * h2); c = mix(c, vec3(mix(0.026, 0.043, h3)) * (0.8 + 4.0 * g.g), inn * 0.62); rough = mix(rough, 0.86, inn * 0.6); c = mix(c, vec3(0.010), seam * 0.9); rough = mix(rough, 0.68, seam);
	}
	float rub = trk * smoothstep(0.50, 0.68, texture(noise_tex, vec2(floor(UV.x / 1.75) * 0.173, s * 0.0052)).r); c *= 1.0 - 0.42 * rub; rough -= 0.06 * rub;
	if (id == 0) {   // junctions: polished arcs of turning tyres in pairs, oil where cars wait, a paler dusty middle
		vec2 q0 = wpos.xz * 0.0105; float f0 = texture(noise_tex, q0).r * 9.0 + wpos.x * 0.021; float gr = max(fwidth(f0), 0.004); float a1 = 1.0 - smoothstep(0.045, 0.045 + gr * 2.0 + 0.05, abs(fract(f0) - 0.5)); float a2 = 1.0 - smoothstep(0.045, 0.045 + gr * 2.0 + 0.05, abs(fract(f0 + 0.24) - 0.5)); float f1 = texture(noise_tex, q0.yx * 1.13 + 0.41).g * 9.0 + wpos.z * 0.023; float a3 = 1.0 - smoothstep(0.045, 0.045 + max(fwidth(f1), 0.004) * 2.0 + 0.05, abs(fract(f1) - 0.5));
		float arcs = max(max(a1, a2) * smoothstep(0.35, 0.65, n2.g), a3 * smoothstep(0.40, 0.66, n2.b)); c *= 1.0 - 0.34 * arcs; rough -= 0.10 * arcs; float dust = smoothstep(0.50, 0.75, ns.g); c = mix(c, vec3(0.105, 0.100, 0.092), dust * 0.30); float drop = smoothstep(0.66, 0.80, n2.r * 0.6 + n2.g * 0.4); c *= 1.0 - 0.35 * drop; rough -= 0.15 * drop;
	}
	float wear = smoothstep(0.22, 0.46, n2.b * 0.50 + n2.r * 0.25 + (1.0 - abs(ml - 0.05) * 14.0) * 0.22);
	mk *= mix(0.25, 1.0, wear) * (1.0 - 0.35 * trk);
	c = mix(c, mix(vec3(0.56, 0.56, 0.54), vec3(0.55, 0.33, 0.045), yel) * mix(0.75, 1.1, g.g * 9.0), mk * 0.92); rough = mix(rough, 0.55, mk);
	float edge = smoothstep(ty.y - 0.9, ty.y - 0.05, u) * step(0.5, float(id)); c *= 1.0 - 0.28 * edge;
	// water
	float pn = ns.g * 0.7 + n2.g * 0.3 + edge * 0.10 - trk * 0.02;
	float wt = wetness * (1.0 - 0.9 * in_tunnel(wpos));
	float dr = 1.0 - wt; float pud = smoothstep(0.15, 0.7, wt) * smoothstep(0.52 + 0.05 * dr * step(0.02, wt), 0.72, pn); float film = wt * smoothstep(-0.25, 0.25, wt * 1.5 - 0.75 + (pn - 0.5 - trk * 0.10 + (n2.r - 0.5) * 0.35) * 1.6 * dr); film = mix(film, min(film * 1.7, 1.0), dr);
	c *= mix(1.0, 0.44, film); rough = mix(rough, 0.30, film * 0.85); rough = mix(rough, 0.13, pud);
	vec3 nm = texture(nrm, wuv).rgb; if (hq > 0) { vec2 mn = mix(texture(n1, muv).rg, texture(n2t, muv * 0.93 + 0.31).rg, kp) - 0.5; nm.xy = clamp(nm.xy + mn * (1.0 - fresh) * 0.24, 0.0, 1.0); } float nd = mix(1.1, 0.35, film) * (1.0 - pud);
	if (rain_amount > 0.01 && pud > 0.05 && dist < 26.0) { vec2 rp = wpos.xz * 3.2; float a = ripple(rp, TIME), b = ripple(rp * 1.37 + 4.1, TIME * 1.13); nm.xy += vec2(dFdx(a + b), dFdy(a + b)) * 0.0 + (a + b) * vec2(0.10, 0.07) * rain_amount; nd = mix(nd, 0.8, pud); }
	NORMAL_MAP = nm; NORMAL_MAP_DEPTH = nd;
	ALBEDO = c; ROUGHNESS = clamp(rough, 0.03, 1.0); SPECULAR = mix(0.42, 0.55, film);
	float gy = textureLod(groundmap, wpos.xz / 2200.0 + 0.5, 0.0).r * 80.0 - 10.0; vec3 gE = mix(gi_ground_at(wpos), gi, smoothstep(1.6, 2.6, abs(wpos.y - gy))); v_sun = sun_static(wpos, vec3(0.0, 1.0, 0.0)); IRRADIANCE = vec4(gE, 1.0); float tn = in_tunnel(wpos); RADIANCE = vec4(gE * mix(1.0, 0.55, tn), mix(0.35 * (1.0 - film), 1.0, tn)); vec3 em = vec3(0.0);
	if (wt > 0.02) {   // wet asphalt: long, smeared mirror images of the street
		vec3 vd = normalize((INV_VIEW_MATRIX * vec4(VERTEX, 0.0)).xyz); vec2 st = normalize(vd.xz + 1e-4); vec3 wn = normalize(vec3((nm.x - 0.5) * 1.4 * nd, 1.0, -(nm.y - 0.5) * 1.4 * nd)); float gz = pow(1.0 - clamp(-vd.y, 0.0, 1.0), 5.0); float rr = mix(mix(0.34, 0.24, gz), 0.15, pud); float sp = mix(0.090, 0.040, pud); vec3 rf = vec3(0.0);
		for (int i = 0; i < 3; i++) { vec3 h = normalize(wn + vec3(st.x, 0.0, st.y) * sp * float(i - 1)); vec3 d = reflect(vd, h); d.y = abs(d.y) + 0.01 + 0.40 * rr; rf += gi_reflect_local(wpos, normalize(d), rr) * (i == 1 ? 0.5 : 0.25); }
		{ vec4 sm = scr_mirror(wpos, reflect(vd, wn), mix(0.10, 0.045, pud)); rf = mix(rf, sm.rgb * mix(1.0, 0.8, pud), sm.a); }
		vec2 tl = (VIEW_MATRIX * vec4(wn - vec3(0.0, 1.0, 0.0), 0.0)).xy; vec4 cm = car_mirror(wpos, SCREEN_UV, tl * mix(0.05, 0.10, pud), mix(0.078, PUDDLE, pud), FRAGCOORD.xy);
		RADIANCE = vec4(rf * mix(mix(0.85, 1.9, gz), mix(1.0, 1.15, gz), pud) * (1.0 - cm.a), max(film, pud)); em += cm.rgb * max(film * film, pud) * mix(mix(0.27, 0.68, gz), mix(0.40, 0.74, gz), pud);   // looking along the street the film of water turns into a mirror
		if (night > 0.01) { float k = 0.0; for (int i = 1; i < 5; i++) { vec3 q = wpos; q.xz += st * float(i) * float(i) * 2.6; k += lamp_at(groundmap, q) / float(i); }
			float fr = 0.03 + 0.97 * pow(1.0 - clamp(-vd.y, 0.0, 1.0), 4.0); em += LAMP_COL * k * fr * (1.0 - cm.a) * night * wt * mix(0.05, 0.22, pud) * (0.6 + 0.8 * n2.r); }
	}
	EMISSION = em + (c + vec3(0.012 * film)) * headbeam(wpos);
	HAZE
}
#include "light.gdshaderinc"
