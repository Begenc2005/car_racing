shader_type spatial;
render_mode cull_back, diffuse_lambert, specular_schlick_ggx;
// scanned workshop gear: one atlas, baked light per vertex
#include "lit.gdshaderinc"
uniform float lvl = 1.0;
uniform sampler2D a_tex : source_color, filter_linear_mipmap_anisotropic, repeat_disable; uniform sampler2D n_tex : hint_normal, filter_linear_mipmap, repeat_disable; uniform sampler2D r_tex : filter_linear_mipmap, repeat_disable;
varying vec4 l; varying vec3 vp;
void vertex() { l = CUSTOM0; vp = VERTEX; }
void fragment() {
	vec3 o = texture(r_tex, UV).rgb; ALBEDO = texture(a_tex, UV).rgb; ROUGHNESS = clamp(o.g, 0.08, 1.0); METALLIC = o.b * step(l.a, 0.5); SPECULAR = 0.5; vec3 e = l.rgb * lvl * mix(0.5, 1.0, o.r); EMISSION = vec3(1.0, 0.72, 0.42) * l.a * 9.0 * lvl;
	{ vec3 q0 = dFdx(VERTEX), q1 = dFdy(VERTEX); vec2 s0 = dFdx(UV), s1 = dFdy(UV); vec3 t = q0 * s1.y - q1 * s0.y; vec3 b = q1 * s0.x - q0 * s1.x; float k = sqrt(max(dot(t, t), dot(b, b))); vec3 n = texture(n_tex, UV).xyz; n.xy = n.xy * 2.0 - 1.0; if (k > 1e-12) NORMAL = normalize(NORMAL + (t * n.x - b * n.y) / k * 0.8); }
	v_sun = 1.0; IRRADIANCE = vec4(e, 1.0); vec3 rd = (INV_VIEW_MATRIX * vec4(reflect(-VIEW, NORMAL), 0.0)).xyz; RADIANCE = vec4(gi_reflect(rd, ROUGHNESS) * clamp(dot(e, vec3(2.0)), 0.05, 1.0) * lvl, 1.0);
}
#include "light.gdshaderinc"
