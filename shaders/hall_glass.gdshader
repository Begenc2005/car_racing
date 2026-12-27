shader_type spatial;
render_mode blend_add, cull_disabled, unshaded, shadows_disabled, depth_draw_never;
// window panes: only their faint reflection of the hall and a film of dust that catches the sun
#include "lit.gdshaderinc"
uniform float lvl = 1.0; uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable; varying vec3 wp; varying vec3 gn;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; gn = NORMAL; }
void fragment() { vec3 v = normalize(wp - CAMERA_POSITION_WORLD); vec3 n = faceforward(gn, v, gn); float f = 0.04 + 0.96 * pow(1.0 - clamp(-dot(v, n), 0.0, 1.0), 5.0); float d = texture(noise_tex, wp.xy * vec2(0.22, 0.11) + wp.z * 0.13).g; ALBEDO = gi_reflect(reflect(v, n), 0.05) * f * 0.8 * lvl + vec3(1.0, 0.80, 0.56) * smoothstep(0.42, 0.8, d) * 0.10 * lvl; ALPHA = 1.0; }
