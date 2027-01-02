shader_type spatial;
render_mode cull_back, diffuse_lambert, specular_schlick_ggx;
#define SNOWK 0.0
#define NO_CANOPY
#define AIRY
#include "lit.gdshaderinc"
#include "mirror.gdshaderinc"
#include "land_ground.gdshaderinc"
// country roads: real worn asphalt in three qualities and gravel, painted lines, ruts, repairs, loose stones on the shoulder, water that stands where the road is low
uniform sampler2DArray ra : source_color, filter_linear_mipmap_anisotropic, repeat_enable;   // 0 fresh 1 worn 2 pale 3 patched 4 gravel 5 stony 6 whole road from above
uniform sampler2DArray rn : hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D seal_tex : hint_default_black, filter_linear_mipmap_anisotropic, repeat_enable;
varying vec3 wpos; varying vec3 gnrm;
void vertex() { wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; gnrm = NORMAL; }
float line(float x, float c, float w, float a) { return clamp((w - abs(x - c)) / a + 0.5, 0.0, 1.0); }
float dash(float s, float per, float on, float a) { float m = mod(s, per); return clamp(min(m, on - m) / a + 0.5, 0.0, 1.0); }
float ripple(vec2 p, float t) { vec2 c = floor(p); vec2 f = fract(p) - 0.5; float h = hash21(c); float k = fract(t * (0.8 + h * 0.5) + h * 7.0); vec2 o = (vec2(fract(h * 13.7), fract(h * 71.3)) - 0.5) * 0.5; float r = length(f - o); return sin((r - k * 0.45) * 60.0) * smoothstep(0.06, 0.0, abs(r - k * 0.45)) * (1.0 - k); }
vec3 nmix(vec3 n, vec4 t, float s, vec2 d) { vec2 q = (t.rg * 2.0 - 1.0) * s; return normalize(n + vec3(d.x * q.x - d.y * q.y, 0.0, -d.y * q.x - d.x * q.y)); }   // d = direction in which the texture's u runs
void fragment() {
	float dist = length(VERTEX); int id = int(UV2.y + 0.5); float ed = UV2.x, u = UV.x, s = UV.y; bool plate = abs(u) > 50.0; float hw = COLOR.b * 10.0; float tun = COLOR.g; vec3 wn = normalize(gnrm);
	vec3 ns = texture(noise_tex, wpos.xz * 0.012).rgb, n2 = texture(noise_tex, wpos.xz * 0.11).rgb, nb = texture(noise_tex, wpos.xz * 0.0031 + 0.37).rgb; vec2 dx = dFdx(wpos.xz), dy = dFdy(wpos.xz);
	vec3 c; vec3 n = wn; float rough, ao = 1.0, relief = 0.5; float mk = 0.0, yel = 0.0; float aw = max(fwidth(ed) * 1.2, 0.006), as = plate ? 0.02 : max(fwidth(s) * 1.2, 0.01); float trk = 0.0, crk = 0.0, verge = 0.0; float far = smoothstep(16.0, 90.0, dist);
	float eN = ed + (n2.r - 0.5) * 0.34 + (texture(noise_tex, wpos.xz * 0.7).g - 0.5) * 0.16;   // broken edge
	float on = smoothstep(-0.03, 0.05, id == 3 ? 1.0 : eN + 0.10 + (id == 0 ? 0.12 : 0.0)); vec2 rd = plate ? vec2(1.0, 0.0) : normalize(vec2(dFdx(u) * dy.y - dFdy(u) * dx.y, dFdy(u) * dx.x - dFdx(u) * dy.x) + 1e-9); vec2 al = plate ? wpos.xz : vec2(u, s); vec2 adx = plate ? dx : dFdx(al), ady = plate ? dy : dFdy(al);
	if (id == 3) {   // gravel: two firm wheel tracks, loose stones between and beside them
		vec4 a = textureGrad(ra, vec3(al * 0.47, 4.0), adx * 0.47, ady * 0.47), b = textureGrad(ra, vec3(al * 0.45 + 0.3, 5.0), adx * 0.45, ady * 0.45); vec4 an = textureGrad(rn, vec3(al * 0.47, 4.0), adx * 0.47, ady * 0.47), bn = textureGrad(rn, vec3(al * 0.45 + 0.3, 5.0), adx * 0.45, ady * 0.45);
		b.rgb = mix(b.rgb, a.rgb * (dot(b.rgb, vec3(0.333)) / max(dot(a.rgb, vec3(0.333)), 0.03)), 0.55) * vec3(1.04, 1.0, 0.95);     // both come out of the same pit
		float uo = u + (texture(noise_tex, vec2(s * 0.0043, 0.31)).r - 0.5) * 1.7; float tw = min(abs(abs(uo) - 0.84), abs(abs(uo) - 2.35) * 1.3 + 0.22);      // everybody follows the same two ruts, a fainter pair beside them
		float t = plate ? 0.5 : 1.0 - smoothstep(0.10, 0.98, tw + (n2.g - 0.5) * 0.75 + (ns.r - 0.5) * 0.45); float loose = smoothstep(0.22, 0.86, 1.0 - t + (b.a - 0.5) * 0.55 + (ns.g - 0.5) * 0.5); c = mix(a.rgb * vec3(1.0, 0.98, 0.94), b.rgb, loose) * mix(0.62, 0.95, ns.r); c = mix(vec3(dot(c, vec3(0.333))), c, 0.86); rough = mix(0.86, 0.95, loose); n = nmix(n, mix(an, bn, loose), (1.0 - far * 0.6) * mix(0.8, 1.15, loose), rd); relief = mix(a.a, b.a, loose); ao = mix(an.a, bn.a, loose); trk = t; float mid = plate ? 0.0 : smoothstep(0.42, 0.0, abs(uo) + (n2.r - 0.5) * 0.5) * smoothstep(0.46, 0.66, ns.b); c = mix(c, vec3(0.075, 0.085, 0.030) * (0.6 + b.a), mid * 0.75);
	} else {
		float base = id == 0 ? 0.0 : (id == 1 ? 2.0 : 1.0); vec4 a = textureGrad(ra, vec3(al * 0.33, base), adx * 0.33, ady * 0.33), an = textureGrad(rn, vec3(al * 0.33, base), adx * 0.33, ady * 0.33); float ka = smoothstep(0.44, 0.60, nb.g + (ns.b - 0.5) * 0.4); vec4 b = textureGrad(ra, vec3(al * 0.41 + 0.2, 1.0), adx * 0.41, ady * 0.41), bn = textureGrad(rn, vec3(al * 0.41 + 0.2, 1.0), adx * 0.41, ady * 0.41); a = mix(a, b, ka * 0.8); an = mix(an, bn, ka * 0.8);
		vec4 big = texture(ra, vec3(al * vec2(0.031, 0.031), 6.0)); c = a.rgb * mix(0.70, 1.32, clamp(dot(big.rgb, vec3(3.3)), 0.0, 1.0)); float old = id == 0 ? 0.15 : (id == 1 ? 0.55 : 0.85);
		float kp = smoothstep(0.60, 0.72, nb.r + (ns.g - 0.5) * 0.35 + old * 0.10); if (kp > 0.01 && id > 0) { vec4 p = textureGrad(ra, vec3(al * 0.23, 3.0), adx * 0.23, ady * 0.23); c = mix(c, p.rgb * 1.05, kp * 0.75); an = mix(an, textureGrad(rn, vec3(al * 0.23, 3.0), adx * 0.23, ady * 0.23), kp); }
		c = mix(c, vec3(dot(c, vec3(0.333))) * mix(vec3(0.98, 1.0, 1.03), vec3(1.04, 1.0, 0.95), nb.b), 0.75) * mix(0.85, 1.18, ns.r) * (id == 0 ? 0.78 : (id == 1 ? 0.92 : 1.0)); c = min(c, vec3(0.080) + c * 0.42); rough = clamp(0.70 + (an.b - 0.5) * 0.4, 0.5, 0.95); n = nmix(n, an, (1.0 - far * 0.75) * 0.85, rd); ao = an.a; relief = a.a;
		float lanes = id == 0 ? 4.0 : 2.0; float lw = (hw - 0.55) * 2.0 / lanes;
		if (!plate) {
			float l = abs(fract(abs(u) / lw) - 0.5) * lw; trk = 1.0 - smoothstep(0.16, 0.46, abs(l - 0.80)); float oil = (1.0 - smoothstep(0.1, 0.5, l)) * smoothstep(0.35, 0.75, n2.r * 0.6 + ns.g * 0.5); float tb = trk * smoothstep(0.18, 0.62, ns.b * 0.6 + n2.r * 0.4); c *= (1.0 - 0.21 * tb) * (1.0 - 0.24 * oil); rough -= 0.15 * tb + 0.08 * oil; relief = mix(relief, relief * 0.6 + 0.2, tb);
			// sealed cracks and open ones, tiled along the road and mirrored at random
			float tj = floor(s / 24.0); float th = hash21(vec2(tj, float(id) + 3.7)); vec2 sq = vec2(u * (th > 0.5 ? 1.0 : -1.0) + th * 24.0, s) / 24.0; float t0 = (s / 24.0 - tj) * 24.0; vec3 sk = textureGrad(seal_tex, sq, adx / 24.0, ady / 24.0).rgb * smoothstep(0.0, 0.9, min(t0, 24.0 - t0)); float seal = sk.r * smoothstep(0.35, 0.55, nb.b + old * 0.15); crk = sk.g * smoothstep(0.35, 0.60, nb.g * 0.5 + old * 0.35); c = mix(c, vec3(0.020) + a.rgb * 0.18, seal * 0.70); rough = mix(rough, 0.55, seal); c *= 1.0 - 0.55 * crk;
			// repairs: rectangles cut by hand
			vec2 cs = vec2(lw, 15.0); vec2 cq = vec2(u, s) / cs; vec2 ci = floor(cq); float ch = hash21(ci + 17.3 * float(id)); if (ch > 0.90 - old * 0.10) { float h2 = hash21(ci + 5.1), h3 = hash21(ci + 9.7); vec2 a0 = vec2(0.06 + 0.26 * h2, 0.10 + 0.30 * h3); vec2 a1 = a0 + vec2(0.34 + 0.34 * h3, 0.10 + 0.44 * h2); vec2 cd = min(fract(cq) - a0, a1 - fract(cq)) * cs + (texture(noise_tex, wpos.xz * 0.23).rg - 0.5) * 0.12; float ce = min(cd.x, cd.y); float fw = max(aw, as) * 0.6 + 0.004; float inn = smoothstep(-fw, fw, ce); float sw = 0.010 + 0.028 * smoothstep(0.35, 0.7, n2.g); float seam = inn * (1.0 - smoothstep(sw - fw * 0.7, sw + fw, ce)) * clamp(0.035 / max(fw, 0.012), 0.25, 1.0); vec4 pf = textureGrad(ra, vec3(al * 0.62 + h2, h3 > 0.5 ? 0.0 : 1.0), adx * 0.62, ady * 0.62); vec3 pc = vec3(dot(pf.rgb, vec3(0.333))) * mix(0.62, 1.05, h2) * mix(vec3(0.97, 1.0, 1.04), vec3(1.03, 1.0, 0.95), h3); c = mix(c, pc, inn * 0.88); rough = mix(rough, mix(0.62, 0.86, h3), inn); c = mix(c, vec3(0.018), seam * 0.62 * smoothstep(0.25, 0.5, n2.b)); rough = mix(rough, 0.55, seam * 0.5); }
			// the road was laid in stretches, each from another lorry and another year; paver joint down the middle
			if (id > 0) { float sg = s / 118.0 + 0.35 * sin(s * 0.0031); float si = floor(sg), sf = (sg - si) * 118.0; float g0 = hash21(vec2(si, float(id) + 11.0)), gl = hash21(vec2(si, 41.0 + step(0.0, u))); c *= mix(0.80, 1.16, g0) * mix(0.95, 1.05, gl); rough += (g0 - 0.5) * 0.10; float jt = 1.0 - smoothstep(0.012, 0.022 + as, abs(sf - 0.4) + (n2.r - 0.5) * 0.02); c *= 1.0 - 0.45 * jt * clamp(0.05 / as, 0.2, 1.0); float jm = 1.0 - smoothstep(0.008, 0.02 + aw, abs(u + 0.14 + (n2.g - 0.5) * 0.05)); c *= 1.0 - 0.40 * jm * smoothstep(0.35, 0.6, nb.r + n2.b * 0.3) * clamp(0.04 / aw, 0.2, 1.0); }
			// skid marks laid down in the bends
			float rub = COLOR.r * smoothstep(0.50, 0.66, texture(noise_tex, vec2(floor(u / 0.9) * 0.173, s * 0.0061)).r) * (1.0 - smoothstep(0.10, 0.34, abs(l - 0.80))); c *= 1.0 - 0.50 * rub; rough -= 0.06 * rub;
			// paint
			float au = abs(u); float aU = max(fwidth(u) * 1.2, 0.006); float nop = smoothstep(0.30, 0.42, COLOR.r);
			if (id == 0) { mk = max(line(ed, 0.42, 0.075, aU), line(au, lw, 0.06, aU) * dash(s, 12.0, 4.0, as)); mk = max(mk, line(au, 0.15, 0.06, aU)); }
			else if (id == 1) { mk = line(ed, 0.30, 0.055, aU); float dsh = line(u, 0.0, 0.055, aU) * dash(s, 9.0, 3.0, as); mk = max(mk, mix(dsh, line(au, 0.11, 0.05, aU), step(0.5, nop))); }
			else { mk = line(ed, 0.24, 0.045, aU) * step(0.25, nb.r); mk = max(mk, line(u, 0.0, 0.05, aU) * mix(dash(s, 6.0, 3.0, as), 1.0, step(0.5, nop))); }
		} else { mk = line(ed, 0.30, 0.055, aw); vec2 q0 = wpos.xz * 0.0105; float f0 = texture(noise_tex, q0).r * 9.0 + wpos.x * 0.021; float gr = max(fwidth(f0), 0.004); float a1 = 1.0 - smoothstep(0.045, 0.045 + gr * 2.0 + 0.05, abs(fract(f0) - 0.5)); c *= 1.0 - 0.30 * a1 * smoothstep(0.35, 0.65, n2.g); }
		float wear = smoothstep(0.20, 0.46, n2.b * 0.5 + n2.r * 0.25 + a.a * 0.25); mk *= mix(0.30, 1.0, wear) * (1.0 - 0.4 * crk); c = mix(c, vec3(0.60, 0.60, 0.57) * mix(0.72, 1.05, a.a), mk * 0.92); rough = mix(rough, 0.55, mk);
		// dust, needles and leaves gather where nobody drives
		float grime = (1.0 - smoothstep(0.05, 0.75, ed + (n2.g - 0.5) * 0.5)) * (id == 0 ? 0.35 : 0.75) + (plate ? 0.0 : 0.25 * smoothstep(0.35, 0.0, abs(u)) * smoothstep(0.5, 0.7, ns.b)); c = mix(c, vec3(0.120, 0.098, 0.066) * (0.55 + 0.7 * n2.b), grime * (1.0 - tun) * 0.75); rough = mix(rough, 0.92, grime);
	}
	// shoulder: stones pressed into earth, then the verge
	if (on < 0.995 || (id == 3 && ed < 0.3)) {
		vec4 a = textureGrad(ra, vec3(wpos.xz * 0.40, 5.0), dx * 0.40, dy * 0.40), an = textureGrad(rn, vec3(wpos.xz * 0.40, 5.0), dx * 0.40, dy * 0.40); vec3 sc = a.rgb * mix(0.62, 0.95, n2.g); vec3 sn = nmix(wn, an, 1.0 - far * 0.6, vec2(1.0, 0.0)); float sr = 0.93, so = an.a;
		float kg = smoothstep(0.25, 1.05, -ed + (n2.b - 0.5) * 0.9 + (a.a - 0.5) * -0.4 + (ns.g - 0.5) * 0.8); if (kg > 0.01) { Ground g = ground(wpos, wn, dist); sc = mix(sc, g.c, kg); sn = normalize(mix(sn, g.n, kg)); sr = mix(sr, g.rough, kg); so = mix(so, g.ao, kg); }
		float k = id == 3 ? 1.0 - smoothstep(-0.35, 0.15, ed + (n2.r - 0.5) * 0.6) : 1.0 - on; verge = k * kg; c = mix(c, sc, k); n = normalize(mix(n, sn, k)); rough = mix(rough, sr, k); ao = mix(ao, so, k); mk *= 1.0 - k; trk *= 1.0 - k;
		if (id < 3) c *= 1.0 - 0.45 * (1.0 - smoothstep(0.0, 0.10, abs(eN + 0.10))) * (1.0 - far);
	}
	if (id == 3 && track_p.w > 0.5 && winter.y < 0.01 && dist < 70.0) print_lay(c, n, rough, ao, wpos, 0.55, dist, wetness);
	float icy = 0.0; if (winter.y > 0.01 && tun < 0.5) {      // driven snow: pressed grey where the wheels run, white between them, a bank along the edge, bare ice where water froze
		float st1 = texture(noise_tex, vec2(u * 0.37, s * 0.019)).r, st2 = texture(noise_tex, vec2(u * 2.3 + 0.4, s * 0.061)).g, st3 = texture(noise_tex, vec2(u * 0.11, s * 0.0047)).b;      // smears along the road, fine and broad
		float ln = id == 0 ? 4.0 : 2.0; float lw2 = (hw - 0.55) * 2.0 / ln; float l2 = id == 3 ? min(abs(abs(u) - 0.84), 2.0) : abs(abs(fract(abs(u) / lw2) - 0.5) * lw2 - 0.80); float drv = 1.0 - smoothstep(0.06, 0.66, l2 + (st1 - 0.5) * 0.85 + (st2 - 0.5) * 0.42 + (n2.g - 0.5) * 0.34);
		float edge = 1.0 - smoothstep(0.10, 1.35, ed + (n2.g - 0.5) * 0.9 + (ns.r - 0.5) * 0.8); vec3 q = rut(wpos.xz, dist); float worn = smoothstep(0.38, 0.62, st3 * 0.55 + nb.b * 0.45 + (st1 - 0.5) * 0.25);      // some stretches are driven down to the road, others are only pressed hard
		float k = winter.y * (0.86 + 0.50 * edge) - drv * mix(0.10, 0.62, worn) * (1.0 - edge) - (1.0 - edge) * smoothstep(0.52, 0.80, st2 * 0.5 + st1 * 0.5) * 0.24 * worn - q.x * 0.20; float cov = smoothstep(0.34, 0.62, k + (0.5 - relief) * 0.22 + (n2.b - 0.5) * 0.30 + (texture(noise_tex, wpos.xz * 2.7).r - 0.5) * 0.24 * (1.0 - far));
		float pnn = ns.g * 0.7 + n2.g * 0.3; icy = winter.z * smoothstep(0.545, 0.615, pnn) * smoothstep(-0.1, 0.4, ed) * (1.0 - 0.55 * cov); float pressk = clamp(drv * 0.85 + (st1 - 0.42) * 0.9 + (st2 - 0.5) * 0.5 + q.x, 0.0, 1.0) * (1.0 - edge); vec3 w = texture(noise_tex, wpos.xz * 0.9).rgb; vec3 w2 = mix(texture(noise_tex, wpos.xz * 4.3).rgb, texture(noise_tex, wpos.zx * 15.0 + 0.3).rgb, 0.45 * (1.0 - smoothstep(4.0, 18.0, dist)));
		float lip = cov * (1.0 - cov) * 4.0; vec3 pk = mix(vec3(0.70, 0.725, 0.765), vec3(0.385, 0.395, 0.410), pressk) * mix(0.84, 1.06, w.g) * mix(0.90, 1.06, w2.g); pk *= mix(vec3(1.0), vec3(0.80, 0.755, 0.69), clamp(0.75 * smoothstep(0.40, 0.75, n2.r * 0.5 + st2 * 0.5) * (1.0 - 0.6 * edge) + lip * 0.55 * (1.0 - edge), 0.0, 1.0));
		vec3 sn = normalize(wn + vec3((w.r - 0.5) * 0.46 + (w2.r - 0.5) * 0.55 + q.y * 1.8, 0.0, (w.b - 0.5) * 0.46 + (w2.b - 0.5) * 0.55 + q.z * 1.8) * (1.0 - far * 0.75) * mix(1.0, 0.55, pressk));
		c = mix(c * mix(1.0, 0.55, smoothstep(0.1, 0.8, drv) * (1.0 - cov)), pk, cov); n = normalize(mix(n, sn, cov)); rough = mix(mix(rough, 0.42, 0.7 * (1.0 - cov) * drv), mix(0.80, 0.50, pressk), cov); ao = mix(ao, 1.0 - 0.25 * lip, cov * 0.8); mk *= 1.0 - cov; c = mix(c, c * 0.55 + vec3(0.030, 0.036, 0.044), icy * 0.85); rough = mix(rough, 0.10, icy); n = normalize(mix(n, wn, icy * 0.85)); verge = max(verge, cov * 0.8 * (1.0 - icy)); }
	// water: film everywhere, puddles where the noise of the surface is low (tyres feel the same map, see wet.gd)
	float pn = ns.g * 0.7 + n2.g * 0.3 + (1.0 - smoothstep(0.0, 0.9, ed)) * 0.08 + trk * 0.035; float wt = wetness * (1.0 - 0.96 * tun); float dr = 1.0 - wt; float pud = smoothstep(0.15, 0.7, wt) * smoothstep(0.52 + 0.05 * dr, 0.66 + 0.05 * dr, pn) * smoothstep(-0.9, 0.1, ed); if (id == 3) pud = smoothstep(0.15, 0.7, wt) * smoothstep(0.50, 0.60, pn + (0.5 - relief) * 0.10); float film = wt * smoothstep(-0.25, 0.25, wt * 1.5 - 0.75 + (pn - 0.5 - trk * 0.10 + (n2.r - 0.5) * 0.35) * 1.6 * dr) * (id == 3 ? 0.55 : 1.0) * smoothstep(-0.6, 0.0, ed); film = mix(film, min(film * 1.7, 1.0), dr);
	if (icy > 0.01) { pud = max(pud, icy * 0.92); wt = max(wt, icy); } if (winter.y > 0.01) film *= 0.3;
	c *= mix(1.0, 0.44, film * (1.0 - icy)); if (id == 3) c = mix(c, vec3(0.085, 0.062, 0.040), pud * 0.75); rough = mix(rough, 0.30, film * 0.85); rough = mix(rough, 0.13, pud); vec3 nw = normalize(mix(n, wn, max(pud, film * 0.55)));
	if (rain_amount > 0.01 && pud > 0.05 && dist < 26.0) { vec2 rp = wpos.xz * 3.2; float a = ripple(rp, TIME), b = ripple(rp * 1.37 + 4.1, TIME * 1.13); nw = normalize(nw + vec3(a, 0.0, b) * 0.10 * rain_amount * pud); }
	ALBEDO = c; ROUGHNESS = clamp(rough, 0.03, 1.0); SPECULAR = mix(mix(id == 3 ? 0.25 : 0.40, 0.55, film), mix(0.22, 0.45, wt), verge); METALLIC = 0.0; NORMAL = normalize((VIEW_MATRIX * vec4(nw, 0.0)).xyz);
	vec4 vs = textureLod(land_vis, wpos.xz * 0.0001220703125 + 0.5, 0.0); vec3 e = land_amb(wpos, nw) * gi_gain * mix(ao, 1.0, 0.35 * (1.0 - verge)); e *= 1.0 - mix(0.50, 0.58, verge) * vs.w * (1.0 - tun); if (tun > 0.5) e = land_lamp * gi_gain * 0.95; IRRADIANCE = vec4(e, 1.0); v_sun = tun > 0.5 ? 0.0 : sun_static(wpos, vec3(0.0, 1.0, 0.0)); RADIANCE = vec4(e * mix(mix(1.0, 0.30, verge), 0.6, tun), mix(mix(0.40 * (1.0 - film), 0.85, verge), 1.0, tun)); vec3 em = vec3(0.0);
	if (wt > 0.02) {
		vec3 vd = normalize((INV_VIEW_MATRIX * vec4(VERTEX, 0.0)).xyz); vec2 st = normalize(vd.xz + 1e-4); float gz = pow(1.0 - clamp(-vd.y, 0.0, 1.0), 5.0); float rr = mix(mix(0.34, 0.24, gz), 0.15, pud); float sp = mix(0.090, 0.040, pud); vec3 rf = vec3(0.0);
		for (int i = 0; i < 3; i++) { vec3 h = normalize(nw + vec3(st.x, 0.0, st.y) * sp * float(i - 1)); vec3 d = reflect(vd, h); d.y = abs(d.y) + 0.01 + 0.40 * rr; rf += gi_reflect(normalize(d), rr) * (i == 1 ? 0.5 : 0.25); }
		vec2 tl = (VIEW_MATRIX * vec4(nw - wn, 0.0)).xy; vec4 cm = car_mirror(wpos, SCREEN_UV, tl * mix(0.05, 0.10, pud), mix(0.078, PUDDLE, pud), FRAGCOORD.xy);
		RADIANCE = vec4(rf * mix(1.0, 0.30, night) * mix(mix(0.85, 1.9, gz), mix(1.0, 1.15, gz), pud) * (1.0 - cm.a) * (1.0 - 0.45 * vs.w), max(film, pud) * smoothstep(-0.8, 0.0, ed)); em += cm.rgb * max(film * film, pud) * mix(mix(0.27, 0.68, gz), mix(0.40, 0.74, gz), pud);
	}
	EMISSION = em + (c + vec3(0.012 * film)) * headbeam(wpos);
	HAZE
}
#include "light.gdshaderinc"
