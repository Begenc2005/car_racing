shader_type spatial;
render_mode cull_back, diffuse_lambert;
#define AIRY
#include "lit.gdshaderinc"
uniform sampler2D alb : source_color, filter_linear_mipmap; uniform sampler2D nrm : hint_normal, filter_linear_mipmap; uniform sampler2D orm : filter_linear_mipmap, hint_default_white;
uniform sampler2D groundmap : filter_linear, repeat_disable;
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() { vec3 c = texture(alb, UV).rgb; vec3 o = texture(orm, UV).rgb; ALBEDO = c * (1.0 - 0.3 * wetness); NORMAL_MAP = texture(nrm, UV).xyz; ROUGHNESS = o.g * (1.0 - 0.5 * wetness); METALLIC = o.b * 0.25; SPECULAR = 0.5;
	vec3 wn = (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz; vec3 gE = gi_cube(wp, wn); IRRADIANCE = vec4(gE, 1.0); RADIANCE = vec4(gE, 0.6); v_sun = sun_static(wp, wn);
	HAZE
}

#include "light.gdshaderinc"
