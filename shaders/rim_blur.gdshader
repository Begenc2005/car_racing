shader_type spatial;
render_mode blend_mix, cull_back, shadows_disabled;
uniform sampler2D tex : source_color, filter_linear_mipmap;
uniform float amount = 0.0;
uniform float rim_r = 0.72;
void fragment() {
	vec4 c = texture(tex, UV);
	float r = length(UV - 0.5) * 2.0;
	ALBEDO = min(c.rgb, vec3(0.75)) * 0.42; METALLIC = 0.8; ROUGHNESS = 0.38;
	ALPHA = clamp(amount, 0.0, 1.0) * clamp(c.a * 1.05, 0.0, 1.0) * (1.0 - smoothstep(rim_r - 0.02, rim_r, r));
}
