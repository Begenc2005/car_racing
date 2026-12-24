shader_type spatial;
render_mode blend_mix, unshaded, cull_disabled, depth_draw_never, shadows_disabled;
varying float a; varying float o;
void vertex() { a = COLOR.a * INSTANCE_CUSTOM.x; o = INSTANCE_CUSTOM.y; vec4 v = MODELVIEW_MATRIX * vec4(VERTEX, 1.0); v.xyz *= 0.9962; POSITION = PROJECTION_MATRIX * v; }
void fragment() { float e = smoothstep(0.0, 0.2, UV.x) * smoothstep(1.0, 0.8, UV.x); ALBEDO = vec3(0.006); float f = clamp(UV.y / o, 0.0, 1.0) * clamp((1.0 - UV.y) / o, 0.0, 1.0); ALPHA = a * e * f * (0.72 + 0.28 * step(0.5, fract(UV.x * 5.0))); }
