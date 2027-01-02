// the canyon: every metre has its true colour from the air; scanned layers add grain, cracks, pebbles and the bedding of the walls
uniform sampler2DArray ga : source_color, filter_linear_mipmap_anisotropic, repeat_enable;   // neutral colour (mean 0.20) + relief: 0 red soil 1 crust 2 slickrock 3 rubble 4 sandstone grain 5 bedded wall 6 rippled sand 7 stony 8 dried mud 9 massive wall 10 ledges
uniform sampler2DArray gn : hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D ctrl : hint_default_black, filter_linear_mipmap, repeat_disable;    // steep rock, bare slickrock, rubble, sand
uniform sampler2D veg : hint_default_black, filter_nearest, repeat_disable;
uniform sampler2D vegl : hint_default_black, filter_linear, repeat_disable;
uniform sampler2D nrm_t : hint_default_white, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
uniform sampler2D alb : source_color, filter_linear_mipmap_anisotropic, repeat_disable;      // the aerial photograph without its sunlight, 1 m
uniform float detail = 1.0;
struct Ground { vec3 c; vec3 n; float rough; float ao; float h; };
vec4 gA(vec2 p, float l, vec2 dx, vec2 dy) { return textureGrad(ga, vec3(p, l), dx, dy); }
vec4 gN(vec2 p, float l, vec2 dx, vec2 dy) { return textureGrad(gn, vec3(p, l), dx, dy); }
vec3 earthy(vec3 c) { float hi = max(c.r, max(c.g, c.b)), lo = min(c.r, min(c.g, c.b)); float sa = (hi - lo) / max(hi, 1e-4); float sb = sa < 0.64 ? sa : 0.64 + (sa - 0.64) * 0.45; return mix(vec3(hi), c, sb / max(sa, 1e-4)) * mix(1.0, 0.93, smoothstep(0.6, 0.95, sa)); }   // earth is never as orange as paint
vec3 warm(vec3 c) { float l = dot(c, vec3(0.3, 0.6, 0.1)); return max(mix(vec3(l), c, 1.22), vec3(0.0)) * vec3(0.98, 0.85, 0.75); }
Ground ground(vec3 wp, vec3 wn, float dist) {
	vec2 uv = wp.xz * 0.0001220703125 + 0.5; vec4 k = texture(ctrl, uv); Ground g; float sl = 1.0 - wn.y; 
	vec3 n1 = texture(noise_tex, wp.xz * 0.0085).rgb, n2 = texture(noise_tex, wp.xz * 0.063).rgb, n3 = texture(noise_tex, wp.xz * 0.31).rgb; vec2 dx = dFdx(wp.xz), dy = dFdy(wp.xz); float far = smoothstep(22.0, 150.0, dist);
	// soil: fine red earth with stones, a dark crust where nobody has trodden, pebbles in between; a second, larger laying breaks the repetition
	vec2 p1 = wp.xz * 0.37, p2 = vec2(wp.z, -wp.x) * 0.061; vec4 a = gA(p1, 0.0, dx * 0.37, dy * 0.37), n = gN(p1, 0.0, dx * 0.37, dy * 0.37); vec4 b = gA(p2, 7.0, vec2(dx.y, -dx.x) * 0.061, vec2(dy.y, -dy.x) * 0.061); vec3 t = mix(a.rgb, b.rgb, 0.30 + 0.45 * far); float h = a.a; float rr = n.b;
	float cr = smoothstep(0.46, 0.66, n1.g * 0.6 + n2.r * 0.4) * (1.0 - k.a); if (cr > 0.01) { vec2 q = wp.xz * 0.29; vec4 s = gA(q, 1.0, dx * 0.29, dy * 0.29); t = mix(t, s.rgb * 0.84, cr * 0.8); n = mix(n, gN(q, 1.0, dx * 0.29, dy * 0.29), cr); h = mix(h, s.a, cr); }
	float pb = smoothstep(0.50, 0.72, n2.g * 0.7 + n1.b * 0.3) * (1.0 - 0.7 * k.a); if (pb > 0.01) { vec2 q = wp.xz * 0.52; vec4 s = gA(q, 7.0, dx * 0.52, dy * 0.52); float w = pb * smoothstep(0.15, 0.55, s.a + n3.r * 0.3); t = mix(t, s.rgb * 1.06, w); n = mix(n, gN(q, 7.0, dx * 0.52, dy * 0.52), w); h = mix(h, s.a, w); }
	// stones and hollows of half a metre to some metres: what the eye reads at the distance of the next bend
	float mid = smoothstep(6.0, 30.0, dist) * (1.0 - smoothstep(350.0, 900.0, dist)) * (1.0 - 0.75 * k.a); vec2 mq = mat2(vec2(0.82, 0.57), vec2(-0.57, 0.82)) * wp.xz; vec2 mdx = mat2(vec2(0.82, 0.57), vec2(-0.57, 0.82)) * dx, mdy = mat2(vec2(0.82, 0.57), vec2(-0.57, 0.82)) * dy; vec2 mn = vec2(0.0); if (mid > 0.01) { vec4 s = gA(mq * 0.082, 7.0, mdx * 0.082, mdy * 0.082), s3 = gA(mq * 0.031, 3.0, mdx * 0.031, mdy * 0.031); vec4 sn = gN(mq * 0.082, 7.0, mdx * 0.082, mdy * 0.082), sn3 = gN(mq * 0.031, 3.0, mdx * 0.031, mdy * 0.031); t *= mix(vec3(1.0), mix(s.rgb, s3.rgb, 0.45) * 5.0, mid * 0.9); mn = ((sn.rg * 2.0 - 1.0) * 0.55 + (sn3.rg * 2.0 - 1.0) * 0.45) * mid; }
	// the photograph has one point per metre: the relief of the layers breaks it up, so that its spots get real edges
	vec2 fj = dist < 130.0 ? (texture(noise_tex, wp.xz * 0.93).rg + texture(noise_tex, wp.zx * 2.3).gb - 1.0) * 1.5 * (1.0 - smoothstep(60.0, 130.0, dist)) : vec2(0.0);
	vec3 m = warm(texture(alb, uv + (fj + (n.rg * 2.0 - 1.0) * 0.55 + (n3.rg - 0.5) * 1.5 + (n2.rg - 0.5) * 1.2 + mn * 1.1) * (1.0 - smoothstep(250.0, 700.0, dist)) * 0.0001220703125).rgb);
	float fn = 0.85;
	// sand that the wind has combed
	float ks = smoothstep(0.30, 0.70, k.a + (n2.b - 0.5) * 0.5); if (ks > 0.01) { vec2 q = wp.xz * 0.21 + (n1.rg - 0.5) * 0.9; vec4 s = gA(q, 6.0, dx * 0.21, dy * 0.21); t = mix(t, s.rgb * 1.07, ks * 0.85); n = mix(n, gN(q, 6.0, dx * 0.21, dy * 0.21), ks * 0.85); h = mix(h, s.a, ks); fn = mix(fn, 0.75, ks); }
	// bare sandstone, polished by the wind and cracked by frost
	float kg = smoothstep(0.34, 0.62, k.g + (n2.r - 0.5) * 0.45 + (h - 0.5) * -0.15); if (kg > 0.01) { vec2 q = wp.xz * 0.155; vec4 s = gA(q, 2.0, dx * 0.155, dy * 0.155); vec4 s2 = gA(wp.xz * 0.47, 4.0, dx * 0.47, dy * 0.47); t = mix(t, s.rgb * mix(vec3(1.0), s2.rgb * 5.0, 0.6) * 1.04, kg); n = mix(n, mix(gN(q, 2.0, dx * 0.155, dy * 0.155), gN(wp.xz * 0.47, 4.0, dx * 0.47, dy * 0.47), 0.4), kg); h = mix(h, s.a, kg); fn = mix(fn, 1.0, kg); rr = mix(rr, 0.74, kg); }
	// rubble below the walls
	float kb = smoothstep(0.32, 0.62, k.b + (n2.g - 0.5) * 0.5 + (h - 0.5) * 0.25); if (kb > 0.01) { vec2 q = wp.xz * 0.30; vec4 s = gA(q, 3.0, dx * 0.30, dy * 0.30); t = mix(t, s.rgb, kb * 0.9); n = mix(n, gN(q, 3.0, dx * 0.30, dy * 0.30), kb); h = mix(h, s.a, kb); fn = mix(fn, 1.1, kb); }
	// river bank: cracked mud, dark where it is wet
	float km = (1.0 - smoothstep(1.3, 3.2, wp.y + (n2.r - 0.5) * 1.2)) * (1.0 - smoothstep(0.2, 0.45, sl)); float wet = 0.0; if (km > 0.01) { vec2 q = wp.xz * 0.27; vec4 s = gA(q, 8.0, dx * 0.27, dy * 0.27); t = mix(t, s.rgb, km * 0.9); n = mix(n, gN(q, 8.0, dx * 0.27, dy * 0.27), km); wet = (1.0 - smoothstep(0.25, 0.95, wp.y + (n2.b - 0.5) * 0.4)) * km; }
	vec3 dt = clamp(pow(t * 5.0, vec3(1.0 + 0.45 * (1.0 - far))), 0.12, 3.4); g.c = m * mix(dt, vec3(1.0), far * 0.25) * mix(0.90, 1.10, n1.r); g.c *= mix(1.0, 0.45, wet); { vec4 vs = textureLod(vegl, uv, 0.0); g.c = mix(g.c, g.c * vec3(0.62, 0.74, 0.50), smoothstep(0.35, 0.9, vs.a) * 0.7); }
	vec2 nd = (n.rg * 2.0 - 1.0) * fn * (1.0 - far * 0.75) + mn * 0.9; g.n = normalize(wn + vec3(nd.x, 0.0, -nd.y) * detail); float fr = mix(0.93, clamp(rr, 0.4, 1.0), 0.55); fr = mix(fr, 0.25, wet); g.ao = mix(1.0, n.a, 0.75); g.h = h;
	// walls. Old dunes stand as one massive, jointed face under the rim; floods and seas left beds and ledges above and below it
	float kr = smoothstep(0.36, 0.62, k.r + smoothstep(0.26, 0.46, sl) * 0.60 + (n2.g - 0.5) * 0.30 + (h - 0.5) * -0.12);
	if (kr > 0.01) {
		vec3 w = pow(abs(wn), vec3(5.0)); w.y *= 0.55; w /= w.x + w.y + w.z; vec3 dpx = dFdx(wp), dpy = dFdy(wp); float hs = wp.y + (n1.r - 0.5) * 26.0; float mass = smoothstep(408.0, 436.0, hs) * (1.0 - smoothstep(566.0, 592.0, hs)); mass = max(mass, smoothstep(118.0, 126.0, hs) * (1.0 - smoothstep(146.0, 156.0, hs)) * 0.8); float led = smoothstep(0.40, 0.60, texture(noise_tex, vec2(wp.y * 0.0041, 0.37)).r);
		float nr = 1.0 - smoothstep(28.0, 130.0, dist); float md = 1.0 - smoothstep(700.0, 1900.0, dist); float S5 = dist > 260.0 ? 0.0125 : 0.050; float f5 = 1.0 - smoothstep(0.0, 1.0, 1.0 - abs(dist - 260.0) / 130.0); f5 = clamp(f5, 0.0, 1.0); vec3 rc = vec3(0.0), rn = vec3(0.0); float cv = 0.0, hh = 0.0, tw = 0.0; vec2 wob = (n1.rg - 0.5) * 0.12;
		for (int ax = 0; ax < 3; ax++) {
			float ww = ax == 0 ? w.x : (ax == 1 ? w.z : w.y); if (ww < 0.06) continue; vec2 q, d1, d2; if (ax == 0) { q = vec2(wp.z, -wp.y); d1 = vec2(dpx.z, -dpx.y); d2 = vec2(dpy.z, -dpy.y); } else if (ax == 1) { q = vec2(wp.x, -wp.y) + 137.0; d1 = vec2(dpx.x, -dpx.y); d2 = vec2(dpy.x, -dpy.y); } else { q = wp.xz + 59.0; d1 = dx; d2 = dy; }
			vec4 cb = gA(q * S5 + wob, 5.0, d1 * S5, d2 * S5), nb = gN(q * S5 + wob, 5.0, d1 * S5, d2 * S5); if (led > 0.02) { float S6 = S5 * 1.7; cb = mix(cb, gA(q * S6, 10.0, d1 * S6, d2 * S6), led); nb = mix(nb, gN(q * S6, 10.0, d1 * S6, d2 * S6), led); }
			if (mass > 0.02) { const float S9 = 0.021; cb = mix(cb, gA(q * S9 + wob, 9.0, d1 * S9, d2 * S9), mass); nb = mix(nb, gN(q * S9 + wob, 9.0, d1 * S9, d2 * S9), mass); }
			vec3 c = mix(vec3(0.20), cb.rgb, mix(f5, 1.0, mass)); vec2 tn = (nb.rg * 2.0 - 1.0) * mix(f5, 1.0, mass); float o = mix(1.0, nb.a, mix(f5, 1.0, mass));
			if (nr > 0.01) { const float S1 = 0.19; vec4 e = gA(q * S1, 4.0, d1 * S1, d2 * S1), en = gN(q * S1, 4.0, d1 * S1, d2 * S1); c *= mix(vec3(1.0), e.rgb * 5.0, nr * 0.85); tn += (en.rg * 2.0 - 1.0) * 0.8 * nr; o *= mix(1.0, en.a, nr); }
			rc += c * ww; cv += o * ww; hh += cb.a * ww; tw += ww; rn += (ax == 0 ? vec3(0.0, tn.y, tn.x) : (ax == 1 ? vec3(tn.x, tn.y, 0.0) : vec3(tn.x, 0.0, -tn.y))) * ww;
		}
		rc /= tw; rn /= tw; cv /= tw; hh /= tw; float al = wp.x * 0.7 + wp.z * 0.7;
		// beds of different stone, and dark varnish where water runs down once in a year
		float bd = texture(noise_tex, vec2(0.13 + al * 0.00022, (wp.y + (n1.g - 0.5) * 3.0) * 0.0125)).r * 0.65 + texture(noise_tex, vec2(0.71, (wp.y + (n2.g - 0.5) * 0.8) * 0.061)).g * 0.35; vec3 st = mix(vec3(0.74, 0.70, 0.70), vec3(1.26, 1.20, 1.10), smoothstep(0.32, 0.68, bd)); st = mix(vec3(1.0), st, mix(0.95, 0.35, mass));
		float vr = texture(noise_tex, vec2(al * 0.016 + (n2.r - 0.5) * 0.015, wp.y * 0.0017)).g * 0.6 + texture(noise_tex, vec2(al * 0.075, wp.y * 0.0040)).b * 0.4; vr = smoothstep(0.50, 0.68, vr) * smoothstep(0.35, 0.72, sl) * mix(0.35, 0.85, mass); vec3 wall = mix(m, dot(m, vec3(0.3, 0.6, 0.1)) * vec3(1.62, 0.86, 0.52), 0.55) * 0.97; vec3 c = wall * clamp(rc * 5.0, 0.12, 3.0) * st; c = mix(c, c * vec3(0.42, 0.36, 0.36), vr);
		g.c = mix(g.c, c, kr); g.n = normalize(mix(g.n, normalize(wn + rn * 1.15 * mix(0.55, 1.0, md)), kr)); fr = mix(fr, mix(0.86, 0.62, vr), kr); g.ao = mix(g.ao, cv, kr); g.h = mix(g.h, hh, kr);
	}
	g.c = earthy(g.c);
	g.c = mix(vec3(dot(g.c, vec3(0.3, 0.6, 0.1))), g.c, mix(1.0, 0.60, night)); g.rough = fr; return g;
}
