// the pit garage: where the evening sun gets in (four tall windows in the west wall, a band of windows in the south wall, two skylights)
const vec3 HSUN = vec3(-0.51796, 0.30879, 0.79687);
float hall_bay(float u, float a, float b, float n) { float k = (u - a) / (b - a) * n; float f = fract(k) * (b - a) / n; float w = (b - a) / n; float e = smoothstep(0.26, 0.36, f) * smoothstep(0.26, 0.36, w - f); float p = abs(fract((f - 0.31) / (w - 0.62) * 4.0 + 0.5) - 0.5) * (w - 0.62) / 4.0; return step(a, u) * step(u, b) * e * smoothstep(0.015, 0.045, p); }
float hall_sun(vec3 p) {
	float tz = (10.2 - p.z) / HSUN.z, tx = (-11.1 - p.x) / HSUN.x, ty = (7.6 - p.y) / HSUN.y;
	if (ty < tz && ty < tx) { vec3 q = p + HSUN * ty; return step(1.95, abs(q.x)) * step(abs(q.x), 3.45) * step(-9.0, q.z) * step(q.z, 8.0); }
	if (tz < tx) { vec3 q = p + HSUN * tz; return hall_bay(q.x, -10.8, 9.3, 4.0) * smoothstep(0.86, 0.96, q.y) * smoothstep(6.74, 6.64, q.y); }
	vec3 q = p + HSUN * tx; float z = q.z; float a = smoothstep(9.8, 9.7, z) * smoothstep(5.10, 5.20, z) + smoothstep(4.50, 4.40, z) * smoothstep(-0.20, -0.10, z) + smoothstep(-0.80, -0.90, z) * smoothstep(-5.50, -5.40, z) + smoothstep(-6.10, -6.20, z) * smoothstep(-10.8, -10.7, z); return a * smoothstep(3.2, 3.3, q.y) * smoothstep(6.7, 6.6, q.y);
}
