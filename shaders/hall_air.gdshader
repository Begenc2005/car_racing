shader_type spatial;
render_mode blend_add, cull_front, unshaded, shadows_disabled, depth_draw_never, depth_test_disabled, fog_disabled;
// sunbeams: dust in the air lights up wherever the sun really reaches through the window panes
#include "hall.gdshaderinc"
uniform sampler2D depth_tex : hint_depth_texture, filter_nearest, repeat_disable; uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable; uniform float power = 0.017; uniform int steps = 12; uniform float lvl = 1.0; varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	float z = textureLod(depth_tex, SCREEN_UV, 0.0).r; vec4 q = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, z, 1.0); float far = z < 1e-6 ? 60.0 : length(q.xyz / q.w); vec3 ro = CAMERA_POSITION_WORLD; vec3 rd = normalize(wp - ro);
	vec3 a = (vec3(-10.9, 0.0, -10.9) - ro) / rd, b = (vec3(9.4, 7.5, 9.9) - ro) / rd; vec3 mx = max(a, b); float t1 = min(min(mx.x, min(mx.y, mx.z)), far); float n = float(steps); float r = fract(52.9829189 * fract(dot(FRAGCOORD.xy, vec2(0.06711056, 0.00583715))) + floor(TIME * 60.0) * 0.618034); float s = 0.0;
	for (int i = 0; i < steps; i++) { vec3 p = ro + rd * (t1 * (float(i) + r) / n); float d = 0.55 + 0.9 * texture(noise_tex, p.xz * 0.045 + vec2(p.y * 0.06 + TIME * 0.004, TIME * 0.003)).g; s += hall_sun(p) * d; }
	float g = dot(rd, HSUN); float ph = 0.35 + 1.9 * pow(max(g * 0.5 + 0.5, 0.0), 5.0); ALBEDO = vec3(1.0, 0.70, 0.42) * (s / n * t1 * power * ph) * lvl; ALPHA = 1.0;
}
