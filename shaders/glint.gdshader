shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
// a light seen from afar: core, halo, never smaller than a pixel or two
instance uniform vec4 tint = vec4(1.0, 0.8, 0.5, 1.0); instance uniform float big = 1.0; varying vec2 q;
void vertex() { q = UV * 2.0 - 1.0; vec3 o = MODEL_MATRIX[3].xyz; float d = distance(o, CAMERA_POSITION_WORLD); float s = big * (0.55 + d * 0.006); POSITION = PROJECTION_MATRIX * (VIEW_MATRIX * vec4(o, 1.0) + vec4(q * s, 0.05, 0.0)); }
void fragment() { float r = length(q); float a = exp(-r * r * 38.0) * 3.0 + exp(-r * r * 6.0) * 0.30 + 0.05 * max(1.0 - r, 0.0); ALBEDO = tint.rgb * a * tint.a * smoothstep(1.0, 0.8, r); }
