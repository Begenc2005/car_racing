shader_type spatial;
render_mode cull_back, diffuse_lambert, specular_schlick_ggx;
// walls and roof of the garage: scanned concrete and sheet metal under baked light, the sun itself is live
#include "lit.gdshaderinc"
uniform float lvl = 1.0;
uniform sampler2D alb : source_color, filter_linear_mipmap_anisotropic, repeat_enable; uniform sampler2D nrm : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable; uniform sampler2D rgh : filter_linear_mipmap_anisotropic, repeat_enable; uniform sampler2D lm : filter_linear_mipmap, repeat_disable; uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
uniform vec3 tint = vec3(1.0); uniform float sat = 0.6; uniform float tile = 0.238; uniform float nk = 1.0; uniform float rk = 1.0; uniform float mk = 0.0;
varying vec3 wp; varying vec3 gn;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; gn = NORMAL; vec3 a = abs(NORMAL); if (a.x > a.y && a.x > a.z) { TANGENT = vec3(0.0, 0.0, -1.0); BINORMAL = vec3(0.0, 1.0, 0.0); } else if (a.z > a.y) { TANGENT = vec3(1.0, 0.0, 0.0); BINORMAL = vec3(0.0, 1.0, 0.0); } else { TANGENT = vec3(1.0, 0.0, 0.0); BINORMAL = vec3(0.0, 0.0, -1.0); } }
void fragment() {
	vec2 uv = UV * tile; vec3 c = texture(alb, uv).rgb; c = mix(vec3(dot(c, vec3(0.3, 0.6, 0.1))), c, sat) * tint; vec3 n1 = texture(noise_tex, wp.xy * 0.071 + wp.zy * 0.053).rgb; c *= mix(0.82, 1.12, n1.g);
	float foot = smoothstep(1.1, 0.0, wp.y) * step(wp.y, 6.0); c *= 1.0 - 0.28 * foot * (0.5 + n1.r); ALBEDO = c;   // splashes and scuffs along the floor
	NORMAL_MAP = texture(nrm, uv).xyz; NORMAL_MAP_DEPTH = nk; ROUGHNESS = clamp(texture(rgh, uv).r * rk, 0.2, 1.0); METALLIC = mk; SPECULAR = 0.35;
	vec3 e = texture(lm, UV2).rgb * lvl; v_sun = 1.0; IRRADIANCE = vec4(e, 1.0); vec3 rd = (INV_VIEW_MATRIX * vec4(reflect(-VIEW, NORMAL), 0.0)).xyz; RADIANCE = vec4(gi_reflect(rd, max(ROUGHNESS, 0.45)) * clamp(dot(e, vec3(1.6)), 0.0, 1.0) * lvl, 1.0);
}
#include "light.gdshaderinc"
