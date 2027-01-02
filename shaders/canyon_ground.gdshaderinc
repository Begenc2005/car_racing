// the canyon: every metre has its true colour from the air; scanned layers add grain, cracks, pebbles and the bedding of the walls
uniform sampler2DArray ga : source_color, filter_linear_mipmap_anisotropic, repeat_enable;   // neutral colour (mean 0.20) + relief: 0 red soil 1 crust 2 slickrock 3 rubble 4 sandstone grain 5 bedded wall 6 rippled sand 7 stony 8 dried mud 9 massive wall 10 ledges
uniform sampler2DArray gn : hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2DArray xa : source_color, filter_linear_mipmap_anisotropic, repeat_enable;   // close up, 2 m photographs: 0 bedded 1 massive 2 blocks 3 broken face 4 cut earth 5 grain 6 stony red soil 7 stony path 8 gravel 9 gravelly sand 10 red sand 11 worn asphalt 12 open asphalt 13 tarred gravel
uniform sampler2DArray xn : hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D ctrl : hint_default_black, filter_linear_mipmap, repeat_disable;    // steep rock, bare slickrock, rubble, sand
uniform sampler2D veg : hint_default_black, filter_nearest, repeat_disable;
uniform sampler2D vegl : hint_default_black, filter_linear, repeat_disable;
uniform sampler2D nrm_t : hint_default_white, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
uniform sampler2D alb : source_color, filter_linear_mipmap_anisotropic, repeat_disable;      // the aerial photograph without its sunlight, 1 m
uniform float detail = 1.0;
struct Ground { vec3 c; vec3 n; float rough; float ao; float h; };
struct Tx { vec3 c; vec3 n; float h; float ao; float r; };
vec3 earthy(vec3 c) { float hi = max(c.r, max(c.g, c.b)), lo = min(c.r, min(c.g, c.b)); float sa = (hi - lo) / max(hi, 1e-4); float sb = sa < 0.56 ? sa : 0.56 + (sa - 0.56) * 0.36; return mix(vec3(hi), c, sb / max(sa, 1e-4)) * mix(1.0, 0.91, smoothstep(0.55, 0.95, sa)); }   // earth is never as orange as paint
vec3 warm(vec3 c) { float l = dot(c, vec3(0.3, 0.6, 0.1)); return max(mix(vec3(l), c, 1.24), vec3(0.0)) * vec3(0.97, 0.83, 0.71); }
// one layer laid on flat ground
Tx lay(sampler2DArray A, sampler2DArray N, vec2 p, float l, vec2 dx, vec2 dy, float amp) { Tx o; vec4 c = textureGrad(A, vec3(p, l), dx, dy), n = textureGrad(N, vec3(p, l), dx, dy); vec2 t = (n.rg * 2.0 - 1.0) * amp; o.c = c.rgb; o.h = c.a; o.r = n.b; o.ao = n.a; o.n = vec3(t.x, 0.0, -t.y); return o; }
// one layer laid on a body from three sides; what stands higher wins at the seams
Tx tri(vec3 p, vec3 w, float l, float s, vec3 dx, vec3 dy, vec2 off, float amp) {
	Tx o; o.c = vec3(0.0); o.n = vec3(0.0); o.h = 0.0; o.ao = 0.0; o.r = 0.0; float tw = 0.0; dx *= s; dy *= s; p *= s;
	for (int ax = 0; ax < 3; ax++) {
		float ww = w[ax]; if (ww < 0.04) continue; vec2 q, a, b; if (ax == 0) { q = vec2(p.z, -p.y); a = vec2(dx.z, -dx.y); b = vec2(dy.z, -dy.y); } else if (ax == 2) { q = vec2(p.x, -p.y) + 0.37; a = vec2(dx.x, -dx.y); b = vec2(dy.x, -dy.y); } else { q = p.xz + 0.19; a = dx.xz; b = dy.xz; }
		vec4 c = textureGrad(xa, vec3(q + off, l), a, b), n = textureGrad(xn, vec3(q + off, l), a, b); ww *= 0.25 + c.a; vec2 t = (n.rg * 2.0 - 1.0) * amp; o.c += c.rgb * ww; o.h += c.a * ww; o.ao += n.a * ww; o.r += n.b * ww; o.n += (ax == 0 ? vec3(0.0, t.y, t.x) : (ax == 2 ? vec3(t.x, t.y, 0.0) : vec3(t.x, 0.0, -t.y))) * ww; tw += ww;
	}
	o.c /= tw; o.n /= tw; o.h /= tw; o.ao /= tw; o.r /= tw; return o;
}
void tmix(inout Tx a, Tx b, float k) { k = smoothstep(0.0, 1.0, clamp(k + (b.h - a.h) * 3.2 * k * (1.0 - k), 0.0, 1.0)); a.c = mix(a.c, b.c, k); a.n = mix(a.n, b.n, k); a.h = mix(a.h, b.h, k); a.ao = mix(a.ao, b.ao, k); a.r = mix(a.r, b.r, k); }
// walls. Old dunes stand as one massive, jointed face under the rim; floods and seas left beds and ledges above and below it. The same rules shaped the mesh beside the roads
Ground wall(vec3 wp, vec3 n, vec3 pn, float dist, float gao, vec3 dx, vec3 dy) {      // pn: the plain direction of the surface, it chooses the side a photograph is laid from
	Ground g; vec3 w = pow(abs(pn), vec3(6.0)); w /= w.x + w.y + w.z; vec2 uv = wp.xz * 0.0001220703125 + 0.5;
	vec3 n1 = texture(noise_tex, vec2(wp.x + wp.z, wp.y * 1.7) * 0.011).rgb, n2 = texture(noise_tex, vec2(wp.x - wp.z * 0.8, wp.y * 1.5) * 0.071).rgb, nl = texture(noise_tex, wp.xz * 0.0085).rgb; float nr = 1.0 - smoothstep(14.0, 60.0, dist);
	float hs = wp.y + wp.x * 0.006 - wp.z * 0.004 + (nl.r - 0.5) * 3.0; float mass = smoothstep(408.0, 436.0, hs) * (1.0 - smoothstep(566.0, 592.0, hs)); mass = max(mass, smoothstep(118.0, 126.0, hs) * (1.0 - smoothstep(146.0, 156.0, hs)));
	float b1 = texture(noise_tex, vec2(0.13, hs * 0.0125)).r, b2 = texture(noise_tex, vec2(0.71, hs * 0.053)).g, b3 = texture(noise_tex, vec2(0.37, hs * 0.19)).b; vec2 wob = (n1.rg - 0.5) * 0.10;
	// the same photographs four and sixteen times larger for what stands further away
	float lv = clamp(log2(max(dist, 1.0) / 55.0) * 0.5, 0.0, 2.0); float l0 = floor(lv), lf = smoothstep(0.25, 0.75, lv - l0); float z0 = pow(0.25, l0 + step(0.999, lf)); if (lf > 0.999) lf = 0.0; float k2 = smoothstep(0.44, 0.58, b2 * 0.6 + b1 * 0.4);
	Tx t; if (mass < 0.98) { t = tri(wp, w, 0.0, 0.200 * z0, dx, dy, wob, 1.35); if (lf > 0.01) tmix(t, tri(wp, w, 0.0, 0.050 * z0, dx, dy, wob, 1.35), lf); if (k2 > 0.02) { Tx u = tri(wp, w, 2.0, 0.155 * z0, dx, dy, wob, 1.25); if (lf > 0.01) tmix(u, tri(wp, w, 2.0, 0.039 * z0, dx, dy, wob, 1.25), lf); tmix(t, u, k2); } }
	if (mass > 0.02) { Tx u = tri(wp, w, mix(1.0, 3.0, step(0.53, n1.b)), 0.120 * z0, dx, dy, wob, 1.5); if (lf > 0.01) tmix(u, tri(wp, w, 1.0, 0.030 * z0, dx, dy, wob, 1.5), lf); if (mass < 0.98) tmix(t, u, mass); else t = u; }
	// where the slope lies back the rock has crumbled to earth and chips
	float soft = smoothstep(0.52, 0.76, n.y + (n2.r - 0.5) * 0.30); if (soft > 0.02 && dist < 400.0) tmix(t, tri(wp, w, step(0.5, n2.g) + 6.0, 0.36 * z0, dx, dy, vec2(0.0), 1.2), soft);
	if (nr > 0.01) { Tx q = tri(wp, w, 5.0, 0.83, dx, dy, vec2(0.0), 1.0); float k = nr * (1.0 - soft); t.c *= mix(vec3(1.0), clamp(q.c * 5.0, 0.3, 2.2), 0.75 * k); t.n += q.n * 0.75 * k; t.ao *= mix(1.0, q.ao, 0.8 * k); }
	// larger spots and steps of the same stone, so that no metre repeats
	{ Tx q = tri(wp, w, 3.0, dist > 500.0 ? 0.0071 : 0.031, dx, dy, wob * 0.4, 1.0); t.c *= mix(vec3(1.0), clamp(q.c * 5.0, 0.45, 1.8), 0.60); t.n += q.n * 0.45; }
	// hue: what the camera in the aeroplane saw here, sorted by the beds
	vec3 m = warm(textureLod(alb, uv, 3.4).rgb); float lm = dot(m, vec3(0.3, 0.6, 0.1)); vec3 pal = mix(vec3(0.255, 0.122, 0.075), vec3(0.400, 0.245, 0.155), smoothstep(0.36, 0.62, b1)); pal = mix(pal, vec3(0.470, 0.350, 0.240), smoothstep(0.58, 0.70, b2) * 0.75); pal = mix(pal, vec3(0.185, 0.094, 0.066), smoothstep(0.60, 0.72, b3) * 0.55 * (1.0 - mass)); pal = mix(pal, vec3(0.350, 0.196, 0.124), mass * 0.8); pal *= 0.86; float lp = dot(pal, vec3(0.3, 0.6, 0.1)); vec3 c = mix(m * 0.90, pal * mix(1.0, lm / lp, 0.45), mix(0.62, 0.15, soft));
	c *= mix(0.86, 1.14, n1.r) * clamp(t.c * 5.0, 0.10, 3.2);
	// varnish and lime that the rain draws down the face, dust on everything that lies flat
	float al = wp.x * 0.7 + wp.z * 0.7; float vr = texture(noise_tex, vec2(al * 0.019 + (n2.r - 0.5) * 0.012, wp.y * 0.0019)).g * 0.6 + texture(noise_tex, vec2(al * 0.11, wp.y * 0.0060)).b * 0.4; float st = smoothstep(0.45, 0.15, n.y); float v0 = smoothstep(0.50, 0.66, vr) * st * mix(0.40, 0.85, mass); c = mix(c, c * vec3(0.44, 0.38, 0.38), v0 * (0.55 + 0.45 * t.h)); float v1 = smoothstep(0.44, 0.34, vr) * st * 0.22; c = mix(c, vec3(dot(c, vec3(0.34, 0.5, 0.16))) * vec3(1.45, 1.32, 1.18), v1);
	c *= mix(0.72, 1.06, smoothstep(0.25, 0.95, gao)); float du = smoothstep(0.55, 0.85, n.y) * (1.0 - t.h) * 0.6; c = mix(c, m * vec3(1.06, 0.98, 0.90), du);
	g.c = earthy(c); g.n = normalize(n + t.n); g.rough = mix(clamp(t.r, 0.55, 0.96), 0.55, v0 * 0.7); g.ao = gao * mix(1.0, t.ao, 0.85); g.h = t.h; return g;
}
Ground ground(vec3 wp, vec3 wn, float dist) {
	vec2 uv = wp.xz * 0.0001220703125 + 0.5; vec4 k = texture(ctrl, uv); Ground g; float sl = 1.0 - wn.y; vec3 dpx = dFdx(wp), dpy = dFdy(wp); vec2 dx = dpx.xz, dy = dpy.xz;
	vec3 n1 = texture(noise_tex, wp.xz * 0.0085).rgb, n2 = texture(noise_tex, wp.xz * 0.063).rgb, n3 = texture(noise_tex, wp.xz * 0.31).rgb; float far = smoothstep(30.0, 170.0, dist);
	float kr = smoothstep(0.30, 0.42, sl + (k.r - 0.5) * 0.16 + (n2.g - 0.5) * 0.10); vec3 pn = normalize(cross(dpy, dpx) + vec3(0.0, 1e-9, 0.0)); pn = normalize(mix(wn, pn.y < 0.0 ? -pn : pn, 0.8)); if (kr > 0.995) return wall(wp, wn, pn, dist, 1.0, dpx, dpy);
	// red earth with stones, a trodden stony crust, loose chips and blown sand: real photographs, each laid where the noise of the land wants it
	Tx t = lay(xa, xn, wp.xz * 0.43, 6.0, dx * 0.43, dy * 0.43, 1.25); vec2 rx = vec2(wp.z, -wp.x), rdx = vec2(dx.y, -dx.x), rdy = vec2(dy.y, -dy.x);
	float k7 = smoothstep(0.32, 0.60, n2.g * 0.55 + n1.b * 0.45 + k.b * 0.35 + smoothstep(0.08, 0.28, sl) * 0.22) * (1.0 - 0.8 * k.a); if (k7 > 0.01) tmix(t, lay(xa, xn, rx * 0.40, 7.0, rdx * 0.40, rdy * 0.40, 1.3), k7);
	float cr = smoothstep(0.50, 0.68, n1.g * 0.6 + n2.r * 0.4) * (1.0 - k.a) * 0.9; if (cr > 0.01) { Tx u = lay(ga, gn, wp.xz * 0.37, 1.0, dx * 0.37, dy * 0.37, 1.1); u.c *= 0.86; tmix(t, u, cr); }
	float ks = smoothstep(0.34, 0.66, k.a * 0.9 + (n2.b - 0.5) * 0.55 + (n1.r - 0.45) * 0.35); if (ks > 0.01) { Tx u = lay(xa, xn, rx * 0.47 + 0.3, 9.0, rdx * 0.47, rdy * 0.47, 1.1); vec2 q = wp.xz * 0.21 + (n1.rg - 0.5) * 0.9; Tx v = lay(ga, gn, q, 6.0, dx * 0.21, dy * 0.21, 0.9); tmix(u, v, smoothstep(0.45, 0.8, k.a + n3.g * 0.3 - 0.15)); u.c *= 1.05; tmix(t, u, ks * 0.60); }
	// bare sandstone, polished by the wind and cracked by frost
	float kg = smoothstep(0.34, 0.62, k.g + (n2.r - 0.5) * 0.45); if (kg > 0.01) { Tx u = lay(ga, gn, wp.xz * 0.155, 2.0, dx * 0.155, dy * 0.155, 1.1); Tx v = lay(xa, xn, wp.xz * 0.47, 5.0, dx * 0.47, dy * 0.47, 0.8); u.c *= mix(vec3(1.0), v.c * 5.0, 0.6) * 1.04; u.n += v.n * 0.6; u.r = 0.74; tmix(t, u, kg); }
	// rubble below the walls
	float kb = smoothstep(0.34, 0.66, k.b + (n2.g - 0.5) * 0.5); if (kb > 0.01) tmix(t, lay(ga, gn, wp.xz * 0.34, 3.0, dx * 0.34, dy * 0.34, 1.2), kb);
	// river bank: cracked mud, dark where it is wet
	float km = (1.0 - smoothstep(1.3, 3.2, wp.y + (n2.r - 0.5) * 1.2)) * (1.0 - smoothstep(0.2, 0.45, sl)); float wet = 0.0; if (km > 0.01) { tmix(t, lay(ga, gn, wp.xz * 0.27, 8.0, dx * 0.27, dy * 0.27, 1.0), km); wet = (1.0 - smoothstep(0.25, 0.95, wp.y + (n2.b - 0.5) * 0.4)) * km; }
	// stones and hollows of half a metre to some metres: what the eye reads at the distance of the next bend
	float mid = smoothstep(8.0, 40.0, dist) * (1.0 - smoothstep(350.0, 900.0, dist)) * (1.0 - 0.75 * k.a); if (mid > 0.01) { mat2 R = mat2(vec2(0.82, 0.57), vec2(-0.57, 0.82)); vec2 q = R * wp.xz, qx = R * dx, qy = R * dy; Tx u = lay(xa, xn, q * 0.090, 7.0, qx * 0.090, qy * 0.090, 1.0), v = lay(ga, gn, q * 0.031, 3.0, qx * 0.031, qy * 0.031, 1.0); t.c *= mix(vec3(1.0), clamp(mix(u.c, v.c, 0.45) * 5.0, 0.3, 2.4), mid * 0.9); t.n += (u.n + v.n * 0.7) * mid * 0.6; }
	else { vec2 q = rx * 0.083; t.c *= mix(vec3(1.0), clamp(textureGrad(xa, vec3(q, 9.0), rdx * 0.083, rdy * 0.083).rgb * 5.0, 0.5, 1.7), 0.5); }
	// the photograph from the air has one point per metre. Close by it only gives the hue, its spots are left to real plants and stones
	float pl = 3.0 * (1.0 - smoothstep(45.0, 190.0, dist)); pl = max(pl, 3.0 * smoothstep(0.20, 0.38, sl)); vec3 m = warm(pl > 0.02 ? textureLod(alb, uv + (n3.rg - 0.5) * 0.00018, pl).rgb : texture(alb, uv + t.n.xz * 0.00008).rgb);
	g.c = m * clamp(pow(t.c * 5.0, vec3(1.0 + 0.55 * (1.0 - far))), 0.10, 3.4) * mix(0.84, 1.03, n1.r); g.c *= mix(1.0, 0.45, wet); { vec4 vs = textureLod(vegl, uv, 0.0); g.c = mix(g.c, g.c * vec3(0.70, 0.78, 0.56), smoothstep(0.35, 0.9, vs.a) * 0.6); }
	g.n = normalize(wn + t.n * detail * (1.0 - far * 0.45)); g.rough = mix(mix(0.93, clamp(t.r, 0.4, 1.0), 0.55), 0.25, wet); g.ao = mix(1.0, t.ao, 0.85); g.h = t.h; g.c = earthy(g.c);
	if (kr > 0.005) { Ground w = wall(wp, wn, pn, dist, 1.0, dpx, dpy); float q = smoothstep(0.0, 1.0, clamp(kr + (w.h - g.h) * 3.0 * kr * (1.0 - kr), 0.0, 1.0)); g.c = mix(g.c, w.c, q); g.n = normalize(mix(g.n, w.n, q)); g.rough = mix(g.rough, w.rough, q); g.ao = mix(g.ao, w.ao, q); g.h = mix(g.h, w.h, q); }
	g.c = mix(vec3(dot(g.c, vec3(0.3, 0.6, 0.1))), g.c, mix(1.0, 0.60, night)); if (track_p.w > 0.5 && dist < 70.0) print_lay(g.c, g.n, g.rough, g.ao, wp, (1.0 - kr) * (1.0 - kg * 0.9), dist, wetness);
	return g;
}
