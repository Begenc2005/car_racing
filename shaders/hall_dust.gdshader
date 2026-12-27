shader_type spatial;
render_mode blend_add, cull_disabled, unshaded, shadows_disabled, depth_draw_never, fog_disabled, world_vertex_coords;
// motes of dust adrift in the sunbeams
#include "hall.gdshaderinc"
uniform float lvl = 1.0; varying vec2 q; varying flat float k;
float h1(float n) { return fract(sin(n * 12.9898) * 43758.5453); }
void vertex() {
	float id = UV2.x; vec3 r = vec3(h1(id), h1(id + 0.37), h1(id + 0.71)); vec3 p = vec3(-7.0, 0.1, -7.0) + r * vec3(14.0, 4.2, 15.0); float t = TIME * (0.05 + 0.06 * r.x); p += vec3(sin(t * 3.1 + r.y * 40.0), sin(t * 2.3 + r.z * 40.0) * 0.6, cos(t * 2.7 + r.x * 40.0)) * 0.55; p.y = 0.1 + mod(p.y - TIME * 0.012 * r.z, 4.2);
	float d = distance(p, CAMERA_POSITION_WORLD); float s = 0.0035 + 0.0045 * r.y * r.y + d * 0.0006; q = UV * 2.0 - 1.0; k = hall_sun(p) * smoothstep(0.5, 1.4, d) * (0.4 + 0.6 * r.x) * (0.6 + 0.4 * sin(TIME * 1.3 + id)); VERTEX = k > 0.01 ? p + (INV_VIEW_MATRIX[0].xyz * q.x + INV_VIEW_MATRIX[1].xyz * q.y) * s : vec3(0.0, -500.0, 0.0);
}
void fragment() { float a = max(1.0 - dot(q, q), 0.0); ALBEDO = vec3(1.0, 0.78, 0.52) * a * a * k * 1.6 * lvl; ALPHA = 1.0; }
