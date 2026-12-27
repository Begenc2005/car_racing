/// the glow around a low sun is squeezed but keeps its colour, otherwise the film turns half the sky white
vec3 sky_knee(vec3 c, float k) {
	if (k <= 0.0) return c;
	float m = max(max(c.r, c.g), max(c.b, 1e-4)); if (m <= k) return c;
	float s = k * 1.15; float f = (k + s * (1.0 - exp((k - m) / s))) / m; return c * f * mix(vec3(1.0), vec3(1.12, 0.80, 0.56), smoothstep(k, k * 9.0, m));
}
