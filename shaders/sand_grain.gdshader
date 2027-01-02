shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
// grains drawn long by their speed; always turned to the eye about their way
global uniform vec4 storm_c; uniform float amt = 1.0; varying float d;
void vertex() { vec3 a = normalize(MODEL_MATRIX[1].xyz), c = MODEL_MATRIX[3].xyz; vec3 v = normalize(CAMERA_POSITION_WORLD - c); vec3 s = normalize(cross(a, v)); float sc = length(MODEL_MATRIX[1].xyz); d = distance(c, CAMERA_POSITION_WORLD); vec3 p = c + (a * VERTEX.y + s * VERTEX.x * max(1.0, d * 0.16)) * sc; POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(p, 1.0); }
void fragment() { float x = 1.0 - abs(UV.x - 0.5) * 2.0, y = 1.0 - abs(UV.y - 0.5) * 2.0; ALBEDO = storm_c.rgb * 1.12; ALPHA = x * smoothstep(0.0, 0.5, y) * 0.42 * amt * smoothstep(1.5, 3.2, d) * (1.0 - smoothstep(16.0, 30.0, d)); }
