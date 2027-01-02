shader_type spatial;
render_mode cull_back, diffuse_lambert, specular_schlick_ggx;
#define AIRY
#include "lit.gdshaderinc"
uniform sampler2DArray alb : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2DArray nrm : hint_default_white, filter_linear_mipmap, repeat_enable;
uniform sampler2DArray orm : hint_default_white, filter_linear_mipmap, repeat_enable;
uniform sampler2DArray emi : source_color, filter_linear_mipmap, repeat_enable;
varying flat float layer; varying vec3 wpos; varying vec3 gi; varying flat vec3 gn;
instance uniform int gi_off = 0;
void vertex() { gi = gi_vertex(gi_off, VERTEX_ID); gn = NORMAL; layer = UV2.x; wpos = VERTEX; TANGENT = normalize(cross(vec3(0.0, 1.0, 0.0), NORMAL)); BINORMAL = vec3(0.0, 1.0, 0.0); }
void fragment() {
	vec3 uv = vec3(UV.x, -UV.y, floor(layer + 0.5)); vec3 c = texture(alb, uv).rgb; vec3 o = texture(orm, uv).rgb;
	ALBEDO = c; NORMAL_MAP = vec3(texture(nrm, uv).rg, 1.0); ROUGHNESS = max(o.g, 0.05); METALLIC = o.b; SPECULAR = 0.6;
	EMISSION = texture(emi, uv).rgb * night * 1.5; IRRADIANCE = vec4(gi, 1.0); v_sun = sun_static(wpos, gn);
	HAZE
}

#include "light.gdshaderinc"
