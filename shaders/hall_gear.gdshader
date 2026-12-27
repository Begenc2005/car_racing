shader_type spatial;
render_mode cull_back, diffuse_lambert, specular_schlick_ggx;
// steel, tyres, cabinets, gantry: colour, gloss and baked light per vertex
#include "lit.gdshaderinc"
uniform float lvl = 1.0;
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
varying vec3 wp; varying vec4 l; 
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; l = CUSTOM0; }
void fragment() {
	vec3 c = COLOR.rgb; float r = COLOR.a; float m = l.a; vec3 q = texture(noise_tex, wp.xz * 0.9 + wp.y * 0.77).rgb; vec3 w = texture(noise_tex, wp.xz * 0.21 + wp.yy * vec2(0.31, 0.17)).rgb; vec3 e = l.rgb * lvl; vec3 em = vec3(0.0);
	if (m > 1.5) { em = (m > 2.5 ? vec3(1.0, 0.97, 0.92) * 7.0 : vec3(1.0, 0.72, 0.42) * 14.0) * lvl; m = 0.0; c = vec3(0.5); }
	c *= mix(0.86, 1.10, q.g); r = clamp(r + (w.r - 0.5) * 0.30 + (q.b - 0.5) * 0.12, 0.08, 1.0); ALBEDO = c; ROUGHNESS = r; METALLIC = clamp(m, 0.0, 1.0); SPECULAR = 0.5; EMISSION = em;
	v_sun = 1.0; IRRADIANCE = vec4(e, 1.0); vec3 rd = (INV_VIEW_MATRIX * vec4(reflect(-VIEW, NORMAL), 0.0)).xyz; RADIANCE = vec4(gi_reflect(rd, r) * clamp(dot(e, vec3(2.0)), 0.05, 1.0) * lvl, 1.0);
}
#include "light.gdshaderinc"
