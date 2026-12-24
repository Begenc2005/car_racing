shader_type canvas_item;
uniform float amount = 0.0; uniform vec4 col : source_color = vec4(0.75, 0.9, 1.0, 1.0); uniform float rain = 0.0; uniform sampler2D scr : hint_screen_texture, filter_linear, repeat_disable; uniform float vig = 0.35; uniform float flash = 0.0; uniform vec4 fcol : source_color = vec4(1.0);
float h1(float n) { return fract(sin(n * 127.1) * 43758.5453); }
vec2 drop(vec2 uv, float t, float s) {
	vec2 g = vec2(s * 1.8, s); vec2 q = uv * g; float cx = floor(q.x); q.y += t * (0.35 + 0.5 * h1(cx + s)) + h1(cx * 3.1) * 9.0; vec2 c = vec2(cx, floor(q.y)); vec2 f = fract(q) - 0.5; float r = h1(c.x * 17.0 + c.y * 59.0 + s); vec2 o = (vec2(h1(r * 91.0), h1(r * 37.0)) - 0.5) * 0.5; vec2 d = (f - o) * vec2(1.0, 1.0 * g.x / g.y); float m = smoothstep(0.13, 0.05, length(d)) * step(0.72, r); return d * m;
}
void fragment() {
	vec2 p = SCREEN_UV - 0.5; float r = length(p) * 1.414; vec4 o = vec4(0.0);
	if (rain > 0.01) { vec2 u = SCREEN_UV * vec2(1.78, 1.0); vec2 d = drop(u, TIME * 0.5, 9.0) + drop(u + 3.7, TIME * 0.8, 15.0) * 0.7; if (dot(d, d) > 1e-6) { o = vec4(textureLod(scr, SCREEN_UV - d * 0.9, 0.0).rgb * 1.05, clamp(rain, 0.0, 1.0) * 0.9); } }
	float v = smoothstep(0.55, 1.25, r) * vig; o = mix(o, vec4(0.0, 0.0, 0.0, max(o.a, v)), v);
	if (amount > 0.01) { float a = atan(p.y, p.x) * 24.0; float k = floor(a); float n = h1(k + floor(TIME * 22.0 + h1(k) * 9.0) * 1.7); float w = smoothstep(0.5, 0.1, abs(fract(a) - 0.5)); float s = step(0.76, n) * w * smoothstep(0.55 + 0.3 * h1(k * 3.0), 1.15, r) * amount; o = mix(o, vec4(col.rgb, 1.0), s * 0.55); o.a = max(o.a, s * 0.45); }
	if (flash > 0.0) o = mix(o, vec4(fcol.rgb, 1.0), flash);
	COLOR = o;
}
