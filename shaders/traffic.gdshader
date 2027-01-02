shader_type spatial;
render_mode cull_back, diffuse_lambert, specular_schlick_ggx;
#define SNOWK 0.0
#define AIRY
#include "lit.gdshaderinc"
uniform sampler2D a_tex : source_color, filter_linear_mipmap_anisotropic; uniform sampler2D m_tex : filter_linear_mipmap;
uniform sampler2D groundmap : filter_linear, repeat_disable;
uniform vec3 wheel_pos[4]; uniform float radius = 0.31; uniform vec2 zmm = vec2(-2.2, 2.2);
instance uniform vec4 tint : source_color = vec4(0.5, 0.5, 0.5, 1.0);
uniform vec4 lampf = vec4(0.6, 0.7, 0.1, 0.06); uniform vec4 lampr = vec4(0.6, 0.8, 0.1, 0.08);
instance uniform vec4 st = vec4(0.0, 0.0, 0.0, 0.0); // spin, steer, brake + 2 with the engine running, signal (-1 / 0 / 1, 2 = both)
instance uniform float beacon = 0.0; instance uniform float pl = 0.37; uniform sampler2D plates : source_color, filter_linear_mipmap_anisotropic;
varying vec3 op; varying vec3 wp; varying float whl; varying float onz;
float lamp_mask(vec4 r, vec3 p) { vec2 q = (vec2(abs(p.x), p.y) - r.xy) / r.zw; float k = r.z / r.w; q = max(abs(q) - vec2(0.62), vec2(0.0)) * vec2(max(k, 1.0), max(1.0 / k, 1.0)); return 1.0 - smoothstep(0.30, 0.46, length(q)); }
void vertex() {
	int w = int(COLOR.b * 5.0 + 0.5) - 1;
	whl = w >= 0 ? 1.0 : 0.0;
	if (w >= 0) {
		vec3 c = wheel_pos[w]; vec3 p = VERTEX - c; float s = -st.x; mat3 rx = mat3(vec3(1.0, 0.0, 0.0), vec3(0.0, cos(s), sin(s)), vec3(0.0, -sin(s), cos(s)));
		float a = w < 2 ? st.y : 0.0; mat3 ry = mat3(vec3(cos(a), 0.0, -sin(a)), vec3(0.0, 1.0, 0.0), vec3(sin(a), 0.0, cos(a)));
		VERTEX = ry * (rx * p) + c; NORMAL = ry * (rx * NORMAL);
	}
	onz = NORMAL.z; op = VERTEX; wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}
