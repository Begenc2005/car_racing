// The big LED screens over the streets: what is on them now, the light they throw on everything around and their mirror image on wet asphalt and paint.
global uniform sampler2D scr_tex : source_color, filter_linear_mipmap, repeat_disable;
global uniform vec4 scr_a0; global uniform vec4 scr_a1; global uniform vec4 scr_a2;   // centre of the three nearest, seed (+2 for upright ones, +4 for two sided ones)
global uniform vec4 scr_b0; global uniform vec4 scr_b1; global uniform vec4 scr_b2;   // facing x and z, half width, half height
global uniform vec3 scr_c0; global uniform vec3 scr_c1; global uniform vec3 scr_c2;   // mean colour of what they show, times weight and brightness
global uniform vec4 scr_w;      // their weights, brightness (0: daylight drowns them)
global uniform float scr_clock;
vec4 scr_rect(int i, bool tall) { return tall ? vec4(float(i % 8) * 240.0, 1080.0 + float(i / 8) * 480.0, 240.0, 480.0) / 2048.0 : vec4(float(i % 3) * 640.0, float(i / 3) * 360.0, 640.0, 360.0) / 2048.0; }
/// picture now, picture before, seconds since the change
vec3 scr_now(float seed, bool tall) { float t = scr_clock / 7.0 + seed * 9.0; float n = tall ? 16.0 : 9.0; float k = floor(t) * (tall ? 5.0 : 4.0) + floor(seed * n); return vec3(mod(k, n), mod(k - (tall ? 5.0 : 4.0), n), fract(t) * 7.0); }
vec3 scr_pix(vec2 uv, int i, bool tall, float lod) { vec4 r = scr_rect(i, tall); vec2 e = vec2(exp2(lod) * 0.5 / 2048.0); return textureLod(scr_tex, clamp(r.xy + uv * r.zw, r.xy + e, r.xy + r.zw - e), lod).rgb; }
vec3 scr_soft(float s, vec2 uv, float lod) { bool tall = mod(floor(s * 0.5), 2.0) > 0.5; vec3 n = scr_now(fract(s), tall); return mix(scr_pix(uv, int(n.y), tall, lod), scr_pix(uv, int(n.x), tall, lod), clamp(n.z / 0.7, 0.0, 1.0)); }
vec3 scr_one(vec4 a, vec4 b, vec3 c, vec3 p, vec3 n) {
	vec3 v = a.xyz - p; float d2 = dot(v, v); vec3 w = v * inversesqrt(d2 + 1e-3); float cs = -(w.x * b.x + w.z * b.y); if (a.w >= 4.0) cs = abs(cs); float area = b.z * b.w * 4.0;
	return c * (area * max(cs, 0.0) * max(dot(n, w) * 0.8 + 0.2, 0.0) / (3.14159 * d2 + area));
}
/// light that falls from the screens on a surface
vec3 scr_light(vec3 p, vec3 n) { return scr_one(scr_a0, scr_b0, scr_c0, p, n) + scr_one(scr_a1, scr_b1, scr_c1, p, n) + scr_one(scr_a2, scr_b2, scr_c2, p, n); }
vec4 scr_hit(vec4 a, vec4 b, vec3 p, vec3 d, float rough) {
	vec3 f = vec3(b.x, 0.0, b.y); float dn = dot(d, f); if (dn > 0.0 && a.w < 4.0 || abs(dn) < 1e-4) return vec4(0.0);
	float t = dot(a.xyz - p, f) / dn; if (t < 0.0) return vec4(0.0);
	vec3 q = p + d * t - a.xyz; vec3 r = vec3(b.y, 0.0, -b.x) * (dn < 0.0 ? 1.0 : -1.0); vec2 h = vec2(dot(q, r), q.y) / b.zw; float bl = 0.02 + rough * t * 0.55; vec2 bw = min(vec2(bl) / b.zw, vec2(1.5)) + 0.01;
	vec2 m = smoothstep(1.0 + bw, 1.0 - min(bw, vec2(0.9)), abs(h)); float k = m.x * m.y; if (k < 0.003) return vec4(0.0);
	return vec4(scr_soft(a.w, clamp(vec2(h.x, -h.y) * 0.5 + 0.5, 0.0, 1.0), clamp(log2(bl / b.z * 320.0 + 1.0), 0.0, 7.0)), k);
}
/// the screens in a mirror: colour and how much of the ray they take
vec4 scr_mirror(vec3 p, vec3 d, float rough) {
	if (scr_w.w < 0.01) return vec4(0.0);
	vec4 x = scr_hit(scr_a0, scr_b0, p, d, rough); x.a *= scr_w.x; vec4 y = scr_hit(scr_a1, scr_b1, p, d, rough); y.a *= scr_w.y; vec4 z = scr_hit(scr_a2, scr_b2, p, d, rough); z.a *= scr_w.z;
	vec4 o = vec4(x.rgb * x.a, x.a); o += vec4(y.rgb * y.a, y.a) * (1.0 - o.a); o += vec4(z.rgb * z.a, z.a) * (1.0 - o.a); return vec4(o.rgb * scr_w.w, o.a);
}
