shader_type spatial;
render_mode cull_back, diffuse_lambert, specular_schlick_ggx;
#include "lit.gdshaderinc"
uniform sampler2D a_tex : source_color, filter_linear_mipmap_anisotropic; uniform sampler2D m_tex : filter_linear_mipmap;
uniform sampler2D groundmap : filter_linear, repeat_disable;
uniform vec3 wheel_pos[4]; uniform float radius = 0.31; uniform vec2 zmm = vec2(-2.2, 2.2);
instance uniform vec4 tint : source_color = vec4(0.5, 0.5, 0.5, 1.0);
instance uniform vec4 st = vec4(0.0, 0.0, 0.0, 0.0); // spin, steer, brake, signal(-1/0/1) + 2*lights
instance uniform float beacon = 0.0;
varying vec3 op; varying vec3 wp;
void vertex() {
	int w = int(COLOR.b * 5.0 + 0.5) - 1;
	if (w >= 0) {
		vec3 c = wheel_pos[w]; vec3 p = VERTEX - c; float s = -st.x; mat3 rx = mat3(vec3(1.0, 0.0, 0.0), vec3(0.0, cos(s), sin(s)), vec3(0.0, -sin(s), cos(s)));
		float a = w < 2 ? st.y : 0.0; mat3 ry = mat3(vec3(cos(a), 0.0, -sin(a)), vec3(0.0, 1.0, 0.0), vec3(sin(a), 0.0, cos(a)));
		VERTEX = ry * (rx * p) + c; NORMAL = ry * (rx * NORMAL);
	}
	op = VERTEX; wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}
void fragment() {
	vec4 a = texture(a_tex, UV); vec4 m = texture(m_tex, UV);
	vec3 c = mix(a.rgb, tint.rgb * a.rgb * 1.25, a.a); float pm = a.a;
	ALBEDO = c; METALLIC = mix(m.b, 0.35, pm); ROUGHNESS = mix(clamp(m.g, 0.04, 1.0), 0.28, pm); SPECULAR = 0.5; AO = m.r; 
	CLEARCOAT = pm; CLEARCOAT_ROUGHNESS = 0.05;
	float L = smoothstep(0.35, 0.7, m.a); vec3 em = vec3(0.0);
	if (L > 0.01) {
		float front = step(op.z, zmm.x * 0.45); float back = step(zmm.y * 0.55, op.z); float sig = st.w - (st.w > 1.5 ? 2.0 : 0.0) - (st.w < 0.5 && st.w > 1.5 ? 0.0 : 0.0); float on = step(1.0, st.w + 0.01 + 1.0) * night;
		float red = smoothstep(0.15, 0.5, a.r - max(a.g, a.b)); float amber = smoothstep(0.10, 0.35, a.g - a.b) * step(a.g, a.r);
		em += front * (1.0 - amber) * vec3(1.0, 0.93, 0.8) * (0.25 + 7.0 * on) * dot(a.rgb, vec3(0.5));
		em += back * red * vec3(1.0, 0.03, 0.015) * (0.25 + 1.8 * on + 6.0 * st.z);
		float side = op.x > 0.0 ? 1.0 : -1.0; em += amber * vec3(1.0, 0.42, 0.03) * 6.0 * step(0.5, side * st.w) * step(0.45, fract(TIME * 1.4));
	}
	if (beacon > 0.5 && op.y > 1.36) { float f = step(0.5, fract(TIME * 2.2)); em += m.a * (op.x > 0.0 ? vec3(1.0, 0.02, 0.02) * f : vec3(0.02, 0.1, 1.0) * (1.0 - f)) * 14.0; }
	EMISSION = em; vec3 wn = (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz; IRRADIANCE = vec4(gi_cube(wp, wn), 1.0); v_sun = sun_static(wp, wn); vec3 rd = (INV_VIEW_MATRIX * vec4(reflect(-VIEW, NORMAL), 0.0)).xyz; RADIANCE = vec4(gi_reflect(rd, ROUGHNESS * (1.0 - 0.8 * pm)), gi_rp.w);
}

#include "light.gdshaderinc"