void fragment() {
	vec4 a = texture(a_tex, UV); vec4 m = texture(m_tex, UV);
	vec3 c = mix(a.rgb, tint.rgb * a.rgb * 1.25, a.a); float pm = a.a; float al = whl * smoothstep(0.22, 0.45, dot(a.rgb, vec3(0.333))); c = mix(c, vec3(0.46, 0.47, 0.49), al); pm *= 1.0 - whl;
	ALBEDO = c; METALLIC = mix(mix(m.b, 0.9, al), 0.35, pm); ROUGHNESS = mix(mix(clamp(m.g, 0.04, 1.0), 0.32, al), 0.13, pm); SPECULAR = 0.5; AO = m.r; 
	CLEARCOAT = pm; CLEARCOAT_ROUGHNESS = 0.05;
	float L = smoothstep(0.35, 0.7, m.a); vec3 em = vec3(0.0); float run = step(1.5, st.z); float brk = st.z - 2.0 * run; float on = run * smoothstep(0.05, 0.12, night);
	float fm = whl > 0.5 || op.z > zmm.x * 0.60 ? 0.0 : lamp_mask(lampf, op) * smoothstep(0.10, 0.35, -onz); float rm = whl > 0.5 || op.z < zmm.y * 0.62 ? 0.0 : lamp_mask(lampr, op) * smoothstep(0.10, 0.35, onz);
	if (fm > 0.001) {   // reflector bowls behind the glass, two in a wide lamp
		vec2 lq = vec2(abs(op.x) - lampf.x, op.y - lampf.y); float two = step(1.7, lampf.z / lampf.w); lq.x = mix(lq.x, abs(lq.x) - lampf.z * 0.48, two); float r = length(lq) / lampf.w; float bulb = exp(-r * r * 2.6); em += fm * on * vec3(1.0, 0.94, 0.82) * (0.45 + 11.0 * bulb); ALBEDO = mix(ALBEDO, vec3(0.30, 0.31, 0.32) * (0.4 + 0.9 * bulb), fm * 0.55); pm *= 1.0 - fm; ROUGHNESS = mix(ROUGHNESS, 0.08, fm); CLEARCOAT = pm;
	}
	if (rm > 0.001) { float rib = 0.72 + 0.28 * smoothstep(0.25, 0.5, abs(fract(op.y * 38.0) - 0.5)); ALBEDO = mix(ALBEDO, vec3(0.20, 0.006, 0.005) * rib, rm * 0.8); pm *= 1.0 - rm; CLEARCOAT = pm; ROUGHNESS = mix(ROUGHNESS, 0.10, rm); em += rm * vec3(1.0, 0.030, 0.012) * rib * (1.5 * on + 6.5 * brk * run); }
	if (L > 0.01) {
		float front = step(op.z, zmm.x * 0.45); float back = step(zmm.y * 0.55, op.z); 
		float red = smoothstep(0.15, 0.5, a.r - max(a.g, a.b)); float amber = smoothstep(0.10, 0.35, a.g - a.b) * step(a.g, a.r);
		float hl = L * front * (1.0 - amber) * (1.0 - red) * smoothstep(0.25, 0.5, dot(a.rgb, vec3(0.333)));   // head lamps: a clear cover over a chromed bowl with round reflectors
		if (hl > 0.01) {
			vec2 q = vec2(abs(op.x) * 8.2, op.y * 8.2 + 0.31); vec2 f = fract(q) - 0.5; float r = length(f); vec3 lr = reflect(-VIEW, NORMAL) + VIEW_MATRIX[0].xyz * f.x * 2.6 * step(r, 0.44) + VIEW_MATRIX[1].xyz * (f.y * 2.6 * step(r, 0.44) + 0.15);
			vec3 bowl = gi_reflect((INV_VIEW_MATRIX * vec4(normalize(lr), 0.0)).xyz, 0.10) * mix(0.16, 0.62, smoothstep(0.47, 0.36, r)); ALBEDO = mix(ALBEDO, vec3(0.035), hl); ROUGHNESS = mix(ROUGHNESS, 0.05, hl); METALLIC *= 1.0 - hl; pm *= 1.0 - hl;
			em += hl * (bowl + vec3(1.0, 0.95, 0.86) * (0.10 + 8.0 * on * smoothstep(0.42, 0.08, r) + 0.6 * on));
		}
		em += back * red * (1.0 - rm) * vec3(1.0, 0.03, 0.015) * (0.05 + 1.2 * on + 5.0 * brk * run);
		float side = op.x > 0.0 ? 1.0 : -1.0; em += amber * vec3(1.0, 0.42, 0.03) * 6.0 * max(step(0.5, side * st.w), step(1.5, st.w)) * step(0.45, fract(TIME * 1.4));
	}
	if (beacon > 0.5 && op.y > 1.36) { float f = step(0.5, fract(TIME * 2.2)); em += m.a * (op.x > 0.0 ? vec3(1.0, 0.02, 0.02) * f : vec3(0.02, 0.1, 1.0) * (1.0 - f)) * 14.0; }
	if (UV.x > 1.5) {   // number plate: one of 64, the same in front and behind
		vec2 u = vec2(UV.x > 3.5 ? UV.x - 4.0 : UV.x - 2.0, UV.y); vec4 r; if (UV.x < 3.5) { float n = floor(pl * 39.99); r = vec4(mod(n, 4.0) * 0.25, floor(n / 4.0) * 0.0625, 0.25, 0.0625); } else { float n = floor(pl * 23.99); r = vec4(mod(n, 6.0) * 0.166015625, 0.625 + floor(n / 6.0) * 0.09375, 0.166015625, 0.09375); }
		vec2 q = vec2(u.x, u.y) * r.zw + r.xy; vec2 h = r.zw * 0.012; q = clamp(q, r.xy + h, r.xy + r.zw - h); float rl = op.z > 0.0 ? 1.0 : 0.0; ALBEDO = textureGrad(plates, q, dFdx(u) * r.zw, dFdy(u) * r.zw).rgb; METALLIC = 0.0; ROUGHNESS = 0.35; SPECULAR = 0.5; AO = 0.9; CLEARCOAT = 0.0; pm = 0.0; em = ALBEDO * vec3(1.0, 0.92, 0.80) * 0.55 * on * rl;
	}
	EMISSION = em; vec3 wn = (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz; IRRADIANCE = vec4(gi_cube(wp, wn), 1.0); v_sun = sun_static(wp, wn); vec3 rd = (INV_VIEW_MATRIX * vec4(reflect(-VIEW, NORMAL), 0.0)).xyz; RADIANCE = vec4(gi_reflect(rd, ROUGHNESS * (1.0 - 0.6 * pm)), gi_rp.w);
	HAZE
}

#include "light.gdshaderinc"
