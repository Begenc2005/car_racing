shader_type spatial;
// Hot metal streak: always faces the camera, never thicker than a few pixels, fades next to the lens.
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
varying float nearf;
void vertex() {
	vec3 o = MODEL_MATRIX[3].xyz; vec3 ax = MODEL_MATRIX[1].xyz; float s = length(ax); ax /= max(s, 1e-4);
	vec3 to = CAMERA_POSITION_WORLD - o; float d = length(to);
	vec3 side = normalize(cross(ax, to / max(d, 1e-3)) + vec3(1e-5));
	float w = clamp(d * 0.0016, 0.003, 0.03) * s;
	vec3 wp = o + side * VERTEX.x * 2.0 * w + ax * VERTEX.y * s * 0.30;
	VERTEX = (inverse(MODEL_MATRIX) * vec4(wp, 1.0)).xyz;
	nearf = smoothstep(1.2, 3.0, d);
}
void fragment() {
	float t = UV.y; float a = (1.0 - abs(UV.x * 2.0 - 1.0)); a *= smoothstep(1.0, 0.0, t) * smoothstep(0.0, 0.08, t);
	ALBEDO = COLOR.rgb * mix(vec3(5.0, 2.6, 0.9), vec3(9.0, 7.5, 5.0), pow(1.0 - t, 4.0)); ALPHA = clamp(a * COLOR.a * nearf, 0.0, 1.0);
}
