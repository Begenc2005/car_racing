shader_type spatial;
// White-hot metal: a hair-thin streak as long as the spark flies during one exposure, cooling from white to orange.
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled, world_vertex_coords;
varying float nearf; varying float age;
void vertex() {
	vec3 o = MODEL_MATRIX[3].xyz; vec3 ax = MODEL_MATRIX[1].xyz; vec3 to = CAMERA_POSITION_WORLD - o; float d = length(to); age = INSTANCE_CUSTOM.x;
	vec3 side = normalize(cross(ax, to / max(d, 1e-3)) + vec3(1e-5)); float w = clamp(d * 0.00085, 0.0016, 0.02); float len = clamp(INSTANCE_CUSTOM.y * 0.016, 0.02, 0.55);
	VERTEX = o + side * (UV.x * 2.0 - 1.0) * w + ax * (0.5 - UV.y) * len; nearf = smoothstep(0.8, 2.2, d);
}
void fragment() {
	float t = UV.y; float a = 1.0 - abs(UV.x * 2.0 - 1.0); a *= smoothstep(1.0, 0.15, t) * smoothstep(0.0, 0.06, t); float cool = clamp(age * 1.15, 0.0, 1.0);
	ALBEDO = mix(vec3(16.0, 12.5, 8.0), vec3(5.0, 1.5, 0.22), cool); ALPHA = clamp(a * (1.0 - cool * cool) * nearf, 0.0, 1.0);
}
