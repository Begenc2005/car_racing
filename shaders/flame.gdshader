shader_type spatial;
render_mode blend_add, unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled, world_vertex_coords;
// Exhaust jet: one streak along the axis (seen from the side) plus a stack of soft discs (seen from behind), so it is a volume from every angle.
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
uniform float power = 0.0; uniform vec3 core : source_color = vec3(0.8, 0.9, 1.0); uniform vec3 edge : source_color = vec3(0.1, 0.3, 1.0); uniform float len = 1.0; uniform float rad = 0.07;
varying flat float kind; varying flat float tt; varying flat float seen;
float prof(float t) { return 0.62 + 1.9 * t * (1.0 - t) - 0.35 * t; }
void vertex() {
	vec3 o = MODEL_MATRIX[3].xyz; vec3 ax = normalize(MODEL_MATRIX[1].xyz); vec3 to = normalize(CAMERA_POSITION_WORLD - o); float fl = 1.0 + 0.07 * sin(TIME * 67.0 + o.x * 3.0) + 0.05 * sin(TIME * 113.0); kind = UV2.y; tt = UV2.x; vec2 q = UV * 2.0 - 1.0; vec3 w;
	if (UV2.y > 0.5) { vec3 cr = cross(ax, to); seen = length(cr); vec3 side = cr / max(seen, 1e-3); w = o + ax * UV.y * len * fl + side * q.x * rad * 2.2; }
	else { vec3 c = o + ax * tt * len * fl * 0.92; vec3 f = normalize(CAMERA_POSITION_WORLD - c); vec3 r = normalize(cross(vec3(0.0, 1.0, 0.0), f)); vec3 u = cross(f, r); w = c + (r * q.x + u * q.y) * rad * prof(tt) * 2.1; seen = abs(dot(ax, f)); }
	VERTEX = w; NORMAL = to;
}
void fragment() {
	float a; float hot;
	if (kind > 0.5) {
		float v = UV.y; float x = abs(UV.x * 2.0 - 1.0) * 2.2 / 2.1 / prof(v); float n = texture(noise_tex, vec2(UV.x * 0.35, v * 0.45 * len - TIME * 3.6)).r; float n2 = texture(noise_tex, vec2(UV.x * 0.8 + 0.3, v * 1.1 * len - TIME * 5.3)).g;
		float br = smoothstep(1.0, 0.0, x + (n - 0.5) * 0.9 * v); float tip = smoothstep(1.0, 0.25, v + (n2 - 0.5) * 0.55); float dia = pow(0.5 + 0.5 * cos(v * len * 21.0), 4.0) * exp(-v * 3.2) * smoothstep(0.55, 0.0, x);   // shock diamonds
		hot = pow(br, 2.6) * exp(-v * 3.0) + dia * 1.1; a = br * br * tip * mix(0.85, 0.35, v) * smoothstep(0.0, 0.03, v) * seen;
	} else {
		float r = length(UV * 2.0 - 1.0); float n = texture(noise_tex, UV * 0.35 + vec2(TIME * 1.7, tt * 3.0 - TIME * 2.3)).r; float g = exp(-r * r * 5.0) * smoothstep(1.0, 0.7, r); hot = g * g * exp(-tt * 3.4) * 1.2; a = g * exp(-tt * 2.6) * (0.45 + 0.8 * n) * 0.30 * (0.25 + 0.75 * seen);
	}
	ALBEDO = (mix(edge, core, clamp(hot, 0.0, 1.0)) * (1.0 + 7.0 * hot)) * power; ALPHA = clamp(a * power, 0.0, 1.0);
}
