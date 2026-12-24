shader_type canvas_item;
uniform sampler2D scr : hint_screen_texture, filter_linear_mipmap, repeat_disable;
uniform vec4 tint : source_color = vec4(0.03, 0.04, 0.06, 0.72); uniform float blur = 3.2; uniform float skew = 0.0; uniform vec2 size = vec2(100.0); uniform vec4 line : source_color = vec4(1.0, 1.0, 1.0, 0.10); uniform float glow = 0.0; uniform vec4 accent : source_color = vec4(1.0, 0.30, 0.12, 1.0);
void fragment() {
	vec2 p = UV * size; float sh = skew * (1.0 - UV.y); float l = p.x - sh; float r = size.x - skew + sh - p.x; float m = clamp(min(l, r) + 0.5, 0.0, 1.0) * clamp(min(p.y, size.y - p.y) + 0.5, 0.0, 1.0);
	vec3 b = textureLod(scr, SCREEN_UV, blur).rgb; vec3 c = mix(b, tint.rgb, tint.a); c += (1.0 - UV.y) * 0.020;
	float e = 1.0 - clamp(min(min(l, r), min(p.y, size.y - p.y)) - 0.6, 0.0, 1.0); c = mix(c, line.rgb, e * line.a); c = mix(c, accent.rgb, glow * smoothstep(size.x * 0.5, 0.0, l) * 0.35);
	COLOR = vec4(c, m * COLOR.a);
}
