shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
// Amber hazard lamp: a hard bright filament with a small halo, seen from the side it points to.
instance uniform float pw = 0.0; instance uniform float face = 1.0;
varying float k;
void vertex() {
	vec3 p = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz; vec3 t = CAMERA_POSITION_WORLD - p; float d = length(t); vec3 V = t / d; float f = dot(V, normalize(MODEL_MATRIX[2].xyz) * face); k = pw * smoothstep(-0.25, 0.35, f);
	float s = 0.30 + 0.016 * d; vec3 o = p + V * 0.10 + (INV_VIEW_MATRIX[0].xyz * VERTEX.x + INV_VIEW_MATRIX[1].xyz * VERTEX.y) * s; POSITION = k > 0.002 ? PROJECTION_MATRIX * VIEW_MATRIX * vec4(o, 1.0) : vec4(0.0, 0.0, 2.0, 1.0);
}
void fragment() { float r = length(UV * 2.0 - 1.0); float a = max(1.0 - r, 0.0); ALBEDO = vec3(1.0, 0.36, 0.02) * (exp(-r * r * 22.0) * 3.2 + a * a * 0.22) * k; ALPHA = 1.0; }
