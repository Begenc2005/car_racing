// a front of sand that rolls over the land, and banks of fog one drives into. Both are seen from outside as well as from inside
global uniform vec4 storm_p;      // a point of the front (x, z) and the way it travels (x, z): behind the front the air is full of sand
global uniform vec4 storm_q;      // sand per metre, height of the wall, time of its churning, share at the eye
global uniform vec4 storm_c;      // colour of the sand in the light of the hour; w unused
global uniform vec4 fog_b;        // fog bank: height of its upper side, how fast it thins out above, density below, patchiness

global uniform sampler2D storm_w : filter_linear_mipmap_anisotropic, repeat_enable;      // the face of the wall: depth, light from the right, light from the left, outline
vec4 wall_at(vec2 q, float lod) { float v = q.y / storm_q.y; if (v > 0.995) return vec4(0.0); vec2 d = (textureLod(storm_n, vec2(q.x * 0.0009, v * 0.22 - storm_q.z * 0.006), 5.0).rg - 0.5) * vec2(0.030, 0.060); vec2 uv = vec2(q.x / (storm_q.y * 3.2), 1.0 - clamp(v, 0.003, 0.995)) + d * smoothstep(0.0, 0.25, v); uv.y = clamp(uv.y, 0.004, 0.996); return textureLod(storm_w, uv, lod); }
// light that is added and how much of what lies behind comes through
vec4 veils(vec3 o, vec3 r, float d, vec3 hz) {
	vec3 c = vec3(0.0); float T = 1.0;
	if (fog_b.z > 0.00001) {
		float y0 = o.y - fog_b.x, y1 = y0 + r.y * d, k = fog_b.y, dy = y1 - y0; float a = min(y0, 0.0), b = min(y1, 0.0); float I;      // full below the surface, fading out above it
		float e0 = exp(-max(y0, 0.0) * k), e1 = exp(-max(y1, 0.0) * k); if (abs(dy) < 0.5) I = d * e0; else { float above = abs(e0 - e1) / k, below = abs(a - b); I = d * (above + below) / abs(dy); }
		vec3 p = o + r * min(d * 0.5, 90.0); float pn = textureLod(storm_n, p.xz * 0.0013 + storm_q.z * 0.0007, 0.0).r * 0.6 + textureLod(storm_n, p.xz * 0.0061 - storm_q.z * 0.0015, 0.0).g * 0.4; T = exp(-I * fog_b.z * mix(1.0, smoothstep(0.30, 0.66, pn) * 1.9, fog_b.w)); hz = mix(hz, vec3(dot(hz, vec3(0.3, 0.6, 0.1))), 0.35); c = hz * (1.0 - T);
	}
	if (storm_q.x > 0.00001) {
		vec2 w = storm_p.zw, sd = vec2(-w.y, w.x); vec2 q0 = o.xz - storm_p.xy; float s0 = dot(q0, w), ds = dot(r.xz, w); float y0 = o.y - storm_c.w; float ta = 0.0, tb = d, al = 1.0; vec3 sc = storm_c.rgb * 0.74; float str = clamp(storm_q.x / 0.030, 0.0, 1.0);
		if (s0 > 0.0) { vec3 pe = o + r * d; float se = dot(pe.xz - storm_p.xy, w); if (ds < -0.0005 && se < 190.0) { float td = min(d, (s0 - 20.0) / -ds); pe = o + r * td; se = dot(pe.xz - storm_p.xy, w); float n = textureLod(storm_n, vec2(dot(pe.xz, sd) * 0.006, se * 0.010 + storm_q.z * 0.05), 1.0).r; float f = smoothstep(190.0, 0.0, se + 90.0 * n) * exp(-max(pe.y - storm_c.w, 0.0) / (10.0 + 26.0 * n)) * str; f = clamp(f * 1.5, 0.0, 0.95); c = c * (1.0 - f) + storm_c.rgb * 0.86 * f; T *= 1.0 - f; } }
		if (s0 > -60.0) {      // outside: where does the eye meet the swelling face
			if (ds > -0.0005) return vec4(c, T); float t = max((s0 - 30.0) / -ds, 0.0); if (t > d + 120.0 / -ds) return vec4(c, T); float lod = clamp(log2(max(t, 1.0) * 0.0016 / (storm_q.y * 3.2 / 2048.0)) - 0.5, 0.0, 6.0); vec4 h = vec4(0.0);
			for (int i = 0; i < 2; i++) { vec3 p = o + r * t; h = wall_at(vec2(dot(p.xz - storm_p.xy, sd), p.y - storm_c.w), max(lod, 3.0 - float(i) * 3.0)); t = max((s0 - 20.0 + h.r * 30.0) / -ds, 0.0); }
			ta = t; if (ta > d) return vec4(c, T); vec3 p = o + r * ta; float v = (p.y - storm_c.w) / storm_q.y; al = h.a * str; float side = dot(sun_dir.xz, sd); float face = dot(normalize(sun_dir.xz + 1e-4), -w) * -1.0; float li = mix(h.b, h.g, smoothstep(-0.5, 0.5, side)); li = mix(li * 0.55 + 0.10, li, smoothstep(-0.7, 0.3, face)); float sk = smoothstep(0.16, 0.0, v); sc = storm_c.rgb * mix(0.16, 1.62, li * li * (1.6 - 0.6 * li)) * mix(0.82, 1.06, clamp(v, 0.0, 1.0)); sc = mix(sc, storm_c.rgb * 0.80, sk * 0.75); sc = mix(sc, storm_c.rgb * 0.74, smoothstep(160.0, 10.0, s0));
		} else { float fw = pow(max(dot(r, normalize(sun_dir + vec3(0.0, 1e-4, 0.0))), 0.0), 4.0); vec2 gq = vec2(atan(r.x, r.z) * 1.1, r.y * 1.6); float gn = textureLod(storm_n, gq * vec2(0.5, 1.2) + vec2(storm_q.z * 0.045, storm_q.z * 0.006), 4.0).r; sc *= (0.80 + 0.55 * fw + 0.10 * clamp(r.y * 2.0, -1.0, 1.0)) * (0.80 + 0.40 * gn); }
		if (tb > ta) { float dn = storm_q.x; if (s0 <= -60.0) { float n = textureLod(storm_n, (o.xz + r.xz * min(d * 0.5, 30.0)) * 0.012 - w * storm_q.z * 0.16, 2.0).r; dn *= smoothstep(-40.0, -170.0, s0) * (0.65 + 0.7 * n); } float od = dn * (tb - ta) * (s0 > -60.0 ? 1.6 : 1.0); float ts = exp(-od) * (1.0 - smoothstep(3.0, 4.6, od)); ts = mix(1.0, ts, al); c = c * ts + sc * (1.0 - ts); T *= ts; }
	}
	return vec4(c, T);
}
