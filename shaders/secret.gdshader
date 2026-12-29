shader_type spatial;
render_mode cull_back;
// outline of the car that has not been won yet: black cloth with a thin warm edge
void fragment() {
	float f = pow(1.0 - clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0), 5.0);
	float s = 0.5 + 0.5 * sin(TIME * 0.9 + (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).z * 1.4);
	ALBEDO = vec3(0.004); ROUGHNESS = 0.85; SPECULAR = 0.12; METALLIC = 0.0;
	EMISSION = vec3(1.0, 0.36, 0.06) * f * (0.05 + 0.22 * s);
}
