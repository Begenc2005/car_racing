shader_type spatial;
render_mode cull_back, diffuse_lambert;
#include "common.gdshaderinc"
uniform sampler2D alb : source_color, filter_linear_mipmap; uniform sampler2D nrm : hint_normal, filter_linear_mipmap; uniform sampler2D orm : filter_linear_mipmap, hint_default_white;
uniform sampler2D groundmap : filter_linear, repeat_disable;
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() { vec3 c = texture(alb, UV).rgb; vec3 o = texture(orm, UV).rgb; ALBEDO = c * (1.0 - 0.3 * wetness); NORMAL_MAP = texture(nrm, UV).xyz; ROUGHNESS = o.g * (1.0 - 0.5 * wetness); METALLIC = o.b; AO = o.r;
	EMISSION = c * (LAMP_COL * (night > 0.01 ? lamp_at(groundmap, wp) * night : 0.0) + sun_color.rgb * 0.035); }
