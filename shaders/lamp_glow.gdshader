shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled, world_vertex_coords;
// What the lamps of a car do to the air and the road: a small halo, long mirror streaks on wet asphalt and a pool of light in front.
#include "lit.gdshaderinc"
global uniform vec4 mir_p;
uniform sampler2D pool_tex : filter_linear_mipmap, repeat_disable; uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
instance uniform vec4 lf = vec4(0.6, 0.65, -2.0, 0.0);   // head lamps: half distance, height, z, power
instance uniform vec4 lr = vec4(0.6, 0.75, 2.0, 0.0);    // tail lamps
instance uniform float gnd = 1.0;   // 0 in the air or upside down: nothing to mirror in
varying vec2 q; varying flat float amp; varying flat float kind; varying flat vec3 col; varying vec2 nw;
void vertex() {
	int k = int(UV2.x + 0.5); bool back = (k % 4) >= 2; vec4 L = back ? lr : lf; float sx = k % 2 == 0 ? -1.0 : 1.0; q = UV * 2.0 - 1.0; vec3 cam = CAMERA_POSITION_WORLD;
	vec3 pl = vec3(L.x * sx, L.y, L.z); vec3 pw = (MODEL_MATRIX * vec4(pl, 1.0)).xyz; vec3 to = cam - pw; float d = length(to); vec3 V = to / d; vec3 dir = normalize(MODEL_MATRIX[2].xyz) * (back ? 1.0 : -1.0); float face = dot(V, dir);
	col = back ? vec3(1.0, 0.035, 0.015) : vec3(1.0, 0.93, 0.80); amp = 0.0; kind = 0.0; vec3 o = pw;
	if (L.w > 0.01) {
		if (k < 4) {
			float s = (0.15 + 0.0080 * d) * (1.0 + 0.6 * wetness) * (back ? 0.72 : 1.0); o = pw + V * 0.28 + (INV_VIEW_MATRIX[0].xyz * q.x + INV_VIEW_MATRIX[1].xyz * q.y) * s;
			amp = min(L.w, 2.5) * (back ? 0.75 * smoothstep(-0.05, 0.45, face) : 1.5 * smoothstep(0.02, 0.95, face)) * smoothstep(1.5, 6.0, d);
		} else if (k < 8) {
			kind = 1.0; vec3 cl = (inverse(MODEL_MATRIX) * vec4(cam, 1.0)).xyz; float e = max(cl.y, 0.3); vec2 dv = cl.xz - pl.xz; float D = max(length(dv), 0.1); vec2 u = dv / D; float f = L.y / (e + L.y); float h = clamp(0.45 + 0.13 * D, 0.5, 9.0); float w = 0.20 + 0.0050 * D;
			float c = max(D * f, 0.15 + h * 0.55); vec2 g = pl.xz + u * (c + q.y * h) + vec2(-u.y, u.x) * q.x * w; o = (MODEL_MATRIX * vec4(g.x, 0.035, g.y, 1.0)).xyz;
			float gz = atan(e, D * (1.0 - f)); amp = gnd * wetness * (1.0 - in_tunnel(pw)) * min(L.w, 3.5) * smoothstep(0.0, 0.5, face) * (0.05 + 0.95 * pow(1.0 - clamp(sin(gz), 0.0, 1.0), 3.0)) * (back ? 0.27 * smoothstep(1.0, 14.0, D + 4.0) : 0.70);
		}
	}
	if (k == 8 && lf.w > 0.01) { kind = 2.0; o = (MODEL_MATRIX * vec4(q.x * 4.2, 0.05, lf.z + 0.3 - (0.5 - q.y * 0.5) * 16.0, 1.0)).xyz; amp = gnd * lf.w * 0.060 * (1.0 - 0.35 * wetness); col = vec3(1.0, 0.95, 0.82); }
	if (k >= 4) amp *= smoothstep(0.86, 0.96, normalize(MODEL_MATRIX[1].xyz).y);   // a car on its side has no road below its lamps
	if (k >= 4) amp *= (CAMERA_VISIBLE_LAYERS & 1u) == 0u ? 0.0 : (dot(mir_p.xyz, mir_p.xyz) > 0.5 && k < 8 ? 0.55 : 1.0);   // the mirror picture carries the lamps itself
	nw = o.xz; VERTEX = amp > 0.001 ? o : vec3(0.0, -500.0, 0.0);
}
void fragment() {
	float a = 0.0; float r = length(q);
	if (kind < 0.5) { a = max(1.0 - r, 0.0); a = exp(-r * r * 16.0) * 1.3 + a * a * 0.10; }
	else if (kind < 1.5) { vec3 n = texture(noise_tex, nw * 0.23).rgb; float y = 1.0 - q.y * q.y; a = exp(-q.x * q.x * 7.0) * (1.0 - q.x * q.x) * y * y * mix(0.35, 1.35, smoothstep(0.35, 0.65, n.g * 0.6 + n.r * 0.4)); }
	else a = texture(pool_tex, UV).a;
	ALBEDO = col * a * amp; ALPHA = 1.0;
}
