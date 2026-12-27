shader_type canvas_item;
// frosted dark glass: rounded panel, soft drop shadow, thin light edge, the scene behind it out of focus
uniform sampler2D scr : hint_screen_texture, filter_linear_mipmap, repeat_disable;
uniform vec4 tint : source_color = vec4(0.10, 0.10, 0.105, 0.72); uniform float blur = 4.2; uniform vec2 size = vec2(100.0); uniform vec4 line : source_color = vec4(0.80, 0.82, 0.84, 0.26); uniform float rad = 12.0; uniform float glow = 0.0; uniform vec4 accent : source_color = vec4(1.0, 0.62, 0.18, 1.0); uniform float pad = 26.0;
varying vec2 vp;
void vertex() { vp = UV * size + (UV * 2.0 - 1.0) * pad; VERTEX = vp; }
void fragment() {
	vec2 c = size * 0.5; vec2 q = abs(vp - c) - c + rad; float d = length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - rad; float m = clamp(0.5 - d, 0.0, 1.0);
	vec2 px = SCREEN_PIXEL_SIZE * exp2(blur) * 0.75; vec3 b = textureLod(scr, SCREEN_UV, blur).rgb * 2.0; for (int i = 0; i < 8; i++) { float a = float(i) * 0.785398; b += textureLod(scr, SCREEN_UV + vec2(cos(a), sin(a)) * px * (i % 2 == 0 ? 1.0 : 1.8), blur).rgb; } b *= 0.1;
	float v = clamp(vp.y / size.y, 0.0, 1.0); vec3 f = mix(b * 0.85, tint.rgb * mix(1.12, 0.80, v), tint.a); f += 0.020 * (1.0 - v);
	float e = smoothstep(1.7, 0.4, abs(d + 0.9)); f = mix(f, line.rgb, e * line.a * mix(1.25, 0.65, v)); f = mix(f, accent.rgb, glow * smoothstep(size.x * 0.6, 0.0, vp.x) * 0.35);
	float sh = 0.42 * exp(-max(d, 0.0) / 9.0) * (1.0 - m) * smoothstep(pad, pad * 0.5, d); COLOR = vec4(f * m, max(m, sh) * COLOR.a); COLOR.rgb = m > 0.0 ? f : vec3(0.0); COLOR.rgb = mix(vec3(0.0), f, m / max(max(m, sh), 1e-3));
}
