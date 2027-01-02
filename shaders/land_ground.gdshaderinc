#ifdef CANYON
#include "canyon_ground.gdshaderinc"
#else
// what the open ground is made of: scanned layers, laid by slope, soil, water flow and height
uniform sampler2DArray ga : source_color, filter_linear_mipmap_anisotropic, repeat_enable;   // colour + relief: 0 meadow 1 lush 2 forest 3 scree 4 stone 5 rock wall 6 sand 7 stony path 8 snow 9 straw 10 mountain side
uniform sampler2DArray gn : hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;   // normal xy, roughness, cavity
uniform sampler2D ctrl : hint_default_black, filter_linear_mipmap, repeat_disable;    // rock, forest floor, scree, moisture
uniform sampler2D veg : hint_default_black, filter_nearest, repeat_disable;            // crop, share, row direction, canopy
uniform sampler2D vegl : hint_default_black, filter_linear, repeat_disable;           // the same map, smooth: height of the grass
uniform sampler2D nrm_t : hint_default_white, filter_linear_mipmap, repeat_disable;
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
uniform float detail = 1.0;
struct Ground { vec3 c; vec3 n; float rough; float ao; float h; };
vec4 gA(vec2 p, float l, vec2 dx, vec2 dy) { return textureGrad(ga, vec3(p, l), dx, dy); }
vec4 gN(vec2 p, float l, vec2 dx, vec2 dy) { return textureGrad(gn, vec3(p, l), dx, dy); }
// fine gullies that run down the slope, continued below the 2 m grid of the height field (erosion noise)
vec3 erode(vec2 p, vec2 dir, float seed) {
	vec2 ip = floor(p), fp = fract(p); vec3 va = vec3(0.0); float wt = 0.0;
	for (int j = -1; j <= 1; j++) for (int i = -1; i <= 1; i++) { vec2 o = vec2(float(i), float(j)); vec2 h = vec2(hash21(ip + o + seed), hash21(ip + o + seed + 41.7)) * 0.7 - 0.35; vec2 q = fp - o - 0.5 - h; float w = exp(-dot(q, q) * 2.2); float a = dot(q, dir) * 6.2831853; va += vec3(cos(a), -sin(a) * dir) * w; wt += w; }
	return va / wt;
}
Ground ground(vec3 wp, vec3 wn, float dist) {
	vec2 uv = wp.xz * 0.0001220703125 + 0.5; vec4 k = texture(ctrl, uv); vec4 vg = textureLod(veg, uv, 0.0); Ground g;
	vec3 n1 = texture(noise_tex, wp.xz * 0.0085).rgb, n2 = texture(noise_tex, wp.xz * 0.063).rgb, n3 = texture(noise_tex, wp.xz * 0.0013).rgb;
	vec2 dx = dFdx(wp.xz), dy = dFdy(wp.xz); float far = smoothstep(18.0, 110.0, dist); float sl = 1.0 - wn.y;
	// meadow: lush where water gathers, straw where the soil is thin; near and far scale never repeat together
	float moist = clamp(k.a + (n1.r - 0.5) * 0.50 + (n2.g - 0.5) * 0.30 + (n3.b - 0.5) * 0.5, 0.0, 1.0); float dry = 1.0 - smoothstep(0.30, 0.58, moist), lush = smoothstep(0.55, 0.85, moist);
	vec2 p1 = wp.xz * 0.43, p2 = vec2(wp.z, -wp.x) * 0.071; vec4 a = gA(p1, 0.0, dx * 0.43, dy * 0.43); vec4 b = gA(p2, 0.0, vec2(dx.y, -dx.x) * 0.071, vec2(dy.y, -dy.x) * 0.071); vec4 n = gN(p1, 0.0, dx * 0.43, dy * 0.43);
	vec4 m = mix(a, b, 0.35 + 0.5 * far);
	if (dry > 0.01) { vec4 s = gA(p1 * 0.93, 9.0, dx * 0.4, dy * 0.4); float t = smoothstep(0.25, 0.75, dry + (s.a - m.a) * 0.35); m = mix(m, vec4(s.rgb * mix(vec3(1.0), vec3(0.86, 1.02, 0.70), 0.5), s.a), t * 0.72); }
	if (lush > 0.01) { vec4 s = gA(p1 * 1.07, 1.0, dx * 0.46, dy * 0.46); m = mix(m, vec4(s.rgb * vec3(0.92, 1.30, 0.80), s.a), lush * 0.7); }
	m.rgb *= mix(0.72, 1.22, n1.g * 0.5 + n2.r * 0.5) * mix(vec3(1.0), vec3(1.10, 1.02, 0.80), smoothstep(0.45, 0.75, n3.r)); m.rgb *= mix(vec3(0.70, 0.78, 0.60), vec3(0.92, 0.92, 0.86), dry); float fr = 0.92, fn = 0.7;
	{ vec4 vs = textureLod(vegl, uv, 0.0); float gh = vs.a * (1.0 - vs.g); float gk = smoothstep(0.08, 0.45, gh); m.rgb = mix(m.rgb, m.rgb * vec3(0.40, 0.52, 0.34), gk); m.rgb = mix(m.rgb, vec3(0.046, 0.054, 0.020) * (0.45 + 1.2 * m.a), gk * 0.60 * (1.0 - far * 0.6)); }     // between the stalks it is darker and greener than on bare soil
	// where no grass stands the soil shows: small stones in earth, with a little green left between them
	{ vec4 vs = textureLod(vegl, uv, 0.0); float bare = (1.0 - smoothstep(0.03, 0.26, vs.a + (n2.r - 0.5) * 0.22)) * (1.0 - smoothstep(0.05, 0.20, vs.g)) * (1.0 - far * 0.6); if (bare > 0.01) { vec2 q = wp.xz * 0.33; vec4 s = gA(q, 7.0, dx * 0.33, dy * 0.33); float t = bare * smoothstep(0.18, 0.62, s.a * 0.6 + n2.g * 0.55); m = mix(m, vec4(s.rgb * mix(vec3(0.50, 0.50, 0.46), vec3(0.80, 0.76, 0.70), n1.r), s.a), t * 0.80); n = mix(n, gN(q, 7.0, dx * 0.33, dy * 0.33), t); fn = mix(fn, 1.0, t); } }
	// crops: rows along the parcel
	if (vg.g > 0.05) {
		float kd = floor(vg.r * 5.1 + 0.25); float an = vg.b * 3.14159265; vec2 rw = vec2(-sin(an), cos(an)); float q = dot(wp.xz, rw); float fw = fwidth(q); vec3 cr = m.rgb;
		if (kd < 1.5) cr = mix(vec3(0.30, 0.205, 0.070), vec3(0.42, 0.30, 0.115), n2.r) * (0.80 + 0.35 * m.a) * mix(1.0, 0.80 + 0.2 * sin(q * 2.1), clamp(1.0 - fw * 0.8, 0.0, 1.0));      // ripe wheat with tramlines
		else if (kd < 2.5) cr = mix(vec3(0.085, 0.055, 0.034), vec3(0.135, 0.090, 0.058), 0.5 + 0.5 * sin(q * 8.4) * clamp(1.0 - fw * 1.6, 0.0, 1.0)) * (0.75 + 0.5 * a.a);   // ploughed
		else { float r = 0.5 + 0.5 * cos(q * (kd < 3.5 ? 2.6 : 3.9)); float bush = smoothstep(0.40, 0.72, r + (n2.b - 0.5) * 0.4) * clamp(1.0 - fw * 0.5, 0.0, 1.0) + 0.5 * clamp(fw * 0.5, 0.0, 1.0); cr = mix(vec3(0.125, 0.095, 0.060) * (0.7 + 0.5 * a.a), kd < 3.5 ? vec3(0.050, 0.095, 0.022) : vec3(0.135, 0.085, 0.260), bush); }
		m.rgb = mix(m.rgb, cr, smoothstep(0.3, 0.7, vg.g)); 
	}
	// forest floor
	float kf = smoothstep(0.30, 0.70, k.g + (n2.r - 0.5) * 0.5); if (kf > 0.01) { vec2 q = wp.xz * 0.31; vec4 s = gA(q, 2.0, dx * 0.31, dy * 0.31); m = mix(m, vec4(s.rgb * mix(0.75, 1.15, n1.b), s.a), kf); n = mix(n, gN(q, 2.0, dx * 0.31, dy * 0.31), kf); }
	// scree and stream beds
	float ks = smoothstep(0.35, 0.65, k.b + (m.a - 0.5) * 0.25 + (n2.b - 0.5) * 0.45); if (ks > 0.01) { vec2 q = wp.xz * 0.36; vec4 s = gA(q, 3.0, dx * 0.36, dy * 0.36); m = mix(m, vec4(s.rgb * mix(0.72, 1.0, n1.r), s.a), ks); n = mix(n, gN(q, 3.0, dx * 0.36, dy * 0.36), ks); fn = mix(fn, 1.0, ks); }
	// beach and sea bed
	float kb = (1.0 - smoothstep(2.0, 3.4, wp.y + (n2.r - 0.5) * 1.6)) * (1.0 - smoothstep(0.25, 0.5, sl)); if (kb > 0.01) { vec2 q = wp.xz * 0.085; vec4 s = gA(q, 6.0, dx * 0.085, dy * 0.085); float wet = 1.0 - smoothstep(0.35, 0.95, wp.y + (n2.b - 0.5) * 0.35); m = mix(m, vec4(s.rgb * mix(0.85, 1.05, n2.g) * mix(1.0, 0.42, wet), s.a), kb); n = mix(n, gN(q, 6.0, dx * 0.085, dy * 0.085), kb); fr = mix(fr, mix(0.9, 0.22, wet), kb); }
	g.n = wn; g.ao = mix(1.0, n.a, 0.7); vec2 nd = (n.rg * 2.0 - 1.0) * fn * (1.0 - far * 0.7); g.n = normalize(wn + vec3(nd.x, 0.0, -nd.y) * detail);
	fr = mix(fr, clamp(n.b, 0.35, 1.0), 0.6);
	// rock: real faces, scanned from the air and from the ground. Three sizes at once: a mountain side (416 m), a wall (16 m, further away 90 m) and the grain of the stone (7 m)
	// grass does not hold on ground steeper than about 45 degrees
	float kr = smoothstep(0.34, 0.62, k.r + smoothstep(0.24, 0.44, sl) * 0.62 + (n2.g - 0.5) * 0.38 + (m.a - 0.5) * -0.15); g.c = m.rgb; g.h = m.a;
	if (kr > 0.01) {
		vec3 w = pow(abs(wn), vec3(5.0)); w.y *= 0.7; w /= w.x + w.y + w.z; vec2 wob = (n1.rg - 0.5) * 2.6; vec3 dpx = dFdx(wp), dpy = dFdy(wp); const float S1 = 0.137; const float S3 = 0.0024; float fw = smoothstep(180.0, 420.0, dist); float S2 = dist > 300.0 ? 0.0113 : 0.0625; float f2 = 1.0 - abs(fw * 2.0 - 1.0) * 1.0; f2 = 1.0 - smoothstep(0.55, 1.0, f2);   // the middle size fades out while it is exchanged
		float nr = 1.0 - smoothstep(30.0, 150.0, dist); vec4 r1 = vec4(0.0), r2 = vec4(0.0), r3 = vec4(0.0); vec3 rn = vec3(0.0); float cv = 0.0; vec2 h1 = vec2(0.31, 0.17);
		for (int ax = 0; ax < 3; ax++) {
			float ww = ax == 0 ? w.x : (ax == 1 ? w.z : w.y); if (ww < 0.06) continue; vec2 q, d1, d2; if (ax == 0) { q = vec2(wp.z, -wp.y); d1 = vec2(dpx.z, -dpx.y); d2 = vec2(dpy.z, -dpy.y); } else if (ax == 1) { q = vec2(wp.x, -wp.y) + 137.0; d1 = vec2(dpx.x, -dpx.y); d2 = vec2(dpy.x, -dpy.y); } else { q = wp.xz + 59.0; d1 = dx; d2 = dy; }
			vec4 e3 = gN(q * S3, 10.0, d1 * S3, d2 * S3), e2 = gN(q * S2 + wob * S2 * 0.6, 5.0, d1 * S2, d2 * S2); r3 += gA(q * S3, 10.0, d1 * S3, d2 * S3) * ww; r2 += gA(q * S2 + wob * S2 * 0.6, 5.0, d1 * S2, d2 * S2) * ww; vec2 t = (e3.rg * 2.0 - 1.0) * 0.95 + (e2.rg * 2.0 - 1.0) * 0.85 * f2; float c0 = e3.a * mix(1.0, e2.a, f2);
			if (nr > 0.01) { vec4 e1 = gN(q * S1 + wob * S1, 4.0, d1 * S1, d2 * S1); r1 += gA(q * S1 + wob * S1, 4.0, d1 * S1, d2 * S1) * ww; t += (e1.rg * 2.0 - 1.0) * 0.95 * nr; c0 *= mix(1.0, e1.a, nr); } else r1 += vec4(0.150, 0.150, 0.150, 0.5) * ww;
			rn += (ax == 0 ? vec3(0.0, t.y, t.x) : (ax == 1 ? vec3(t.x, t.y, 0.0) : vec3(t.x, 0.0, -t.y))) * ww; cv += c0 * ww;
		}
		float nw = max(w.x * step(0.06, w.x) + w.y * step(0.06, w.y) + w.z * step(0.06, w.z), 0.2); r1 /= nw; r2 /= nw; r3 /= nw; rn /= nw; cv /= nw;
		vec3 q2 = mix(vec3(1.0), clamp(r2.rgb / 0.150, 0.25, 2.6), 0.80 * f2), q1 = mix(vec3(1.0), clamp(r1.rgb / 0.150, 0.2, 2.8), 0.85 * nr); vec3 b3 = mix(vec3(dot(r3.rgb, vec3(0.3, 0.6, 0.1))), r3.rgb, mix(0.55, 1.0, far)); vec3 rc = b3 * q2 * q1 * 1.18;
		vec3 bn = texture(noise_tex, vec2(wp.x + wp.z * 0.7, wp.y * 1.3 - wp.z * 0.4) * 0.0021).rgb; rc *= mix(vec3(0.84, 0.88, 0.94), vec3(1.14, 1.04, 0.92), smoothstep(0.30, 0.70, bn.r)) * mix(0.82, 1.14, bn.g);      // greyer and warmer beds
		float moss = smoothstep(0.30, 0.75, g.n.y + (n2.r - 0.5) * 0.5) * smoothstep(0.25, 0.75, moist) * smoothstep(950.0, 550.0, wp.y) * smoothstep(0.35, 0.65, n1.b); rc = mix(rc, vec3(0.060, 0.078, 0.026) * (0.6 + 2.2 * r1.a), moss * 0.55);
		g.c = mix(g.c, rc, kr); g.n = normalize(mix(g.n, normalize(wn + rn * 1.05), kr)); fr = mix(fr, 0.86, kr); g.ao = mix(g.ao, cv, kr); g.h = mix(g.h, r1.a * 0.6 + r2.a * 0.4, kr);
	}
	// erosion: water has cut gullies into every open slope, from runnels as wide as a hand to ravines, far finer than the height field
	float ke = smoothstep(0.10, 0.36, sl) * (1.0 - smoothstep(1500.0, 3000.0, dist)); if (ke > 0.01) {
		vec2 sd = normalize(wn.xz + 1e-4); vec2 dr = vec2(-sd.y, sd.x); vec3 e = erode(wp.xz * 0.052 + (n1.rg - 0.5) * 0.9, dr, 5.0); vec3 e2 = vec3(0.0); if (dist < 700.0) e2 = erode(wp.xz * 0.19 + e.yz * 0.10, dr, 3.0) * (1.0 - smoothstep(420.0, 700.0, dist)); if (dist < 90.0 && detail > 0.5) e2 += erode(wp.xz * 0.57 + e2.yz * 0.10, dr, 9.0) * 0.5 * (1.0 - smoothstep(50.0, 90.0, dist));
		float nq = 1.0 - smoothstep(70.0, 320.0, dist); float ks2 = ke * mix(1.0, mix(0.55, 0.16, nq), kr) * (1.0 - 0.72 * nq * smoothstep(0.24, 0.50, sl));      // close by the scans carry the detail, runnels would only smear them
		g.n = normalize(g.n - (vec3(e.y, 0.0, e.z) * 0.42 + vec3(e2.y, 0.0, e2.z) * 0.34) * ks2); float cr = e.x * 0.6 + e2.x * 0.5; g.c *= 1.0 + 0.24 * ks2 * cr; g.ao *= 1.0 - 0.30 * ks2 * max(-cr, 0.0); g.c = mix(g.c, g.c * vec3(1.16, 1.02, 0.84), ks2 * smoothstep(0.15, 0.8, cr) * (1.0 - kr) * 0.7);      // ribs dry out, runnels stay damp and dark
	}
	// old snow in the high gullies and on ledges
	float ksn = smoothstep(610.0, 900.0, wp.y + (n1.g - 0.5) * 340.0 + (n2.g - 0.5) * 120.0 - sl * 420.0 + wn.z * -150.0); if (ksn > 0.01) { g.c = mix(g.c, vec3(0.74, 0.76, 0.80), ksn); g.n = normalize(mix(g.n, wn, ksn * 0.8)); fr = mix(fr, 0.55, ksn); }
	g.c = mix(vec3(dot(g.c, vec3(0.3, 0.6, 0.1))), g.c, mix(1.0, 0.60, night));      // the eye sees little colour after dark
	g.rough = fr; if (winter.x > 0.01) snow_lay(g.c, g.n, g.rough, g.ao, wp, wn, winter.x, dist); else if (track_p.w > 0.5 && dist < 70.0) print_lay(g.c, g.n, g.rough, g.ao, wp, 0.85 * (1.0 - kr), dist, wetness);
	return g;
}
#endif
