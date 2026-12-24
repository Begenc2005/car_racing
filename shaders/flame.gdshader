shader_type spatial;
render_mode blend_add, unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
uniform float power = 0.0; uniform vec3 core : source_color = vec3(0.8, 0.9, 1.0); uniform vec3 edge : source_color = vec3(0.1, 0.3, 1.0);
varying float v;
void vertex() { v = 1.0 - UV.y; float w = 0.55 + 1.5 * v * (1.0 - v) * 2.0; VERTEX.xz *= w * (0.92 + 0.12 * sin(TIME * 61.0 + v * 11.0)); }
void fragment() {
	float n = texture(noise_tex, vec2(UV.x * 1.0, v * 0.55 - TIME * 3.4)).r; float n2 = texture(noise_tex, vec2(UV.x * 2.0 + 0.3, v * 1.3 - TIME * 5.1)).g;
	float body = pow(1.0 - v, 1.15) * smoothstep(0.0, 0.05, v + 0.03) * smoothstep(0.10, 0.75, n * 0.6 + n2 * 0.5 + 0.55 - v * 0.95); float f = pow(clamp(abs(dot(normalize(NORMAL), VIEW)), 0.0, 1.0), 1.8);
	float dia = 1.0 + 0.9 * pow(0.5 + 0.5 * cos(v * 26.0), 3.0) * (1.0 - v); float hot = pow(1.0 - v, 2.2) * f;
	ALBEDO = mix(edge, core, clamp(hot * 1.5, 0.0, 1.0)) * (0.8 + 3.6 * hot) * dia; ALPHA = clamp(body * f * power, 0.0, 1.0);
}
