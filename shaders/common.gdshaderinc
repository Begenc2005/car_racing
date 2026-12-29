global uniform float wetness;
global uniform float land_on;     // 1 in the highlands, 0 in the city
global uniform float rain_amount;
global uniform float night;
global uniform vec4 sun_color : source_color;
global uniform vec3 sun_dir;
const vec3 LAMP_COL = vec3(1.0, 0.66, 0.36);
float hash21(vec2 p) { vec3 q = fract(vec3(p.xyx) * 0.1031); q += dot(q, q.yzx + 33.33); return fract((q.x + q.y) * q.z); }
vec3 unpack_n(vec2 rg, float s) { vec2 n = (rg * 2.0 - 1.0) * s; return vec3(n, sqrt(max(1.0 - dot(n, n), 0.05))); }
float lamp_at(sampler2D gm, vec3 wp) {
	if (land_on > 0.5) return 0.0;
	vec4 g = textureLod(gm, wp.xz / 2200.0 + 0.5, 0.0);
	float gy = g.r * 80.0 - 10.0;
	return g.g * g.g * 2.0 * exp(-max(wp.y - gy - 1.0, 0.0) * 0.13);
}

/// flood lights of the great bridges after dark: the colour wanders slowly along the span
vec3 bridge_show(vec3 p, float t) {
	float k = fract(t / 44.0 + p.x * 0.00035 + p.y * 0.0012) * 4.0; float f = smoothstep(0.55, 1.0, fract(k)); int i = int(k);
	vec3 a = i == 0 ? vec3(0.03, 0.42, 1.0) : (i == 1 ? vec3(0.42, 0.10, 1.0) : (i == 2 ? vec3(1.0, 0.07, 0.34) : vec3(1.0, 0.46, 0.10))); vec3 b = i == 0 ? vec3(0.42, 0.10, 1.0) : (i == 1 ? vec3(1.0, 0.07, 0.34) : (i == 2 ? vec3(1.0, 0.46, 0.10) : vec3(0.03, 0.42, 1.0)));
	return mix(a, b, f) * smoothstep(0.30, 0.75, night);
}
