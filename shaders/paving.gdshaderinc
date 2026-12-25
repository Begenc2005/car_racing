// large stone slabs in running bond: joints, a tone per slab, wear, spots.  c = scanned stone, p = metres
vec3 paving(vec3 c, vec2 p, vec3 m, out float joint) {
	vec2 s = vec2(0.90, 0.60); vec2 q = p / s; float row = floor(q.y); q.x += 0.5 * mod(row, 2.0); vec2 id = vec2(floor(q.x), row); vec2 f = fract(q);
	vec2 w = fwidth(p) * 0.75 + 0.0045; vec2 d = min(f, 1.0 - f) * s; vec2 e = 1.0 - smoothstep(vec2(0.0), w + 0.004, d - 0.003); vec2 fd = clamp(0.012 / w, 0.0, 1.0); joint = max(e.x * fd.x, e.y * fd.y);
	float h = hash21(id); float h2 = hash21(id + 37.0); float far = clamp(max(w.x, w.y) * 1.6, 0.0, 1.0);
	vec3 t = mix(vec3(0.86, 0.84, 0.81), vec3(0.70, 0.71, 0.73), h2 * h2) * mix(0.84, 1.10, h); t = mix(t, vec3(0.80, 0.79, 0.77), far);
	c *= t * mix(0.80, 1.06, smoothstep(0.25, 0.75, m.g)); c *= 1.0 - 0.16 * smoothstep(0.62, 0.80, m.b);
	vec2 g = p * 1.7; vec2 gi_ = floor(g); vec2 go = vec2(hash21(gi_), hash21(gi_ + 9.0)) * 0.7 + 0.15; float spot = step(0.80, hash21(gi_ + 71.0)) * (1.0 - smoothstep(0.018, 0.030, length((fract(g) - go) / 1.7))) * (1.0 - far); c *= 1.0 - 0.42 * spot;
	return c * 0.80 * mix(1.0, 0.42, joint);
}
