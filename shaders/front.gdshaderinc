// Town house fronts: per-instance light grid (outward / up / down irradiance on a coarse facade grid), mitred ends, tint, lit windows.
#include "lit.gdshaderinc"
instance uniform int gi_off = 0;
instance uniform vec4 mit = vec4(0.0, 0.0, 10.0, 0.0);   // left / right mitre, width, seed
instance uniform vec4 grd = vec4(2.0, 2.0, 20.0, 1.0);   // light grid size, height, stretch
instance uniform vec4 tint = vec4(1.0);                    // wall colour, share of lit windows
instance uniform int kind = 0;                              // which house: layer of the baked front picture
uniform sampler2DArray b1 : hint_default_white, filter_linear_mipmap, repeat_disable;   // normal, small-scale occlusion, window number
const float AMB = 0.72;
varying vec3 wpos; varying vec3 g_out; varying vec3 g_up; varying vec3 g_dn; varying flat vec3 fn; varying vec3 on; varying vec2 fuv;
vec3 grid_at(int o, vec2 q, ivec2 n) {
	ivec2 i = ivec2(floor(q)); i = clamp(i, ivec2(0), n - 2); vec2 f = clamp(q - vec2(i), 0.0, 1.0); int a = o + i.y * n.x + i.x;
	return mix(mix(gi_vertex(a, 0), gi_vertex(a, 1), f.x), mix(gi_vertex(a, n.x), gi_vertex(a, n.x + 1), f.x), f.y);
}
// varyings can only be written in vertex(), hence a macro
#define FRONT_VERTEX { vec3 v = VERTEX; float w = clamp(v.x / mit.z, 0.0, 1.0); fuv = vec2(w, 1.0 - clamp(v.y / grd.z, 0.0, 1.0)); ivec2 g = ivec2(grd.xy); vec2 q = vec2(w * (grd.x - 1.0), clamp(v.y / grd.z, 0.0, 1.0) * (grd.y - 1.0)); int m = g.x * g.y; g_out = grid_at(gi_off, q, g); g_up = grid_at(gi_off + m, q, g); g_dn = grid_at(gi_off + 2 * m, q, g); v.x += v.z / grd.w * (mit.y * w - mit.x * (1.0 - w)); wpos = (MODEL_MATRIX * vec4(v, 1.0)).xyz; fn = normalize(MODEL_MATRIX[2].xyz); on = NORMAL; VERTEX = v; }
#define front_irr(n) (g_out * ((n).z * (n).z * ((n).z > 0.0 ? 1.0 : 0.35) + (n).x * (n).x * 0.72) + ((n).y > 0.0 ? g_up : g_dn) * (n).y * (n).y)
// rooms behind the panes: daylight, or warm light after dark
vec3 window_glow(float rnd, float y, vec3 c) {
	float shop = step(y, 4.4); float h = fract(rnd * 97.31 + mit.w * 13.7); float on_ = max(step(h, tint.a), shop * step(h, 0.9)); vec3 warm = mix(vec3(1.0, 0.66, 0.34), vec3(1.0, 0.86, 0.66), fract(h * 7.31));
	return (c * 1.1 + 0.05) * warm * on_ * mix(mix(0.05, 0.38, shop), mix(1.0, 1.9, shop), night) * (0.55 + 0.8 * fract(h * 31.7));
}
