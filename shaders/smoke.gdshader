shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled, world_vertex_coords;
#include "lit.gdshaderinc"
// Tyre smoke and spray: a volumetric flipbook with light baked in from three sides, lit by the real sun and the baked street light.
uniform sampler2D tex : filter_linear_mipmap, repeat_disable;
uniform vec3 tint = vec3(0.80, 0.80, 0.82); instance uniform float gy = -100.0; instance uniform float dn = 1.0;   // height of the road under the car: the puffs melt into it
varying flat vec3 ld; varying flat vec3 amb; varying flat vec3 sunc; varying flat vec4 fr; varying float al; varying vec3 wp;
void vertex() {
	vec3 c = MODEL_MATRIX[3].xyz; float s = length(MODEL_MATRIX[0].xyz); vec3 r = INV_VIEW_MATRIX[0].xyz, u = INV_VIEW_MATRIX[1].xyz, f = INV_VIEW_MATRIX[2].xyz; float a = INSTANCE_CUSTOM.x; float ca = cos(a), sa = sin(a);
	vec3 r2 = r * ca + u * sa; vec3 u2 = u * ca - r * sa; vec2 q = UV * 2.0 - 1.0; q.y = -q.y; vec2 hs = vec2(1.3); wp = c + (r2 * q.x * hs.x + u2 * q.y * hs.y) * s; VERTEX = wp; NORMAL = f;
	ld = vec3(dot(sun_dir, r2), dot(sun_dir, u2), dot(sun_dir, f)); amb = mix(gi_cube(c, vec3(0.0, 1.0, 0.0)), gi_cube(c, f), 0.45); sunc = sun_color.rgb * sun_static(c + vec3(0.0, 0.3, 0.0), vec3(0.0));
	float p = mix(4.0, 14.99, clamp(INSTANCE_CUSTOM.y, 0.0, 1.0)); float i = floor(p); fr = vec4(mod(i, 4.0), floor(i / 4.0), mod(i + 1.0, 4.0), floor((i + 1.0) / 4.0)); al = p - i;
}
void fragment() {
	vec2 q = clamp(UV, 0.01, 0.99); vec4 k = mix(texture(tex, (q + fr.xy) * 0.25), texture(tex, (q + fr.zw) * 0.25), al);
	vec3 w = abs(ld); w /= w.x + w.y + w.z + 1e-4; float l = (ld.x > 0.0 ? k.r : 0.92 - 0.75 * k.r) * w.x + (ld.y > 0.0 ? k.g : 0.92 - 0.75 * k.g) * w.y + (ld.z > 0.0 ? k.b : 0.60 - 0.35 * k.a) * w.z;
	ALBEDO = tint * COLOR.rgb * (amb * (0.50 + 0.65 * k.g) + sunc * 0.31830989 * l * 1.25);
	float d = length(VERTEX); float rim = 1.0 - smoothstep(0.62, 1.0, length(q * 2.0 - 1.0)); ALPHA = clamp(k.a * COLOR.a * dn * rim, 0.0, 1.0) * smoothstep(gy - 0.02, gy + 0.40, wp.y) * smoothstep(0.7, 2.8, d);
}
