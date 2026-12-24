shader_type spatial;
render_mode blend_mix, cull_back, depth_draw_always;
uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap; uniform vec4 col : source_color = vec4(0.035, 0.038, 0.045, 1.0); uniform vec4 fade : source_color = vec4(0.010, 0.012, 0.017, 1.0); varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	float n = texture(noise_tex, wp.xz * 0.11).r; float n2 = texture(noise_tex, wp.xz * 0.6 + 0.3).r; float r = length(wp.xz); float ve = 1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0); vec2 g = abs(fract(wp.xz / 2.4) - 0.5); float seam = smoothstep(0.497, 0.4995, max(g.x, g.y));
	ALBEDO = mix(col.rgb * (0.75 + 0.5 * n) * (1.0 - 0.7 * seam), fade.rgb, smoothstep(5.0, 16.0, r)); ROUGHNESS = 0.16 + 0.22 * n * n2; METALLIC = 0.0; SPECULAR = 0.55; ALPHA = clamp(mix(0.90, 0.48, pow(ve, 1.6)) + smoothstep(5.5, 11.0, r) + seam * 0.2, 0.0, 1.0);
}
