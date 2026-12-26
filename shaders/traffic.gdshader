shader_type spatial;
render_mode cull_back, diffuse_lambert, specular_schlick_ggx;
#include "lit.gdshaderinc"
uniform sampler2D a_tex : source_color, filter_linear_mipmap_anisotropic; uniform sampler2D m_tex : filter_linear_mipmap;
uniform sampler2D groundmap : filter_linear, repeat_disable;
uniform vec3 wheel_pos[4]; uniform float radius = 0.31; uniform vec2 zmm = vec2(-2.2, 2.2);
instance uniform vec4 tint : source_color = vec4(0.5, 0.5, 0.5, 1.0);
instance uniform vec4 st = vec4(0.0, 0.0, 0.0, 0.0); // spin, steer, brake, signal(-1/0/1) + 2*lights
instance uniform float beacon = 0.0;
varying vec3 op; varying vec3 wp; varying float whl;
void vertex() {
	int w = int(COLOR.b * 5.0 + 0.5) - 1;
	whl = w >= 0 ? 1.0 : 0.0;
	if (w >= 0) {
		vec3 c = wheel_pos[w]; vec3 p = VERTEX - c; float s = -st.x; mat3 rx = mat3(vec3(1.0, 0.0, 0.0), vec3(0.0, cos(s), sin(s)), vec3(0.0, -sin(s), cos(s)));
		float a = w < 2 ? st.y : 0.0; mat3 ry = mat3(vec3(cos(a), 0.0, -sin(a)), vec3(0.0, 1.0, 0.0), vec3(sin(a), 0.0, cos(a)));
		VERTEX = ry * (rx * p) + c; NORMAL = ry * (rx * NORMAL);
	}
	op = VERTEX; wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}
void fragment() {
	vec4 a = texture(a_tex, UV); vec4 m = texture(m_tex, UV);
	vec3 c = mix(a.rgb, tint.rgb * a.rgb * 1.25, a.a); float pm = a.a; float al = whl * smoothstep(0.22, 0.45, dot(a.rgb, vec3(0.333))); c = mix(c, vec3(0.46, 0.47, 0.49), al); pm *= 1.0 - whl;
	ALBEDO = c; METALLIC = mix(mix(m.b, 0.9, al), 0.35, pm); ROUGHNESS = mix(mix(clamp(m.g, 0.04, 1.0), 0.32, al), 0.13, pm); SPECULAR = 0.5; AO = m.r; 
	CLEARCOAT = pm; CLEARCOAT_ROUGHNESS = 0.05;
	float L = smoothstep(0.35, 0.7, m.a); vec3 em = vec3(0.0);
	if (L > 0.01) {
		float front = step(op.z, zmm.x * 0.45); float back = step(zmm.y * 0.55, op.z); float sig = st.w - (st.w > 1.5 ? 2.0 : 0.0) - (st.w < 0.5 && st.w > 1.5 ? 0.0 : 0.0); float on = step(1.0, st.w + 0.01 + 1.0) * night;
		float red = smoothstep(0.15, 0.5, a.r - max(a.g, a.b)); float amber = smoothstep(0.10, 0.35, a.g - a.b) * step(a.g, a.r);
		float hl = L * front * (1.0 - amber) * (1.0 - red) * smoothstep(0.25, 0.5, dot(a.rgb, vec3(0.333)));   // head lamps: a clear cover over a chromed bowl with round reflectors
		if (hl > 0.01) {
			vec2 q = vec2(abs(op.x) * 8.2, op.y * 8.2 + 0.31); vec2 f = fract(q) - 0.5; float r = length(f); vec3 lr = reflect(-VIEW, NORMAL) + VIEW_MATRIX[0].xyz * f.x * 2.6 * step(r, 0.44) + VIEW_MATRIX[1].xyz * (f.y * 2.6 * step(r, 0.44) + 0.15);
			vec3 bowl = gi_reflect((INV_VIEW_MATRIX * vec4(normalize(lr), 0.0)).xyz, 0.10) * mix(0.16, 0.62, smoothstep(0.47, 0.36, r)); ALBEDO = mix(ALBEDO, vec3(0.035), hl); ROUGHNESS = mix(ROUGHNESS, 0.05, hl); METALLIC *= 1.0 - hl; pm *= 1.0 - hl;
			em += hl * (bowl + vec3(1.0, 0.95, 0.86) * (0.10 + 8.0 * on * smoothstep(0.42, 0.08, r) + 0.6 * on));
		}
		em += back * red * vec3(1.0, 0.03, 0.015) * (0.25 + 1.8 * on + 6.0 * st.z);
		float side = op.x > 0.0 ? 1.0 : -1.0; em += amber * vec3(1.0, 0.42, 0.03) * 6.0 * step(0.5, side * st.w) * step(0.45, fract(TIME * 1.4));
	}
	if (beacon > 0.5 && op.y > 1.36) { float f = step(0.5, fract(TIME * 2.2)); em += m.a * (op.x > 0.0 ? vec3(1.0, 0.02, 0.02) * f : vec3(0.02, 0.1, 1.0) * (1.0 - f)) * 14.0; }
	EMISSION = em; vec3 wn = (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz; IRRADIANCE = vec4(gi_cube(wp, wn), 1.0); v_sun = sun_static(wp, wn); vec3 rd = (INV_VIEW_MATRIX * vec4(reflect(-VIEW, NORMAL), 0.0)).xyz; RADIANCE = vec4(gi_reflect(rd, ROUGHNESS * (1.0 - 0.6 * pm)), gi_rp.w);
}

#include "light.gdshaderinc"
