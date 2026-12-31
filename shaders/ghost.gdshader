shader_type spatial;
render_mode unshaded, blend_mix, cull_back, depth_draw_never, shadows_disabled;
// hologram of the best lap: glowing rims, faint body, thin scan lines
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	float f = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.2); float l = 0.82 + 0.18 * sin(wp.y * 90.0 - TIME * 5.0); float d = length(VERTEX);
	ALBEDO = mix(vec3(0.05, 0.34, 0.85), vec3(0.45, 0.86, 1.0), f) * 1.35 * l; ALPHA = (0.10 + 0.62 * f) * smoothstep(3.0, 9.0, d) * (1.0 - smoothstep(180.0, 260.0, d));
}
