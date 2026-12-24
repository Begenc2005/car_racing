shader_type spatial;
render_mode cull_back, diffuse_lambert, specular_schlick_ggx;
#include "common.gdshaderinc"
uniform sampler2D alb : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D nrm : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D macro_tex : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
uniform sampler2D groundmap : filter_linear, repeat_disable;
varying vec3 wpos; varying flat vec2 ty;
void vertex() { wpos = VERTEX; ty = UV2; TANGENT = vec3(1.0, 0.0, 0.0); BINORMAL = vec3(0.0, 0.0, -1.0); }
float line(float x, float c, float w, float a) { return clamp((w - abs(x - c)) / a + 0.5, 0.0, 1.0); }
float dash(float s, float per, float on, float a) { float m = mod(s, per); return clamp(min(m, on - m) / a + 0.5, 0.0, 1.0); }
float ripple(vec2 p, float t) {
	vec2 c = floor(p); vec2 f = fract(p) - 0.5; float h = hash21(c); float k = fract(t * (0.8 + h * 0.5) + h * 7.0);
	vec2 o = (vec2(fract(h * 13.7), fract(h * 71.3)) - 0.5) * 0.5; float r = length(f - o); return sin((r - k * 0.45) * 60.0) * smoothstep(0.06, 0.0, abs(r - k * 0.45)) * (1.0 - k);
}
void fragment() {
	int id = int(ty.x + 0.5); float u = abs(UV.x), s = UV.y; float dist = length(VERTEX);
	vec2 wuv = wpos.xz * 0.25;
	vec3 c = texture(alb, wuv).rgb;
	vec3 mc = texture(macro_tex, id > 0 ? vec2(UV.x, UV.y) / 14.0 : wpos.xz / 14.0).rgb;
	vec3 ns = texture(noise_tex, wpos.xz * 0.012).rgb; vec3 n2 = texture(noise_tex, wpos.xz * 0.11).rgb;
	float mac = id == 4 ? mc.r : (id == 1 ? mix(mc.r, mc.b, 0.6) : mc.g);
	c = c * mix(1.45, 1.75, ns.r) * mix(mix(0.55, 0.78, wetness), mix(1.45, 1.20, wetness), mac);
	c = mix(c, vec3(dot(c, vec3(0.333))) * vec3(1.0, 0.985, 0.96), 0.6);
	float rough = 0.86 - 0.10 * (mac - 0.5);
	float mk = 0.0; float yel = 0.0; float aw = max(fwidth(UV.x) * 1.2, 0.006); float as = max(fwidth(UV.y) * 1.2, 0.01);
	float trk = 0.0;
	if (id == 1) {
		float l = (u - 1.95) / 3.55; trk = (l > 0.0 && l < 3.0) ? 1.0 - smoothstep(0.05, 0.20, abs(abs(fract(l) - 0.5) - 0.235)) : 0.0;
		mk = max(line(u, 1.98, 0.075, aw), line(u, 12.45, 0.075, aw)); mk = max(mk, max(line(u, 5.5, 0.065, aw), line(u, 9.05, 0.065, aw)) * dash(s, 9.0, 3.0, as));
	} else if (id == 2) {
		float l = u / 3.3; trk = l < 2.0 ? 1.0 - smoothstep(0.05, 0.20, abs(abs(fract(l) - 0.5) - 0.24)) : 0.0;
		yel = line(u, 0.13, 0.055, aw); mk = max(yel, line(u, 3.4, 0.06, aw) * dash(s, 9.0, 3.0, as));
		mk = max(mk, line(u, 6.72, 0.05, aw)); mk = max(mk, step(6.7, u) * step(u, 8.75) * dash(s + 0.0, 6.1, 0.1, as));
	} else if (id == 3) {
		float l = u / 4.2; trk = l < 1.0 ? 1.0 - smoothstep(0.05, 0.22, abs(abs(l - 0.5) - 0.2)) : 0.0;
		mk = line(u, 0.0, 0.06, aw) * dash(s, 6.0, 2.5, as); mk = max(mk, line(u, 4.25, 0.05, aw)); mk = max(mk, step(4.2, u) * step(u, 6.3) * dash(s, 6.1, 0.1, as));
	} else if (id == 4) {
		float l = (u - 0.9) / 3.7; trk = (l > 0.0 && l < 3.0) ? 1.0 - smoothstep(0.05, 0.20, abs(abs(fract(l) - 0.5) - 0.23)) : 0.0;
		yel = line(u, 0.95, 0.085, aw); mk = max(yel, line(u, 11.95, 0.085, aw)); mk = max(mk, max(line(u, 4.6, 0.075, aw), line(u, 8.28, 0.075, aw)) * dash(s, 12.0, 4.0, as));
	}
	c *= 1.0 - 0.20 * trk; rough -= 0.10 * trk;
	float wear = smoothstep(0.20, 0.42, n2.b * 0.55 + n2.r * 0.25 + mac * 0.25);
	mk *= mix(0.25, 1.0, wear) * (1.0 - 0.35 * trk);
	c = mix(c, mix(vec3(0.62, 0.62, 0.60), vec3(0.62, 0.36, 0.045), yel), mk * 0.92); rough = mix(rough, 0.55, mk);
	float edge = smoothstep(ty.y - 0.9, ty.y - 0.05, u) * step(0.5, float(id)); c *= 1.0 - 0.28 * edge;
	// water
	float pn = ns.g * 0.7 + n2.g * 0.3 + edge * 0.10 - trk * 0.02;
	float pud = wetness * smoothstep(0.52, 0.72, pn); float film = wetness;
	c *= mix(1.0, 0.52, film); rough = mix(rough, 0.30, film * 0.85); rough = mix(rough, 0.03, pud);
	vec3 nm = texture(nrm, wuv).rgb; float nd = mix(1.1, 0.35, film) * (1.0 - pud);
	if (rain_amount > 0.01 && pud > 0.05 && dist < 26.0) { vec2 rp = wpos.xz * 3.2; float a = ripple(rp, TIME), b = ripple(rp * 1.37 + 4.1, TIME * 1.13); nm.xy += vec2(dFdx(a + b), dFdy(a + b)) * 0.0 + (a + b) * vec2(0.10, 0.07) * rain_amount; nd = mix(nd, 0.8, pud); }
	NORMAL_MAP = nm; NORMAL_MAP_DEPTH = nd;
	ALBEDO = c; ROUGHNESS = clamp(rough, 0.03, 1.0); SPECULAR = mix(0.42, 0.55, film);
	float ao = COLOR.a; AO = ao; AO_LIGHT_AFFECT = 0.10;
	vec3 em = c * sun_color.rgb * 0.035 * (0.4 + 0.6 * ao);
	if (night > 0.01) {
		float lamp = lamp_at(groundmap, wpos); em += c * mix(LAMP_COL, vec3(0.78), 0.35) * lamp * night * mix(1.0, 0.50, wetness);
		if (wetness > 0.05) {
			vec3 vd = normalize((INV_VIEW_MATRIX * vec4(VERTEX, 0.0)).xyz); vec2 st = normalize(vd.xz + 1e-4); float k = 0.0;
			for (int i = 1; i < 5; i++) { vec3 q = wpos; q.xz += st * float(i) * float(i) * 2.6; k += lamp_at(groundmap, q) / float(i); }
			float fr = 0.03 + 0.97 * pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 4.0);
			em += LAMP_COL * k * fr * night * wetness * mix(0.16, 0.55, pud) * (0.6 + 0.8 * n2.r);
		}
	}
	EMISSION = em;
}
