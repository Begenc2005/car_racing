shader_type spatial;
render_mode cull_disabled, diffuse_lambert;
#include "lit.gdshaderinc"
uniform sampler2D a_tex : source_color, filter_linear_mipmap_anisotropic; uniform sampler2D s_tex : filter_linear_mipmap_anisotropic, hint_default_white;
uniform float bob = 0.0; uniform float glow = 0.0; uniform float soft = 0.0;
varying vec3 wp; varying float fade;
void vertex() {
	vec3 o = MODEL_MATRIX[3].xyz;
	if (bob > 0.0) {   // riding at anchor: heave, roll and pitch, every hull with its own rhythm
		float f = fract(sin(dot(o.xz, vec2(12.99, 78.23))) * 43758.5) * 6.28; float a = sin(TIME * 0.9 + f) * 0.030 * bob; float b = sin(TIME * 0.63 + f * 1.7) * 0.016 * bob;
		VERTEX.xy = mat2(vec2(cos(a), sin(a)), vec2(-sin(a), cos(a))) * VERTEX.xy; VERTEX.yz = mat2(vec2(cos(b), sin(b)), vec2(-sin(b), cos(b))) * VERTEX.yz; VERTEX.y += (sin(TIME * 0.75 + f) * 0.07 + sin(TIME * 1.31 + f * 2.0) * 0.035) * bob;
	}
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}
void fragment() {
	vec4 a = texture(a_tex, UV); vec4 s = texture(s_tex, UV); if (!FRONT_FACING) NORMAL = -NORMAL;
	ALBEDO = a.rgb * (1.0 - 0.28 * wetness); float ao = mix(1.0, a.a, 0.85);
	if (glow > 0.0) { EMISSION = a.rgb * mix(0.15, glow, night); ao = 1.0; s = vec4(0.5, 0.5, 0.10, 0.0); }
	else { NORMAL_MAP = vec3(s.rg, 1.0); }
	ROUGHNESS = clamp(s.b * (1.0 - 0.45 * wetness), 0.05, 1.0); METALLIC = s.a; SPECULAR = 0.5;
	vec3 wn = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz); vec3 rd = (INV_VIEW_MATRIX * vec4(reflect(-VIEW, NORMAL), 0.0)).xyz; vec3 gE = gi_cube(wp, wn);
	IRRADIANCE = vec4(gE * ao, 1.0); RADIANCE = vec4(mix(gi_reflect(rd, ROUGHNESS), gE * 0.8, smoothstep(0.35, 0.8, ROUGHNESS)) * ao, 1.0); v_sun = sun_static(wp, wn);
	HAZE
}

#include "light.gdshaderinc"
