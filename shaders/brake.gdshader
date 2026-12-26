shader_type spatial;
// Brake disc that starts to glow when it is worked hard.
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
uniform float heat = 0.0;
void fragment() {
	vec2 q = UV * 2.0 - 1.0; float r = length(q); float ring = smoothstep(0.52, 0.60, r) * smoothstep(1.0, 0.95, r); float h = heat * mix(0.75, 1.0, smoothstep(0.55, 0.9, r)); float holes = 1.0 - 0.5 * smoothstep(0.35, 0.2, length(fract(vec2(atan(q.y, q.x) * 5.7296, r * 9.0)) - 0.5));
	ALBEDO = mix(vec3(0.55, 0.03, 0.0), vec3(4.5, 1.15, 0.12), h * h) * h; ALPHA = clamp(ring * holes * smoothstep(0.02, 0.35, h), 0.0, 1.0);
}
