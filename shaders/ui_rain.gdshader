shader_type canvas_item;
// Falling rain and drops on the lens. Streaks are parallel lines in the world, drawn on three cylinders
// around the rain's direction as seen from the moving camera, so they lean and stretch with speed.
render_mode unshaded;
uniform sampler2D scr : hint_screen_texture, filter_linear_mipmap, repeat_disable;
uniform float rain = 0.0; uniform float lens = 0.0; uniform vec3 ax = vec3(0.0, -1.0, 0.0); uniform float len = 0.4; uniform float trav = 0.0; uniform vec2 tanf = vec2(1.0, 0.6);
float h1(float n) { n = fract(n * 0.1031); n *= n + 33.33; n *= n + n; return fract(n); }
float h2(vec2 p) { vec3 q = fract(vec3(p.xyx) * 0.1031); q += dot(q, q.yzx + 33.33); return fract((q.x + q.y) * q.z); }
float layer(float phi, float z, float s, float R, float N, float W, float px, float seed) {
	float a = phi * N; float k = mod(floor(a), N); float rk = h2(vec2(k, seed)); float f = (fract(a) - 0.5 - (rk - 0.5) * 0.6) / N * TAU * s;   // angular distance from the drop's line
	const float C = 5.0; float y = (z - trav * (0.92 + 0.16 * rk)) / C + rk * 37.0; float c = floor(y); float rc = h2(vec2(k * 1.7 + seed, mod(c, 128.0)));
	float d = (fract(y) - rc * 0.8 - 0.1) * C; float e = len * (0.6 + 0.8 * rk); float along = smoothstep(0.0, e * 0.35, d + e * 0.5) * smoothstep(e * 0.5, e * 0.1, d);
	float w = max(W / R, px * 0.9); return smoothstep(w, w * 0.15, abs(f)) * along * step(0.45, rc) * min(W / R / w, 1.0);
}
vec3 bead(vec2 p, float cell, float t, float seed) {   // xy = refraction offset, z = mask
	vec2 q = p / cell; vec2 c = floor(q); float r = h2(c + seed); float life = t * (0.05 + 0.10 * h2(c + seed + 7.0)) + r * 9.0; float n = floor(life); float a = fract(life); float r2 = h2(c + n * 3.7 + seed); vec2 o = vec2(h2(c + n + seed + 1.3), h2(c + n + seed + 5.1)) * 0.5 + 0.25;
	float rad = (0.05 + 0.13 * r2 * r2) * smoothstep(0.0, 0.04, a) * (1.0 - smoothstep(0.55, 1.0, a) * 0.8); vec2 d = fract(q) - o; d.y *= 0.82; float l = length(d); float m = smoothstep(rad, rad * 0.72, l) * step(0.62, h2(c * 1.3 + n + seed + 11.0)); return vec3(d / max(rad, 1e-3), m);
}
void fragment() {
	vec4 o = vec4(0.0); vec2 uv = SCREEN_UV;
	if (rain > 0.01) {
		vec3 rd = normalize(vec3((uv.x * 2.0 - 1.0) * tanf.x, (1.0 - uv.y * 2.0) * tanf.y, -1.0)); vec3 A = normalize(ax); vec3 t = normalize(cross(A, abs(A.y) < 0.95 ? vec3(0.0, 1.0, 0.0) : vec3(1.0, 0.0, 0.0))); vec3 b = cross(A, t);
		float c = dot(rd, A); vec2 q = vec2(dot(rd, t), dot(rd, b)); float s = length(q); float phi = atan(q.y, q.x) / TAU + 0.5; float cot = c / max(s, 0.02); float px = 2.0 * tanf.y * SCREEN_PIXEL_SIZE.y * abs(rd.z);
		float m = layer(phi, cot * 1.6, s, 1.6, 70.0, 0.0036, px, 1.0) * 0.55 + layer(phi, cot * 3.4, s, 3.4, 170.0, 0.0040, px, 2.0) * 0.75 + layer(phi, cot * 7.0, s, 7.0, 380.0, 0.0050, px, 3.0) * 0.9 + layer(phi, cot * 13.0, s, 13.0, 700.0, 0.0060, px, 4.0) * 0.8;
		m *= smoothstep(0.03, 0.22, s) * rain; vec3 bg = textureLod(scr, vec2(uv.x, uv.y - 0.03), 4.5).rgb; o = vec4(bg * 1.35 + vec3(0.10, 0.108, 0.12), clamp(m * 0.62, 0.0, 0.75));
	}
	if (lens > 0.01) {
		vec2 p = vec2(uv.x / SCREEN_PIXEL_SIZE.x * SCREEN_PIXEL_SIZE.y, uv.y); vec3 a = bead(p, 0.115, TIME, 3.0); vec3 b = bead(p + 3.7, 0.062, TIME * 1.3, 9.0); vec3 d = a.z > b.z ? a : b;
		float edge = smoothstep(0.16, 0.55, length((uv - 0.5) * vec2(1.0, 0.9))); d.z *= lens * edge;
		if (d.z > 0.003) { float l2 = dot(d.xy, d.xy); vec3 r = textureLod(scr, uv - d.xy * vec2(0.055, 0.075), 3.2).rgb; float rim = smoothstep(0.35, 1.0, l2); r = r * (1.12 - 0.55 * rim * step(0.0, -d.y) - 0.2 * rim) + 0.10 * smoothstep(0.30, 0.0, length(d.xy - vec2(-0.32, -0.42))); o = vec4(mix(o.rgb, r, d.z), max(o.a, d.z * 0.94)); }
	}
	COLOR = o;
}
