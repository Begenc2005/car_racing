shader_type spatial;
render_mode cull_disabled, diffuse_lambert;
#define AIRY
#include "lit.gdshaderinc"
uniform sampler2D a_tex : source_color, filter_linear_mipmap_anisotropic; uniform sampler2D s_tex : filter_linear_mipmap_anisotropic, hint_default_white;
uniform float dust = 0.0; uniform vec3 dust_c : source_color = vec3(0.62, 0.38, 0.24); uniform sampler2D dust_n : filter_linear_mipmap, repeat_enable; uniform float bob = 0.0; uniform float glow = 0.0; uniform float soft = 0.0;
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
	float du = 0.0; if (dust > 0.0) { vec3 wn0 = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz); vec3 dn = texture(dust_n, wp.xz * 0.11 + wp.y * 0.07).rgb; float run = texture(dust_n, vec2((wp.x + wp.z) * 0.35, wp.y * 0.05)).g; du = clamp(dust * (0.30 + 0.9 * smoothstep(0.1, 0.9, wn0.y) + 0.5 * (run - 0.5) + 0.7 * (dn.r - 0.5)), 0.0, 0.95); ALBEDO = mix(ALBEDO * mix(1.0, 0.82, dust * run), dust_c, du); s.a *= 1.0 - du; s.b = mix(s.b, 0.95, du); }
	ROUGHNESS = clamp(s.b * (1.0 - 0.45 * wetness), 0.05, 1.0); METALLIC = s.a; SPECULAR = 0.5;
	vec3 wn = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz); vec3 rd = (INV_VIEW_MATRIX * vec4(reflect(-VIEW, NORMAL), 0.0)).xyz; vec3 gE = gi_cube(wp, wn);
	IRRADIANCE = vec4(gE * ao, 1.0); RADIANCE = vec4(mix(gi_reflect(rd, ROUGHNESS), gE * 0.8, smoothstep(0.35, 0.8, ROUGHNESS)) * ao, 1.0); v_sun = sun_static(wp, wn);
	HAZE
}

#include "light.gdshaderinc"
