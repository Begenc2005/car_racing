global uniform float wetness;
global uniform float rain_amount;
global uniform float night;
global uniform vec4 sun_color : source_color;
global uniform vec3 sun_dir;
const vec3 LAMP_COL = vec3(1.0, 0.66, 0.36);
float hash21(vec2 p) { vec3 q = fract(vec3(p.xyx) * 0.1031); q += dot(q, q.yzx + 33.33); return fract((q.x + q.y) * q.z); }
vec3 unpack_n(vec2 rg, float s) { vec2 n = (rg * 2.0 - 1.0) * s; return vec3(n, sqrt(max(1.0 - dot(n, n), 0.05))); }
float lamp_at(sampler2D gm, vec3 wp) {
	vec4 g = textureLod(gm, wp.xz / 2200.0 + 0.5, 0.0);
	float gy = g.r * 80.0 - 10.0;
	return g.g * g.g * 2.0 * exp(-max(wp.y - gy - 1.0, 0.0) * 0.13);
}
